#!/usr/bin/env python3
"""ADR-0015 exact-snapshot Skill inventory, parity and deterministic exports."""
from __future__ import annotations
import argparse
import hashlib
import html
import json
import re
import stat
import sys
import zipfile
from pathlib import Path, PurePosixPath
from governance_config import ROOT, SKILL_AUTH_BASE, SKILL_NAMES, SKILL_FILES, SKILL_ROOTS, SKILL_TOOL_FILES, skill_protected
from governance_io import SnapshotReader, SnapshotError, FULL_SHA, REGULAR_MODES, canonical_path, git_bytes, outside_fences, evidence_table, link_labels, visible_headings

HEADINGS = ('When to use', 'Required inputs and tools', 'Procedure',
            'Scope and stop conditions', 'Validation and Definition of Done', 'Deliverable and handoff')
NAME_RE = re.compile(r'[a-z0-9]+(?:-[a-z0-9]+)*')
REFERENCE = re.compile(r'`(repo|pkg):([^`]+)`')
SECRET = re.compile(r'(?i)(?:-----BEGIN [A-Z ]*PRIVATE KEY-----|(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-[A-Za-z0-9_-]{20,}))')
ZIP_TIME = (1980, 1, 1, 0, 0, 0)


def problem(errors: list[str], path: str, detail: str) -> None:
    errors.append(f'SKILL {path}: {detail}')


def section_words(content: list[str]) -> str:
    """Return visible content beyond reference metadata and placeholder items.

    Conservatively exclude definition-shaped paragraphs (including wrapped
    metadata); separate substantive instructions with a blank line. Check
    individual lines/items so a collection of placeholders cannot establish
    a nonempty section. Semantic instruction quality still requires review.
    """
    blocks = re.split(r'\n(?:[ \t]*\n)+', '\n'.join(content).strip())
    substantive = []
    for block in blocks:
        if re.match(r'(?s)^ {0,3}\[(?:\\.|[^\[\]\\])+\]:', block):
            continue
        for line in block.split('\n'):
            item = re.sub(r'^ {0,3}(?:[-+*]|\d{1,9}[.)])(?:[ \t]+|$)', '', line).strip()
            item = re.sub(r'^\[[ xX]\](?:[ \t]+|$)', '', item)
            # Ignore link destinations and simple markup/punctuation when
            # recognizing placeholder-only content, not when checking paths.
            plain = link_labels(html.unescape(item))
            plain = re.sub(r'(?i)\bn/a\b', 'placeholder', plain)
            tokens = re.findall(r'[^\W_]+', plain, flags=re.UNICODE)
            collapsed = ''.join(token.casefold() for token in tokens)
            placeholder = (collapsed in {'todo', 'tbd', 'placeholder', 'na', 'none',
                                         'pending', 'unknown', 'notrun', 'notavailable', 'notapplicable'}
                           or bool(tokens) and all(token.casefold() in {'todo', 'tbd', 'placeholder'}
                                                  for token in tokens))
            if tokens and not placeholder:
                substantive.append(line)
    return '\n'.join(substantive)


