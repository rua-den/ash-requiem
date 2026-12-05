from __future__ import annotations
import hashlib
import html
import json
import re
import stat
import subprocess
from pathlib import Path, PurePosixPath
from functools import lru_cache
from typing import Any, Callable, Iterable
from governance_config import ROOT

TextReader = Callable[[str], str | None]
FULL_SHA = re.compile(r'[0-9a-f]{40}')
REGULAR_MODES = {'100644', '100755'}

class SnapshotError(ValueError):
    """Unavailable or unsafe snapshot evidence; never an empty successful read."""


def canonical_path(path: Any) -> bool:
    return (isinstance(path, str) and bool(path) and path == path.strip()
            and not any(c in path for c in ('\\', ':', '\x00', '\r', '\n'))
            and not path.startswith('/') and all(p not in ('', '.', '..') for p in path.split('/'))
            and PurePosixPath(path).as_posix() == path)


def git_bytes(root: Path, *args: str) -> bytes:
    try:
        result = subprocess.run(['git', *args], cwd=root, stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, check=False)
    except OSError as exc:
        raise SnapshotError('Git unavailable: ' + ' '.join(args)) from exc
    if result.returncode:
        raise SnapshotError('Git evidence unavailable: ' + ' '.join(args))
    return result.stdout


def safe_worktree_bytes(root: Path, path: str) -> bytes | None:
    if not canonical_path(path):
        return None
    current = root
    try:
        for part in PurePosixPath(path).parts[:-1]:
            current = current / part
            if not stat.S_ISDIR(current.lstat().st_mode):
                return None
        current = root / path
        if not stat.S_ISREG(current.lstat().st_mode):
            return None
        return current.read_bytes()
    except OSError:
        return None


@lru_cache(maxsize=1024)
def immutable_blob(root: Path, oid: str) -> bytes:
    # Pin index/ref reads to their immutable Git object IDs. Cache is scoped
    # to the object database and verified blob identity, never mutable files.
    data = git_bytes(root, 'cat-file', 'blob', oid)
    if blob_sha(data) != oid:
        raise SnapshotError('Git blob identity mismatch: ' + oid)
    return data


class SnapshotReader:
    """Read regular files and Git modes from exactly one worktree/index/tree."""
    def __init__(self, root: Path, kind: str, ref: str | None = None, previous: str | None = None):
        self.root = Path(root)
        self.kind = kind
        self.ref = ref
        self.previous_ref = previous
        self._modes: dict[str, str] | None = None
        self._oids: dict[str, str] = {}
        self._previous: SnapshotReader | None = None
        self._historical: bool | None = None
        if kind == 'ref':
            if not isinstance(ref, str) or not FULL_SHA.fullmatch(ref):
                raise SnapshotError('snapshot requires full commit SHA')
            if git_bytes(self.root, 'rev-parse', '--verify', ref + '^{commit}').decode().strip() != ref:
                raise SnapshotError('snapshot is not exact commit')
        elif kind not in ('index', 'worktree') or ref is not None:
            raise SnapshotError('invalid snapshot kind')

    @property
    def modes(self) -> dict[str, str]:
        if self._modes is None:
            out: dict[str, str] = {}
            raw = (git_bytes(self.root, 'ls-tree', '-r', '-z', '--full-tree', self.ref or '')
                   if self.kind == 'ref' else git_bytes(self.root, 'ls-files', '--stage', '-z'))
            for record in raw.split(b'\0'):
                if not record:
                    continue
                meta, name = record.split(b'\t', 1)
                mode, second, third = meta.decode('ascii').split()
                path = name.decode('utf-8')
                if not canonical_path(path) or path in out or (self.kind != 'ref' and third != '0'):
                    raise SnapshotError('unsafe/ambiguous snapshot path: ' + path)
                out[path] = mode
                self._oids[path] = third if self.kind == 'ref' else second
            self._modes = out
        return self._modes

    def read_bytes(self, path: str) -> bytes | None:
        if not canonical_path(path):
            return None
        mode = self.modes.get(path)
        if self.kind == 'worktree':
            if mode is not None and mode not in REGULAR_MODES:
                return None
            return safe_worktree_bytes(self.root, path)
        if mode not in REGULAR_MODES:
            return None
        return immutable_blob(self.root, self._oids[path])

    def __call__(self, path: str) -> str | None:
        data = self.read_bytes(path)
        try:
            return data.decode('utf-8') if data is not None else None
        except UnicodeDecodeError:
            return None

    def prior(self) -> SnapshotReader | None:
        if self._previous is None:
            ref = self.previous_ref
            if ref is None and self.kind != 'ref':
                ref = git_bytes(self.root, 'rev-parse', '--verify', 'HEAD^{commit}').decode().strip()
            if ref:
                self._previous = SnapshotReader(self.root, 'ref', ref)
        return self._previous

    def ancestor(self, older: str, newer: str) -> bool:
        if not (FULL_SHA.fullmatch(older) and FULL_SHA.fullmatch(newer)):
            return False
        try:
            result = subprocess.run(['git', 'merge-base', '--is-ancestor', older, newer], cwd=self.root,
                                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
            return result.returncode == 0
        except OSError:
            return False

    def candidate_exists(self, candidate: str) -> bool:
        head = self.ref if self.kind == 'ref' else git_bytes(self.root, 'rev-parse', '--verify', 'HEAD^{commit}').decode().strip()
        return bool(head and self.ancestor(candidate, head))

    def historical(self, roots: Iterable[str]) -> bool:
        if self.kind != 'ref' or self.ref is None:
            return False
        if self._historical is None:
            self._historical = any(self.ancestor(self.ref, tip) for tip in roots)
        return self._historical


def fs_reader(path: str) -> str | None:
    data = safe_worktree_bytes(ROOT, path)
    try:
        return data.decode('utf-8') if data is not None else None
    except UnicodeDecodeError:
        return None


def as_snapshot(reader: TextReader) -> TextReader:
    return SnapshotReader(ROOT, 'worktree') if reader is fs_reader else reader


def reader_bytes(reader: TextReader, path: str) -> bytes | None:
    if not canonical_path(path):
        return None
    if isinstance(reader, SnapshotReader):
        return reader.read_bytes(path)
    # Pure in-memory unit fixture; actual production calls use SnapshotReader.
    text = reader(path)
    return text.encode('utf-8') if isinstance(text, str) else None


def blob_sha(data: bytes) -> str:
    return hashlib.sha1(b'blob ' + str(len(data)).encode('ascii') + b'\0' + data).hexdigest()


def canonical_json_sha(value: Any) -> str:
    return hashlib.sha256(json.dumps(value, sort_keys=True, separators=(',', ':'), ensure_ascii=False).encode('utf-8')).hexdigest()


def code_indented(line: str) -> bool:
    """Four visual columns or a tab stop constitute block-code indentation."""
    return len(line.expandtabs(4)) - len(line.expandtabs(4).lstrip(' ')) >= 4


# The forward evidence format is a deliberately restricted Markdown
# profile, not an approximation of all GFM container/HTML semantics.
_LIST_MARKER = re.compile(r'(?:[-+*]|\d{1,9}[.)])[ \t]+')
_RAW_HTML = re.compile(r'<(?:[!?]|/?[A-Za-z][A-Za-z0-9-]*(?=[\s/>]|$))')
_NARRATIVE = re.compile(r'[^|:<>\[\]`*~\\]+')
_SPEC_PLACEHOLDERS = re.compile(r'<(?:letter|actual-base-SHA)>')


def outside_inline_code(line: str) -> str:
    """Mask complete same-line code spans; do not guess multiline code state."""
    runs = list(re.finditer(r'`+', line))
    parts = []
    pos = 0
    i = 0
    while i < len(runs):
        opener = runs[i]
        # An escaped backtick is literal, not a code opener. A backtick
        # inside an already-open code span has no escaping semantics.
        slashes = len(line[:opener.start()]) - len(line[:opener.start()].rstrip('\\'))
        if slashes % 2:
            i += 1
            continue
        end = next((j for j in range(i+1, len(runs))
                    if len(runs[j][0]) == len(opener[0])), None)
        if end is None:
            raise SnapshotError('unsupported multiline or unbalanced inline code: '+line.strip())
        parts.extend((line[pos:opener.start()], ' '))
        pos = runs[end].end()
        i = end+1
    parts.append(line[pos:])
    return ''.join(parts)


def check_proof_markup(line: str, spec_prose: bool) -> None:
    """Fail closed on structural forms outside the supported proof grammar.

    Spec narrative can retain simple quotations and sublists, but they
    cannot contain evidence fields, table rows or nested markup. The two
    existing angle placeholders in P0-F03 are ordinary inline prose only.
    """
    plain = outside_inline_code(line)
    stripped = plain.lstrip()
    marker = _LIST_MARKER.match(stripped)
    payload = stripped[marker.end():] if marker else stripped
    nested = bool(stripped.startswith('>') or
                  (marker and (plain != stripped or payload.startswith('>') or
                               _LIST_MARKER.match(payload) or re.match(r'^(?:`{3,}|~{3,})',payload))))
    if nested:
        narrative = stripped[1:].strip() if stripped.startswith('>') else payload.strip()
        # Never allow a quote/sublists to supply a heading, field, table,
        # case identifier or a second-level Markdown container.
        if (not spec_prose or not narrative or not _NARRATIVE.fullmatch(narrative)
                or narrative.startswith(('#','-','+','>'))
                or re.search(r'\bP\d-F\d{2}-T\d+\b',narrative)):
            raise SnapshotError('unsupported nested Markdown evidence: '+line.strip())
    if spec_prose and not marker and not stripped.startswith(('#','>','|')) and '|' not in plain:
        # Preserve existing literal inline notation, never an HTML block or
        # a field/table cell. These spellings cannot open a literal HTML tag.
        plain = _SPEC_PLACEHOLDERS.sub('',plain) if not stripped.startswith('<') else plain
    if _RAW_HTML.search(plain):
        raise SnapshotError('unsupported raw HTML evidence: '+line.strip())


def outside_fences(text: str, *, proof: bool = False, spec_prose: bool = False) -> list[str]:
    """Visible Markdown lines in the canonical evidence subset.

    Ignore fenced examples and standalone HTML comments. Preserve visible
    text beside same-line editorial comments, including contradictory fields
    and table rows. Refuse ambiguous comment placement instead of silently
    dropping a visible line or manufacturing a canonical token. Proof mode
    rejects unsupported containers/HTML and ambiguous indented code; use
    top-level fenced examples for literal output.
    """
    fence: tuple[str, int] | None = None
    comment = False
    indented_code = False
    block_boundary = True
    lines = []

    def boundary() -> None:
        # Removing a non-evidence block must never concatenate its neighbors.
        if lines and lines[-1].strip():
            lines.append('')

    # Python splitlines also treats Unicode/control separators as line ends;
    # CommonMark/GFM only recognizes CR, LF and CRLF. Do not let an
    # unsupported separator manufacture a closing fence or visible proof.
    if proof and re.search(r'[\x0b\x0c\x1c-\x1e\x85\u2028\u2029]', text):
        raise SnapshotError('unsupported non-Markdown line separator in evidence')
    for line in text.splitlines():
        if comment:
            end = line.find('-->')
            if end < 0:
                continue
            if line[end+3:].strip():
                raise SnapshotError('visible suffix after multiline HTML comment')
            comment = False
            boundary()
            block_boundary = True
            continue
        # Indented code cannot interrupt a paragraph or a contiguous table.
        # At a block boundary it is a sample, not visible evidence. Keep a
        # separator so unrelated table fragments cannot be joined by removal.
        if not fence:
            if indented_code and (not line.strip() or code_indented(line)):
                continue
            if indented_code:
                indented_code = False
                block_boundary = True
            if block_boundary and line.strip() and code_indented(line):
                if proof:
                    raise SnapshotError('unsupported indented code or nested evidence: '+line.strip())
                indented_code = True
                boundary()
                continue
        match = re.match(r'^ {0,3}(`{3,}|~{3,})(.*)$', line)
        if fence:
            # Only ASCII spaces/tabs may follow a real closing fence.
            # In particular, NBSP is literal code-block content.
            if match and match[1][0] == fence[0] and len(match[1]) >= fence[1] and not match[2].strip(' \t'):
                fence = None
                block_boundary = True
            continue
        # CommonMark/GFM forbid backticks in a backtick fence's info string.
        # A complete leading inline span is visible text, not a block opener.
        # In proof mode an unbalanced span then fails the inline-code check.
        if match and match[1][0] == '`' and '`' in match[2]:
            match = None
        if match:
            if proof and not line.startswith(match[1]):
                raise SnapshotError('unsupported indented or nested evidence fence')
            boundary()
            fence = (match[1][0], len(match[1]))
            block_boundary = True
            continue
        if '<!--' not in line:
            if proof:
                check_proof_markup(line, spec_prose)
            lines.append(line)
            block_boundary = not line.strip() or bool(re.match(r'^ {0,3}#{1,6}(?:\s|$)',line))
            continue
        rest, visible = line, ''
        while '<!--' in rest:
            before, _, after = rest.partition('<!--')
            visible += before
            end = after.find('-->')
            if end < 0:
                if visible.strip():
                    raise SnapshotError('multiline HTML comment interrupts visible evidence')
                boundary()
                comment = True
                block_boundary = True
                rest = ''
                break
            if '<!--' in after[:end]:
                raise SnapshotError('nested HTML comment in evidence')
            rest = after[end+3:]
            if not visible.strip() and rest.strip():
                raise SnapshotError('visible suffix after standalone HTML comment')
            # A zero-width comment between tokens could change field names,
            # case IDs, severities, or verdicts. Require an unambiguous
            # boundary instead of combining the fragments or losing either.
            if visible and rest and not visible[-1].isspace() and not rest[0].isspace():
                raise SnapshotError('HTML comment splits a visible token')
            visible += ' '
        visible += rest
        if visible.strip():
            if proof:
                check_proof_markup(visible, spec_prose)
            lines.append(visible.rstrip())
            block_boundary = bool(re.match(r'^ {0,3}#{1,6}(?:\s|$)',visible))
        else:
            # Standalone HTML blocks interrupt pipe tables; inline editorial
            # comments retain the visible line above.
            boundary()
            block_boundary = True
    if fence or comment:
        raise SnapshotError('unclosed Markdown fence or HTML comment')
    return lines


def link_labels(text: str) -> str:
    """Keep visible Markdown link/image labels, not destinations or ref IDs.

    Support balanced brackets/parentheses and escapes, including nested
    destination parentheses. Discovery only: original source still has to
    satisfy exact canonical spelling for positive evidence.
    """
    def closing(start: int, opener: str, closer: str) -> int | None:
        depth = 1
        j = start+1
        while j < len(text):
            if text[j] == '\\':
                j += 2
                continue
            if text[j] == opener:
                depth += 1
            elif text[j] == closer:
                depth -= 1
                if depth == 0:
                    return j
            j += 1
        return None
    parts = []
    i = 0
    while i < len(text):
        if text[i] != '[':
            parts.append(text[i])
            i += 1
            continue
        end = closing(i,'[',']')
        if end is None:
            parts.append(text[i])
            i += 1
            continue
        after = end+1
        # Inline links and full/collapsed reference links use their first
        # bracketed label. Shortcut links retain that same visible label.
        if after < len(text) and text[after] in '([':
            closer = ')' if text[after]=='(' else ']'
            tail = closing(after,text[after],closer)
            if tail is not None:
                after = tail+1
        if parts and parts[-1]=='!':
            parts.pop()
        parts.append(text[i+1:end])
        i = after
    return ''.join(parts)


def visible_field_label(line: str) -> str:
    """Recognize field-shaped lines, including noncanonical rendered list markup.

    Discovery is deliberately broader than acceptance. Never normalize a
    noncanonical field into positive evidence.
    """
    plain = html.unescape(line).strip()
    plain = re.sub(r'<[^>]*>', '', plain).strip()
    while True:
        reduced = re.sub(r'^(?:>\s*|[-+*]\s+|\d{1,9}[.)]\s+|#{1,6}\s+|\[[ xX]\]\s+)', '', plain).lstrip()
        if reduced == plain:
            break
        plain = reduced
    plain = link_labels(plain)
    if ':' not in plain:
        return ''
    name = plain.split(':', 1)[0]
    name = re.sub(r'[\x60*_~\\\[\]]', '', name)
    return ' '.join(name.split()).casefold()


def markdown_table_cells(line: str) -> list[str]:
    """Parse the supported pipe-table subset; outer pipes/indent are optional.

    Count all visible rows, not only rows that begin with a literal pipe.
    Escaped pipes are outside the evidence grammar: refuse rather than
    guessing cell identity. Use prose or artifact links for complex values.
    """
    row = line.strip()
    if '|' not in row or '\\|' in row:
        raise SnapshotError('unsupported or malformed evidence table row')
    if row.startswith('|'):
        row = row[1:]
    if row.endswith('|'):
        row = row[:-1]
    return [cell.strip() for cell in row.split('|')]


def evidence_table(text: str, heading: str, columns: tuple[str, ...],
                   errors: list[str], label: str) -> list[list[str]]:
    """One canonical named table. Discover every visible pipe row in its section.

    Require a contiguous table with exact header/width. Prose before the
    table is fine; after the table, use a separate named section. This
    prevents GFM continuation rows or alternate layout from disappearing.
    """
    try:
        lines = outside_fences(text, proof=True)
        headings = [(i, re.match(r'^\s*(#{1,6})[ \t]+(.+?)\s*#*\s*$', line))
                    for i, line in enumerate(lines)]
        positions = [i for i, m in headings if m and len(m[1]) == 2 and m[2] == heading]
        if len(positions) != 1 or lines[positions[0]] != '## '+heading:
            raise SnapshotError('missing/duplicate/noncanonical table section '+heading)
        start = positions[0]+1
        end = next((i for i,m in headings if i >= start and m), len(lines))
        block = lines[start:end]
        first = next((i for i,line in enumerate(block) if '|' in line), None)
        if first is None:
            raise SnapshotError('missing canonical table '+heading)
        if first > 0 and block[first-1].strip():
            raise SnapshotError('table must begin at a Markdown block boundary '+heading)
        if code_indented(block[first]) or (first+1 < len(block) and code_indented(block[first+1])):
            raise SnapshotError('indented code cannot establish table header '+heading)
        parsed = []
        ended = False
        for line in block[first:]:
            if not line.strip():
                ended = True
                continue
            if ended or '|' not in line:
                raise SnapshotError('noncontiguous or ambiguous row in '+heading)
            cells = markdown_table_cells(line)
            if len(cells) != len(columns):
                raise SnapshotError('table column count mismatch in '+heading)
            parsed.append(cells)
        if (len(parsed) < 2 or tuple(parsed[0]) != columns or
                not all(re.fullmatch(r':?-{3,}:?', c) for c in parsed[1])):
            raise SnapshotError('invalid canonical table header '+heading)
        return parsed[2:]
    except SnapshotError as exc:
        errors.append(f'{label}: {exc}')
        return []


def markdown_heading(line: str) -> bool:
    return bool(re.match(r'^ {0,3}#{1,6}(?:[ \t]|$)', line))


def visible_headings(lines: list[str]) -> list[tuple[int, int, str, bool]]:
    """Discover top-level ATX and Setext headings before canonical checks.

    The last item records exact ATX spelling. Setext is discovery only;
    it cannot establish a required canonical evidence/Skill section.
    """
    result = []
    for i, line in enumerate(lines):
        match = re.fullmatch(r' {0,3}(#{1,6})(?:[ \t]+(.*)|$)', line)
        if match:
            title = re.sub(r'(?:^|[ \t]+)#+[ \t]*$', '', match[2] or '').strip(' \t')
            result.append((i, len(match[1]), title, line == match[1]+' '+title))
        elif i and re.fullmatch(r' {0,3}(?:=+|-+)[ \t]*', line):
            previous = lines[i-1]
            if (previous.strip() and not markdown_heading(previous) and not code_indented(previous)
                    and not re.match(r'^ {0,3}(?:[-+*][ \t]+|\d{1,9}[.)][ \t]+|>|[|])', previous)
                    and not re.fullmatch(r' {0,3}(?:=+|-+)[ \t]*', previous)):
                result.append((i-1, 1 if line.lstrip().startswith('=') else 2, previous.strip(), False))
    return result


def reference_definition_end(lines: list[str], start: int) -> int | None:
    """A standalone link definition at a block boundary, not a bullet field.

    Use a conservative grammar. Never discard a definition-looking
    continuation of rendered text. Include an optional destination/title
    continuation and check balanced destination parentheses.
    """
    match = re.fullmatch(r' {0,3}\[(?:\\.|[^\[\]\\])+\]:[ \t]*(.*)', lines[start])
    if not match:
        return None
    dest = match[1].strip()
    end = start+1
    if not dest:
        if end >= len(lines) or not lines[end].strip() or code_indented(lines[end]):
            return None
        dest = lines[end].strip()
        end += 1
    title = r'(?:"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|\((?:\\.|[^()\\])*\))'
    value = re.fullmatch(r'(<[^<>\n]*>|[^\s<>]+)(?:[ \t]+('+title+r'))?', dest)
    if not value:
        return None
    target = value[1]
    if not target.startswith('<'):
        depth = 0
        escaped = False
        for c in target:
            if escaped:
                escaped = False
            elif c == '\\':
                escaped = True
            elif c == '(':
                depth += 1
            elif c == ')':
                depth -= 1
                if depth < 0:
                    return None
        if depth or escaped:
            return None
    if value[2] is None and end < len(lines) and not code_indented(lines[end]) and re.fullmatch(title, lines[end].strip()):
        end += 1
    return end


def field_sources(lines: list[str]) -> Iterable[tuple[str, str]]:
    """Inspect raw source and possible rendered continuations separately.

    Discover wrapped field labels without accepting a wrapped field as
    canonical positive proof. Blank lines, headings, explicit list starts,
    quote markers and pipe-table rows delimit supported field blocks.
    Inspect every line, including field starts inside a continuation.
    """
    boundary = True
    i = 0
    while i < len(lines):
        line = lines[i]
        if not line.strip():
            boundary = True
            i += 1
            continue
        if markdown_heading(line):
            yield line, line
            boundary = True
            i += 1
            continue
        if boundary:
            end = reference_definition_end(lines, i)
            if end is not None:
                i = end
                continue
        j = i+1
        if '|' not in line:
            while j < len(lines):
                next_line = lines[j]
                if (not next_line.strip() or markdown_heading(next_line)
                        or re.match(r'^\s*(?:[-+*][ \t]+|\d{1,9}[.)][ \t]+|>|[|])', next_line)):
                    break
                j += 1
        yield line, '\n'.join(lines[i:j])
        boundary = False
        i += 1


def exact_fields(text: str, names: Iterable[str], errors: list[str], label: str,
                 sections: dict[str, str | None] | None = None) -> dict[str, str]:
    """Canonical bullet fields in their designated visible report sections."""
    wanted = {name.casefold(): name for name in names}
    found: dict[str, list[str]] = {name: [] for name in wanted.values()}
    try:
        lines = outside_fences(text, proof=True)
    except SnapshotError as exc:
        errors.append(f'{label}: {exc}')
        return {}
    current = None
    seen_headings: list[str] = []
    title_seen = False
    for line, logical in field_sources(lines):
        heading = re.match(r'^ {0,3}(#{1,6})[ \t]+(.+?)\s*$', line)
        if heading:
            if len(heading[1]) == 1 and not title_seen and current is None and not any(found.values()):
                title_seen = True
            else:
                current = heading[2] if len(heading[1]) == 2 and line == '## ' + heading[2] else '<other heading>'
                seen_headings.append(current)
        raw_key = wanted.get(visible_field_label(line))
        wrapped_key = wanted.get(visible_field_label(logical))
        key = raw_key or wrapped_key
        if key is None:
            continue
        canonical = re.fullmatch(r'- \*\*' + re.escape(key) + r':\*\* (\S(?:.*\S)?)', line)
        if not canonical or logical != line or (wrapped_key is not None and wrapped_key != key):
            errors.append(f'{label}: noncanonical or wrapped field {key}')
            found[key].append('')
        elif sections is not None and current != sections.get(key):
            errors.append(f'{label}: field {key} outside canonical section {sections.get(key)!r}')
            found[key].append('')
        else:
            found[key].append(canonical[1])
    if sections is not None:
        for section in set(sections.values()) - {None}:
            if seen_headings.count(section) != 1:
                errors.append(f'{label}: expected exactly one canonical section {section!r}')
    out = {}
    for key, values in found.items():
        if len(values) != 1 or not values[0]:
            errors.append(f'{label}: expected exactly one nonempty {key} field')
        else:
            out[key] = values[0]
    return out


def unquote_code(value: str) -> str:
    return value[1:-1] if len(value) > 2 and value.startswith('`') and value.endswith('`') else value


def path_label(path: Path) -> str:
    try: return path.relative_to(ROOT).as_posix()
    except ValueError: return str(path)


def parse_json_text(text: str | None, label: str, errors: list[str]) -> dict[str, Any] | None:
    if text is None: errors.append(f'missing JSON file: {label}'); return None
    try: value = json.loads(text)
    except json.JSONDecodeError as exc: errors.append(f'invalid JSON in {label}: {exc}'); return None
    if not isinstance(value, dict): errors.append(f'JSON root must be an object: {label}'); return None
    return value


def read_json(path: Path, errors: list[str]) -> dict[str, Any] | None:
    try: return parse_json_text(path.read_text(encoding='utf-8'), path_label(path), errors)
    except (FileNotFoundError, UnicodeDecodeError): errors.append(f'missing/unreadable JSON file: {path_label(path)}'); return None


def reader_path_exists(reader: TextReader, value: Any) -> bool:
    return canonical_path(value) and reader(value) is not None


def report_contains(reader: TextReader, path: str, required: Iterable[str], errors: list[str], label: str) -> None:
    text = reader(path)
    if text is None: errors.append(f'{label} references missing report: {path}'); return
    for marker in required:
        if marker not in text: errors.append(f'{label} report {path} does not contain required marker {marker!r}')