def validate_document(name: str, raw: bytes, path: str, reader: SnapshotReader, errors: list[str]) -> None:
    try:
        text = raw.decode('utf-8')
    except UnicodeDecodeError:
        problem(errors, path, 'not UTF-8'); return
    if '\r' in text or '\x00' in text or not text.endswith('\n'):
        problem(errors, path, 'expected LF-terminated UTF-8 bytes'); return
    # Keep non-GFM separators intact for the proof scanner to reject.
    lines = text.split('\n')
    # JSON-quoted scalar is a deliberately portable YAML subset. Exactly two
    # keys in this order, no aliases, duplicate keys, multiline YAML or tags.
    if len(lines) < 5 or lines[0] != '---' or lines[3] != '---' or not lines[1].startswith('name: ') or not lines[2].startswith('description: '):
        problem(errors, path, 'expected exact name/description front matter'); return
    actual = lines[1][6:]
    if not NAME_RE.fullmatch(actual) or len(actual) > 64 or actual != name:
        problem(errors, path, 'name must match canonical lowercase directory')
    try:
        description = json.loads(lines[2][13:])
        if not isinstance(description, str) or not description.strip() or len(description) > 1024 or any(c in description for c in '\r\n<>'):
            raise ValueError('description')
    except (ValueError, TypeError):
        problem(errors, path, 'description must be a nonempty JSON-quoted single-line string <=1024 chars')
    try:
        body = outside_fences('\n'.join(lines[4:]), proof=True)
    except SnapshotError as exc:
        problem(errors, path, str(exc)); return
    headings = [h for h in visible_headings(body) if h[1] == 2]
    if tuple(h[2] for h in headings) != HEADINGS or not all(h[3] for h in headings):
        problem(errors, path, 'six required unique headings must appear in order outside fences with canonical spelling')
    for index, (start, _, h, _) in enumerate(headings):
        end = headings[index+1][0] if index+1 < len(headings) else len(body)
        if not section_words(body[start+1:end]):
            problem(errors, path, 'empty or placeholder-only section: ' + h)
    if SECRET.search(text):
        problem(errors, path, 'credential-like content forbidden')
    # Reference syntax is explicit. No package resources exist except SKILL.md.
    # External URLs are informational. Reject unmarked local Markdown links.
    for tag, target in REFERENCE.findall(text):
        if not canonical_path(target):
            problem(errors, path, 'unsafe reference: ' + target); continue
        resolved = target if tag == 'repo' else (PurePosixPath(path).parent / target).as_posix()
        if tag == 'pkg' and resolved != path:
            problem(errors, path, 'unregistered package resource: ' + target); continue
        if reader.read_bytes(resolved) is None:
            problem(errors, path, 'missing or nonregular reference: ' + resolved)
    for target in re.findall(r'\]\(([^)]+)\)', text):
        if not target.startswith(('https://', 'http://', '#')):
            problem(errors, path, 'use explicit repo:/pkg: reference instead of local Markdown link: ' + target)
    # Reject malformed explicit reference tokens rather than silently ignoring them.
    if len(re.findall(r'`(?:repo|pkg):', text)) != len(REFERENCE.findall(text)):
        problem(errors, path, 'malformed explicit reference')


def worktree_inventory(reader: SnapshotReader) -> set[str]:
    paths = {p for p in reader.modes if skill_protected(p) and p not in SKILL_TOOL_FILES}
    for raw in git_bytes(reader.root, 'ls-files', '--others', '--exclude-standard', '-z').split(b'\0'):
        if raw:
            p = raw.decode('utf-8')
            if skill_protected(p) and p not in SKILL_TOOL_FILES:
                paths.add(p)
    # Walk actual package roots, including ignored/untracked children. Do not
    # follow symlinks, junction-like non-directory entries, or submodules.
    for root_name in SKILL_ROOTS:
        root = reader.root / root_name
        ancestor = reader.root
        for part in PurePosixPath(root_name).parts:
            ancestor /= part
            try:
                mode = ancestor.lstat().st_mode
            except FileNotFoundError:
                break
            if not stat.S_ISDIR(mode):
                paths.add(ancestor.relative_to(reader.root).as_posix()); break
        else:
            pending = [root]
            while pending:
                directory = pending.pop()
                for child in directory.iterdir():
                    rel = child.relative_to(reader.root).as_posix()
                    mode = child.lstat().st_mode
                    if stat.S_ISDIR(mode):
                        # Empty extra directories are also invalid package inventory.
                        if not any(p.startswith(rel + '/') for p in SKILL_FILES):
                            paths.add(rel)
                        pending.append(child)
                    else:
                        paths.add(rel)
    return paths


def package_inventory(reader: SnapshotReader) -> set[str]:
    if reader.kind == 'worktree':
        return worktree_inventory(reader)
    return {p for p in reader.modes if skill_protected(p) and p not in SKILL_TOOL_FILES}


def installed_required(reader: SnapshotReader, prior: SnapshotReader | None = None) -> bool:
    if reader.kind == 'worktree':
        return True  # current new validator executes in installed checkout
    ref = reader.ref if reader.kind == 'ref' else git_bytes(reader.root, 'rev-parse', '--verify', 'HEAD^{commit}').decode().strip()
    if ref and ref != SKILL_AUTH_BASE and reader.ancestor(SKILL_AUTH_BASE, ref):
        return True
    return bool(SKILL_TOOL_FILES & reader.modes.keys() or
                (prior and SKILL_TOOL_FILES & prior.modes.keys()) or package_inventory(reader))


def validate_routes(raw: bytes, errors: list[str]) -> None:
    path = 'docs/skills/INDEX.md'
    try:
        text = raw.decode('utf-8')
    except UnicodeError as exc:
        problem(errors, path, str(exc)); return
    rows = evidence_table(text, 'Routes', ('Skill','Trigger / route'), errors, 'SKILL '+path)
    names = []
    for name, route in rows:
        if not route or route.casefold() in {'todo','tbd','placeholder','...','n/a'}:
            problem(errors, path, 'invalid route row: '+name)
        names.append(name)
    if tuple(names) != SKILL_NAMES:
        problem(errors, path, 'routing names/order mismatch: ' + repr(names))


def validate_skill_snapshot(reader: SnapshotReader, errors: list[str], required: bool = True) -> None:
    try:
        inventory = package_inventory(reader)
        if not required and not inventory and not (SKILL_TOOL_FILES & reader.modes.keys()):
            return
        if inventory != SKILL_FILES:
            problem(errors, reader.kind, f'inventory mismatch missing={sorted(SKILL_FILES-inventory)} extra={sorted(inventory-SKILL_FILES)}')
        for path in sorted(SKILL_FILES | SKILL_TOOL_FILES):
            if reader.read_bytes(path) is None:
                problem(errors, path, 'missing or nonregular file')
        index = reader.read_bytes('docs/skills/INDEX.md')
        if index is not None:
            validate_routes(index, errors)
        for name in SKILL_NAMES:
            canonical = f'.agents/skills/{name}/SKILL.md'
            adapter = f'.claude/skills/{name}/SKILL.md'
            a, b = reader.read_bytes(canonical), reader.read_bytes(adapter)
            if a is not None:
                validate_document(name, a, canonical, reader, errors)
            if a is None or b is None or a != b:
                problem(errors, adapter, 'canonical/adapter bytes differ')
        # A current worktree may be unstaged, but the release proof is index/ref
        # byte equality, never a normalized worktree claim. LF is enforced above.
    except (OSError, SnapshotError, UnicodeError, ValueError) as exc:
        problem(errors, reader.kind, str(exc))


def verify_archive(path: Path, name: str, canonical: bytes) -> None:
    expected = f'{name}/SKILL.md'
    with zipfile.ZipFile(path, 'r') as archive:
        infos = archive.infolist()
        if len(infos) != 1 or infos[0].filename != expected:
            raise SnapshotError('archive inventory mismatch: ' + name)
        info = infos[0]
        if (not canonical_path(info.filename) or info.create_system != 3 or info.external_attr != (0o100644 << 16)
                or info.date_time != ZIP_TIME or info.compress_type != zipfile.ZIP_STORED
                or info.extra or info.comment or archive.comment or info.flag_bits & 1):
            raise SnapshotError('archive mode/name/metadata mismatch: ' + name)
        if archive.read(info) != canonical or archive.testzip() is not None:
            raise SnapshotError('archive extracted bytes differ: ' + name)


def export_skills(root: Path, ref: str, output: Path) -> dict[str, str]:
    if not FULL_SHA.fullmatch(ref) or ref == '0' * 40:
        raise SnapshotError('export requires exact full commit SHA')
    root, output = root.resolve(), output.resolve()
    if output == root or root in output.parents:
        raise SnapshotError('export directory must be outside repository')
    if output.exists() and (not output.is_dir() or any(output.iterdir())):
        raise SnapshotError('export output directory must be empty/new')
    reader = SnapshotReader(root, 'ref', ref)
    errors: list[str] = []
    validate_skill_snapshot(reader, errors)
    if errors:
        raise SnapshotError('; '.join(errors))
    output.mkdir(parents=True, exist_ok=True)
    result = {}
    for name in SKILL_NAMES:
        data = reader.read_bytes(f'.agents/skills/{name}/SKILL.md')
        if data is None:
            raise SnapshotError('canonical blob missing: ' + name)
        archive = output / (name + '.zip')
        info = zipfile.ZipInfo(f'{name}/SKILL.md', ZIP_TIME)
        info.create_system = 3
        info.external_attr = 0o100644 << 16
        info.compress_type = zipfile.ZIP_STORED
        with zipfile.ZipFile(archive, 'x', compression=zipfile.ZIP_STORED) as z:
            z.writestr(info, data)
        verify_archive(archive, name, data)
        result[archive.name] = hashlib.sha256(archive.read_bytes()).hexdigest()
    return result


def review_integrity(rest: dict, graphql: dict, binding: dict, reviewer_id: int, review_id: int,
                     reviews: list[dict], previous: dict | None = None,
                     owner_binding: dict | None = None) -> dict:
    """Check authenticated observations, not live authority. Caller still verifies actual owner/reviewer/CI."""
    from datetime import datetime
    from governance_history import marker  # delayed import: existing attestation grammar unchanged

    def valid_id(value):
        return type(value) is int and value > 0

    def timestamp(value):
        if not isinstance(value, str) or not re.fullmatch(r'\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ', value):
            raise SnapshotError('review submission time unavailable')
        try:
            return datetime.strptime(value, '%Y-%m-%dT%H:%M:%SZ')
        except ValueError as exc:
            raise SnapshotError('review submission time invalid') from exc

    if (set(binding) != {'grant','repo','pr','base','head'} or
            not valid_id(binding.get('repo')) or not valid_id(binding.get('pr')) or
            not isinstance(binding.get('grant'),str) or not binding['grant'].strip() or
            any(not isinstance(binding.get(k),str) or not FULL_SHA.fullmatch(binding[k]) or binding[k]=='0'*40 for k in ('base','head'))
            or not valid_id(review_id) or not valid_id(reviewer_id)):
        raise SnapshotError('review binding incomplete')
    if not isinstance(reviews,list):
        raise SnapshotError('complete latest review inventory unavailable')
    submitted = []
    seen = set()
    for row in reviews:
        if not isinstance(row,dict) or not valid_id(row.get('id')) or row['id'] in seen:
            raise SnapshotError('review inventory identity invalid or duplicate')
        seen.add(row['id'])
        if row.get('state') == 'PENDING':
            continue
        user = row.get('user')
        if not isinstance(user,dict) or not valid_id(user.get('id')):
            raise SnapshotError('review inventory reviewer identity unavailable')
        when = timestamp(row.get('submitted_at'))
        if user['id'] == reviewer_id:
            submitted.append((when,row['id'],row))
    if not submitted:
        raise SnapshotError('reviewer has no submitted review')
    latest = max(submitted,key=lambda item:(item[0],item[1]))[2]
    if latest['id'] != review_id or latest != rest:
        raise SnapshotError('latest review replaced, stale or observation inconsistent')
    node = graphql.get('node')
    if graphql.get('errors') or not isinstance(node,dict):
        raise SnapshotError('review metadata unavailable/partial')
    body = rest.get('body')
    user = rest.get('user') or {}
    author = node.get('author') or {}
    edit_count = node.get('userContentEdits')
    node_id = rest.get('node_id')
    login = user.get('login')
    if (not isinstance(body,str) or rest.get('id') != review_id or user.get('id') != reviewer_id
            or user.get('type') != 'User' or not isinstance(login,str) or not login.strip()
            or not isinstance(node_id,str) or not node_id.strip() or node.get('id') != node_id
            or author.get('login') != login or type(author.get('databaseId')) is not int or author['databaseId'] != reviewer_id
            or node.get('body') != body or node.get('state') != 'APPROVED' or rest.get('state') != 'APPROVED'
            or rest.get('commit_id') != binding['head'] or (node.get('commit') or {}).get('oid') != binding['head']
            or node.get('submittedAt') != rest.get('submitted_at')
            or 'lastEditedAt' not in node or node['lastEditedAt'] is not None or node.get('includesCreatedEdit') is not False
            or not isinstance(edit_count,dict) or type(edit_count.get('totalCount')) is not int or edit_count['totalCount'] != 0
            or not marker(body,'AR_INDEPENDENT_REVIEW',binding)):
        raise SnapshotError('review identity/body/edit evidence denied')
    observation = {'binding': dict(binding), 'review_id': review_id, 'reviewer_id': reviewer_id,
                   'node_id': node_id, 'login': login, 'submitted_at': rest['submitted_at'],
                   'body_sha256': hashlib.sha256(body.encode('utf-8')).hexdigest()}
    if previous is not None:
        if previous != observation:
            raise SnapshotError('review identity or body changed since attestation')
        expected_owner = {**binding,'review_id':review_id,'reviewer_id':reviewer_id}
        if (not isinstance(owner_binding,dict) or owner_binding != expected_owner or
                any(type(owner_binding[k]) is not type(v) for k,v in expected_owner.items())):
            raise SnapshotError('owner record bound to another review or candidate')
    elif owner_binding is not None:
        raise SnapshotError('owner record requires the original review observation')
    return observation


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--export', action='store_true', required=True)
    parser.add_argument('--ref', required=True)
    parser.add_argument('--output-dir', required=True, type=Path)
    args = parser.parse_args()
    try:
        print(json.dumps({'ref': args.ref, 'archives': export_skills(ROOT, args.ref, args.output_dir)}, indent=2))
        return 0
    except (SnapshotError, OSError, ValueError, zipfile.BadZipFile) as exc:
        print('Skill export denied: ' + str(exc), file=sys.stderr); return 1

if __name__ == '__main__':
    raise SystemExit(main())
