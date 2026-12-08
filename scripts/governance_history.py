"""History policy: prior-base, individually scoped grants; never infer remote authority."""
from __future__ import annotations
import fnmatch
import hashlib
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Iterable
from urllib.parse import urlencode
from urllib.request import urlopen

import validate_commit_message as commit_policy
from governance_config import *
from governance_io import TextReader, fs_reader, SnapshotReader, SnapshotError
from governance_gate import validate_feature_gate
from governance_status import (adr_text_is_accepted, active_features_of, changed_feature_entries,
                               validate_lane_ownership, validate_status as _validate_status)
from governance_provenance import ref_has_provenance_scanner, validate_provenance_ref
from governance_skills import installed_required, validate_skill_snapshot

REPOSITORY = 'rua-den/ash-requiem'
REPOSITORY_ID = 1479629739
OWNER_ID = 26972759
BOOTSTRAP_BASE = 'c94475aa0cc10e4a92aa577d5b6443638cbfdcdf'
BOOTSTRAP_ID = 'ADR-0013/0014'
BOOTSTRAP_REF = 'codex/skill-auth-bootstrap'
BOOTSTRAP_PATHS = frozenset({'scripts/governance_history.py', 'scripts/test_governance_hardening.py', 'docs/GOVERNANCE_ENFORCEMENT.md'})
SOLO_BOOTSTRAP_PATH = 'docs/decisions/ADR-0035-ci48-governance-repair.md'
SOLO_BOOTSTRAP_BLOB = 'b7d9306fcbaa695166947bd349f0e08ebcd9474d'
SOLO_BOOTSTRAP_PUBLICATION = 'a577ee904570198f27e56fadc7fdd93861d133da'
SOLO_BOOTSTRAP_REF = 'codex/ci48-governance-repair'
SHA = re.compile(r'[0-9a-f]{40}')
# Pin immutable historical text, not just the ADR number. A proposed or altered
# record cannot inherit the compatibility exception. QA paths never enter the
# ordinary feature grant, even when their ADR also authorizes product paths.
LEGACY = {
    'ADR-0004-governance-hardening-and-scope-boundary.md': 'ffc937ccbc66fcffc2c8221e4b5e210b3949a531',
    'ADR-0005-p0-f02-windows-bootstrap-workflow.md': 'ed027719bcae19a0d01c5561d4feb6453f0a0199',
    'ADR-0006-keyboard-first-p0-f03.md': 'c2d2c51b2539a291983a1fda59fe001d6f73e17b',
    'ADR-0007-p0-f04-isolated-harness-ci.md': 'a724357b6e8e307dc18674709ab5de9b627eda2f',
    'ADR-0008-p0-f05-provenance-validator-and-qa.md': '15537145de3f828036678173d576378140b744d5',
    'ADR-0009-p0-f06-permanent-ci.md': '226e506b5eed0c09e52213ad267a0d5206a4121b',
    'ADR-0010-p0-f06-phase-pass-regression.md': '08d4c7e3bdd8eea8dc468203f4c75a6346ea8517',
    'ADR-0011-p1-f01-camera-evidence-qa.md': '775a8a975f366be1b8797cd230d5786113cf5289',
    'ADR-0012-p1-f01-camera-final-evidence-qa.md': '84c9909936ada09d282004ddea4f3eb8ba3dfe1e',
    'ADR-0013-ai-development-skill-system.md': 'a73c6185d389412655c14c07d027ec69ef905139',
    'ADR-0014-bootstrap-authorization-compatibility.md': '3755b165d6f2eb886fab595915038989403fee41',
}
# ADR-0007/8/9 allow candidate re-pinning with actual remote-tip validation.
# Existing valid final deliveries have immutable recorded workflow pins; the
# 0011 diagnostic repin is intentionally NOT accepted as final authorization.
QA = {
    'ADR-0007': ('p0-f04-harness-qa.yml', 'qa/p0-f04-harness', '363bc903c85b7ab715263e7f304b8292be850b19'),
    'ADR-0008': ('p0-f05-provenance-qa.yml', 'qa/p0-f05-provenance', '4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f'),
    'ADR-0009': ('p0-f06-ci-qa.yml', 'qa/p0-f06-ci', '5cc20b6cc123f629f057e67965776f7cd284fecc'),
    'ADR-0011': ('p1-f01-camera-qa.yml', 'qa/p1-f01-camera', '092f5001ca6fb1ff2df953fece6672663b54e423'),
    'ADR-0012': ('p1-f01-camera-qa.yml', 'qa/p1-f01-camera-final', '896079c5469d38f2c6a54fb0c984a401324de1ab'),
}


# Immutable, already published QA wrapper revisions, independent of product
# candidates. Historical replay verifies the exact Git object and remote branch
# ancestry; it never authorizes a fresh write on a completed QA grant.
QA_HISTORY = {
    'ADR-0007': {
        'ddb067e29638457cb481d91017bdf9cea017d689': '363bc903c85b7ab715263e7f304b8292be850b19',
    },
    'ADR-0008': {
        '982cafec793ad89d3af7bc8f46992e3431b5ccaa': 'a455e596fda15ede84e1a7a87fe9df8ebb3466a1',
        'fbe2109880e6eeff723647508757afd39f6597ed': '92de0a7ee3817d9799541863cb0566e9226ab30e',
        'af396e00be9d90d1e9cc5b69f8cc288d5ffa90a5': 'ee6f9a6fc787265e3594ff5132a8385b157ff6c0',
        '2c00acd556694b394ec614ef78392adbac187c74': '88b11f1c6e084a1ce011a6512f5970ded9dd2d24',
        'fefb5dae072f58426cb80afc89c45a5a8da970c2': '569d7d03775bd5066a3dbf8004b153eb735f0e5b',
        'f54cdd97b500844f48da915971a49351bc995b7d': '5b6aea213b9362afe0674ad7d564c74b62b997fe',
        '55962658ac2da719f88189ccb008fa3ceb4d0e02': '5b6aea213b9362afe0674ad7d564c74b62b997fe',
        'd7ce7b17dcc4c55be92dea9e32d4805679f3e7fa': '5b6aea213b9362afe0674ad7d564c74b62b997fe',
        '6a7fb2580209c58c82ccf209edd39781ab1acac0': '5b6aea213b9362afe0674ad7d564c74b62b997fe',
        '17d77769431061bd63f048300a8bf6a7127fd126': '4d7b38ba9ed16328ee1eecba17f09e8f6f0e857f',
    },
    'ADR-0009': {
        '39dd98296286c652be873d991fef64a1c591795c': '9edc5b48e4c94d19523ced117a371f8349f07c39',
        'a59ebde89d806d8c8899c16145176edcccddae5b': '5cc20b6cc123f629f057e67965776f7cd284fecc',
        '6741c8e7bd5d0e072b667980ee2c94ea1c3fe927': '5cc20b6cc123f629f057e67965776f7cd284fecc',
    },
    'ADR-0011': {'5e3024fa47340b2ea11ffb4f332cd15421cc34a0': '092f5001ca6fb1ff2df953fece6672663b54e423'},
    'ADR-0012': {'2f210d1495d71352094e86d362b26e66aca12db9': '896079c5469d38f2c6a54fb0c984a401324de1ab'},
}

class Denied(ValueError):
    """Authorization cannot be established, including missing evidence."""

@dataclass(frozen=True)
class Grant:
    identity: str
    feature: str
    paths: frozenset[str]
    kind: str = 'feature'
    source: str = ''
    base: str = ''
    candidate: str = ''
    decision_path: str = ''
    decision_blob: str = ''
    review_mode: str = ''


def require(condition: Any, message: str) -> None:
    if not condition:
        raise Denied(message)


def git_output(args: list[str]) -> str | None:
    try:
        result = subprocess.run(['git', *args], cwd=ROOT, stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, check=False)
        return result.stdout.decode('utf-8') if result.returncode == 0 else None
    except (OSError, UnicodeDecodeError):
        return None


def git_required(args: list[str]) -> str:
    result = git_output(args)
    require(result is not None, 'unreadable Git evidence: ' + ' '.join(args))
    return result


def oid(value: Any) -> str:
    require(isinstance(value, str) and SHA.fullmatch(value), 'missing or invalid full Git SHA')
    return value


def commit_oid(ref: str) -> str:
    return oid(git_required(['rev-parse', '--verify', f'{ref}^{{commit}}']).strip())


def parse_paths(output: str | None) -> list[str]:
    require(output is not None, 'unreadable Git path list')
    return [x for x in output.split('\0') if x]


def staged_files() -> list[str]:
    return parse_paths(git_required(['diff', '--cached', '--name-only', '-z', '--no-renames', 'HEAD']))


def changed_files_between(base: str, head: str) -> list[str]:
    return parse_paths(git_required(['diff', '--name-only', '-z', '--no-renames', base, head]))


def changed_files_for_commit(parent: str, commit: str) -> list[str]:
    return changed_files_between(parent, commit)

def changed_entries_across_range(deltas: Iterable[tuple[str,str,set[str],bool]]) -> set[str]:
    """Union status entries changed by every commit, including split ledgers."""
    moved=set()
    for commit, parent, _, _ in deltas:
        moved.update(changed_feature_entries(load_status_from_ref(parent), load_status_from_ref(commit)))
    return moved


def text_from_ref(ref: str, path: str) -> str | None:
    return git_output(['show', f'{ref}:{path}'])


def reader_for_ref(ref: str, previous: str | None = None) -> SnapshotReader:
    return SnapshotReader(ROOT, 'ref' if ref else 'index', commit_oid(ref) if ref else None, previous)


def load_status_from_ref(ref: str) -> dict[str, Any] | None:
    try:
        value = json.loads(text_from_ref(ref, 'docs/PROJECT_STATUS.json') or '')
        return value if isinstance(value, dict) else None
    except json.JSONDecodeError:
        return None


def path_is_protected(path: str) -> bool:
    return skill_protected(path) or any(fnmatch.fnmatchcase(path, p) for p in PROTECTED_PATTERNS)


def bootstrap_is_locked(status: dict[str, Any] | None) -> bool:
    entry = (status or {}).get('features', {}).get('P0-F01', {})
    return isinstance(entry, dict) and entry.get('status') == 'PASS'


def blob_identity(text: str) -> str:
    data = text.encode('utf-8')
    return hashlib.sha1(f'blob {len(data)}\0'.encode() + data).hexdigest()


def accepted_for_history(path: str, text: str | None) -> bool:
    # ADR-0013's owner acceptance line has an explanatory suffix; preserve its
    # exact accepted blob even though the old status predicate misses it.
    return bool(text and (adr_text_is_accepted(text, path) or
                (path == 'docs/decisions/ADR-0013-ai-development-skill-system.md' and
                 blob_identity(text) == LEGACY['ADR-0013-ai-development-skill-system.md'])))


def fields(text: str) -> dict[str, str]:
    found = {}
    for name, value in re.findall(r'^- \*\*((?:Authorized|Authorization|Product candidate|Maintenance ref|Proposed maintenance ref)[^:]*):\*\*[ \t]*([^\r\n]*)$', text, re.M):
        require(name not in found, 'duplicate authorization field: ' + name)
        require(bool(value.strip()), 'empty authorization field: ' + name)
        found[name] = value.strip()
    return found


def path_tokens(value: str) -> frozenset[str]:
    # Only explicit backtick paths, separated by comma or semicolon. No
    # silently ignored prose, traversal, absolute paths, or duplicate tokens.
    require(re.fullmatch(r'`[^`]+`(?:[ \t]*[,;][ \t]*`[^`]+`)*', value), 'ambiguous authorized paths')
    tokens = re.findall(r'`([^`]+)`', value)
    require(len(set(tokens)) == len(tokens) and all(p and not p.startswith('/') and
            not any(c in p for c in ('\\', ':', '\n', '\r')) and
            all(part not in ('', '.', '..') for part in p.split('/')) for p in tokens), 'unsafe authorized path')
    return frozenset(tokens)


def parse_adr_authorization(text: str | None, path: str | None = None) -> tuple[str | None, set[str]]:
    if not adr_text_is_accepted(text, path):
        return None, set()
    try:
        f = fields(text or '')
        require(('Authorized path' in f) != ('Authorized paths' in f), 'missing or ambiguous path field')
        feature = f.get('Authorized feature')
        require(feature in FEATURE_DEPENDENCIES, 'unknown authorized feature')
        return feature, set(path_tokens(f.get('Authorized paths', f.get('Authorized path', ''))))
    except Denied:
        return None, set()


def adr_paths_at_ref(ref: str) -> list[str]:
    if ref == '':
        return parse_paths(git_required(['ls-files', '--cached', '-z', '--', 'docs/decisions']))
    return parse_paths(git_required(['ls-tree', '-r', '--name-only', '-z', ref, 'docs/decisions']))


def authorization_base(path: str, planning: str, ref: str) -> str:
    if ref == '':
        head = commit_oid('HEAD')
        prior = text_from_ref(head, path)
        if prior is not None and prior == text_from_ref('', path):
            return authorization_base(path, planning, head)
        require(prior is None and planning == head and set(staged_files()) == {path},
                'maintenance ADR must be staged as a new file alone on its declared planning base')
        return 'staged-publication'  # Validation only; never used as prior-base authority.
    commits = git_required(['log', '--first-parent', '--no-renames', '--format=%H', '--diff-filter=A', ref, '--', path]).splitlines()
    require(len(commits) == 1, 'ambiguous maintenance authorization publication')
    base = oid(commits[0])
    require(parents(base) == [planning] and set(changed_files_between(planning, base)) == {path},
            'maintenance ADR was not published alone on its declared planning base')
    published = text_from_ref(base, path)
    require(published is not None and accepted_for_history(path, published) and published == text_from_ref(ref, path),
            'maintenance ADR must have its exact accepted blob at publication: ' + path)
    return base


def grants_at_ref(ref: str) -> tuple[Grant, ...]:
    grants = []
    bootstrap_records = set()
    for path in adr_paths_at_ref(ref):
        if not ADR_PATH_RE.fullmatch(path):
            continue
        text = text_from_ref(ref, path)
        require(text is not None, 'unreadable ADR: ' + path)
        name = path.rsplit('/', 1)[-1]
        digest = blob_identity(text)
        if not accepted_for_history(path, text):
            continue
        f = fields(text)
        if not f:
            continue  # Accepted decision without a path grant.
        feature, paths = parse_adr_authorization(text, path)
        if name in LEGACY:
            require(digest == LEGACY[name], 'immutable historical ADR identity mismatch: ' + path)
            key = name[:8]
            if key in ('ADR-0013', 'ADR-0014'):
                bootstrap_records.add(key)
                continue
            require(feature is not None and paths, 'unreadable historical grant: ' + path)
            if key in QA:
                filename, source, candidate = QA[key]
                qa_path = '.github/workflows/' + filename
                require(qa_path in paths, 'historical QA path mismatch')
                grants.append(Grant(key, feature, frozenset({qa_path}), 'qa', source, candidate=candidate))
                paths.remove(qa_path)
            if paths:
                grants.append(Grant(key, feature, frozenset(paths)))
            continue
        # New path grants must state their kind explicitly. Never infer a
        # maintenance permission from a feature header or unknown restriction.
        require(feature is not None and paths, 'unrecognized authorization in ' + path)
        ordinary = {'Authorized feature', 'Authorized paths', 'Authorized path', 'Authorization kind'}
        if f.get('Authorization kind') == 'feature':
            require(set(f) <= ordinary, 'unknown feature grant restriction: ' + path)
            grants.append(Grant(path, feature, frozenset(paths)))
        elif f.get('Authorization kind') == 'maintenance':
            expected = ordinary | {'Authorized repository', 'Authorized source ref', 'Authorized destination ref', 'Authorization planning base', 'Authorized review mode'}
            require(set(f) <= expected and f.get('Authorized repository') == str(REPOSITORY_ID) and
                    f.get('Authorized destination ref') == 'refs/heads/main', 'unknown maintenance grant restriction: ' + path)
            source = f.get('Authorized source ref', '')
            require(re.fullmatch(r'refs/heads/codex/[a-zA-Z0-9][a-zA-Z0-9_/-]*', source) and
                    '..' not in source and not source.endswith('/') and '//' not in source and
                    not any(c in p for p in paths for c in '*?['), 'maintenance requires exact paths and source')
            require(source != 'refs/heads/' + BOOTSTRAP_REF, 'bootstrap source is reserved and cannot be reissued')
            planning_base = oid(f.get('Authorization planning base'))
            base = authorization_base(path, planning_base, ref)
            mode = f.get('Authorized review mode', '')
            require(mode in {'', 'solo-advisor'}, 'unknown authorized review mode: ' + path)
            if mode == 'solo-advisor':
                require(path != SOLO_BOOTSTRAP_PATH or digest == SOLO_BOOTSTRAP_BLOB,
                        'solo-advisor bootstrap grant must bind its immutable ADR-0035 blob')
                require(solo_bootstrap_integrated(planning_base), 'solo-advisor requires an integrated ADR-0035 bootstrap')
            if path == SOLO_BOOTSTRAP_PATH and digest == SOLO_BOOTSTRAP_BLOB:
                mode = 'solo-advisor'
            grants.append(Grant(path + '@' + digest, feature, frozenset(paths), 'maintenance', source[11:], base,
                                decision_path=path, decision_blob=digest, review_mode=mode))
        else:
            raise Denied('unsupported authorization kind: ' + path)
    ancestry = subprocess.run(['git', 'merge-base', '--is-ancestor', BOOTSTRAP_BASE, ref or 'HEAD'], cwd=ROOT,
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    if ancestry.returncode == 0:
        require(bootstrap_records == {'ADR-0013', 'ADR-0014'}, 'accepted bootstrap ADR missing or modified')
    if 'ADR-0014' in bootstrap_records:
        require('ADR-0013' in bootstrap_records, 'bootstrap requires both immutable ADR records')
        grants.append(Grant(BOOTSTRAP_ID, 'P1-F03', BOOTSTRAP_PATHS, 'maintenance', BOOTSTRAP_REF, BOOTSTRAP_BASE))
    maintenance = [g for g in grants if g.kind == 'maintenance']
    require(len({g.source for g in maintenance}) == len(maintenance) and
            len({g.base for g in maintenance}) == len(maintenance), 'ambiguous or reused maintenance source/base')
    return tuple(grants)

def solo_bootstrap_integrated(ref: str) -> bool:
    """Require ADR-0035's exact preserving merge and nine-path candidate."""
    try:
        require(commit_oid(ref) != SOLO_BOOTSTRAP_PUBLICATION, 'ADR-0035 publication is not integrated')
        adr=text_from_ref(SOLO_BOOTSTRAP_PUBLICATION, SOLO_BOOTSTRAP_PATH)
        require(adr is not None and blob_identity(adr)==SOLO_BOOTSTRAP_BLOB, 'ADR-0035 blob is not immutable')
        _, authorized=parse_adr_authorization(adr, SOLO_BOOTSTRAP_PATH)
        for commit in git_required(['rev-list','--first-parent','--reverse',f'{SOLO_BOOTSTRAP_PUBLICATION}..{ref}']).splitlines():
            ps=parents(commit)
            if len(ps) != 2 or ps[0] != SOLO_BOOTSTRAP_PUBLICATION: continue
            candidate=ps[1]
            if parents(candidate) != [SOLO_BOOTSTRAP_PUBLICATION]: continue
            if tree_oid(commit) != tree_oid(candidate): continue
            if set(changed_files_between(SOLO_BOOTSTRAP_PUBLICATION,candidate)) != authorized: continue
            code=text_from_ref(candidate,'scripts/governance_history.py') or ''
            if 'solo_bootstrap_integrated' not in code: continue
            # The local shape is necessary but not authoritative. Reconcile it
            # with the one immutable GitHub delivery and its exact owner records.
            history=api_list('/pulls', {'state':'all','head':'rua-den:'+SOLO_BOOTSTRAP_REF})
            require(len(history)==1, 'ADR-0035 bootstrap source has missing or ambiguous PR history')
            pr=api('/pulls/'+str(history[0].get('number')))
            require(pr.get('state')=='closed' and pr.get('merged') is True and
                    pr.get('merge_commit_sha')==commit, 'ADR-0035 bootstrap PR is not the exact preserving integration')
            grant=Grant(SOLO_BOOTSTRAP_PATH+'@'+SOLO_BOOTSTRAP_BLOB, 'P3-F02', frozenset(authorized),
                        'maintenance', SOLO_BOOTSTRAP_REF, SOLO_BOOTSTRAP_PUBLICATION,
                        decision_path=SOLO_BOOTSTRAP_PATH, decision_blob=SOLO_BOOTSTRAP_BLOB,
                        review_mode='solo-advisor')
            require(pr_identity(pr, grant, SOLO_BOOTSTRAP_PUBLICATION, candidate)==pr.get('number') and
                    pr.get('base',{}).get('repo',{}).get('id')==REPOSITORY_ID and
                    pr.get('head',{}).get('repo',{}).get('id')==REPOSITORY_ID, 'ADR-0035 bootstrap PR binding mismatch')
            mapped=api_list('/commits/'+commit+'/pulls')
            require(len(mapped)==1 and mapped[0].get('number')==pr.get('number'), 'ADR-0035 integration commit has missing or ambiguous PR mapping')
            remote=api('/git/commits/'+commit)
            require(remote.get('sha')==commit and [p.get('sha') for p in remote.get('parents',[])]==[SOLO_BOOTSTRAP_PUBLICATION,candidate] and
                    remote.get('tree',{}).get('sha')==tree_oid(candidate), 'ADR-0035 preserving integration receipt mismatch')
            attestations(pr, grant, SOLO_BOOTSTRAP_PUBLICATION, candidate)
            return True
        return False
    except Denied:
        return False


def parents(commit: str) -> list[str]:
    return [oid(p) for p in git_required(['show', '-s', '--format=%P', commit]).split()]


def tree_oid(commit: str) -> str:
    return oid(git_required(['rev-parse', f'{commit}^{{tree}}']).strip())


def branch_name() -> str:
    return git_output(['symbolic-ref', '--quiet', '--short', 'HEAD']) or ''


def hosted_workspace() -> bool:
    workspace = os.environ.get('GITHUB_WORKSPACE')
    # The pre-existing regression suite creates isolated fixture repositories.
    # They must not be mistaken for the real GitHub checkout being validated.
    return os.environ.get('GITHUB_ACTIONS') == 'true' and bool(workspace) and Path(workspace).resolve() == ROOT.resolve()


def canonical_range_cli(args: list[str]) -> bool:
    # The unchanged argparse dispatcher accepts abbreviations and last-value
    # wins for repeated options. Accept only its unambiguous canonical subset.
    base, json_seen = None, False
    i = 0
    while i < len(args):
        arg = args[i]
        if arg == '--json' and not json_seen:
            json_seen = True
        elif base is None and (arg == '--base-ref' or arg.startswith('--base-ref=')):
            if arg == '--base-ref':
                i += 1
                if i == len(args):
                    return False
                base = args[i]
            else:
                base = arg.partition('=')[2]
            if not SHA.fullmatch(base) or base == '0'*40:
                return False
        else:
            return False
        i += 1
    return base is not None


def validate_hosted_range_cli(errors):
    # Keep the same fail-closed command guard for every CLI snapshot mode.
    if (Path(sys.argv[0]).name == 'validate_project.py' and
            os.environ.get('GITHUB_ACTIONS') == 'true' and
            (hosted_workspace() or not os.environ.get('GITHUB_WORKSPACE')) and
            os.environ.get('GITHUB_EVENT_NAME') != 'workflow_dispatch'):
        if not canonical_range_cli(sys.argv[1:]):
            errors.append('authorization: hosted PR/push is missing a usable range base')


def validate_status(status, errors, warnings, reader=fs_reader):
    if reader is fs_reader:
        validate_hosted_range_cli(errors)
    return _validate_status(status, errors, warnings, reader)


def event_context() -> tuple[str, dict]:
    require(hosted_workspace(), 'trusted GitHub event context unavailable')
    try:
        event = json.loads(Path(os.environ['GITHUB_EVENT_PATH']).read_text(encoding='utf-8'))
        repo = event['repository']
        require(os.environ.get('GITHUB_REPOSITORY') == REPOSITORY and
                os.environ.get('GITHUB_REPOSITORY_ID') == str(REPOSITORY_ID) and
                repo['id'] == REPOSITORY_ID and repo['full_name'] == REPOSITORY and
                repo['owner']['id'] == OWNER_ID, 'repository or owner identity mismatch')
        return os.environ['GITHUB_EVENT_NAME'], event
    except (KeyError, OSError, TypeError, json.JSONDecodeError) as exc:
        raise Denied('missing or malformed GitHub event') from exc


def api(path: str, query: dict | None = None) -> Any:
    # Public repository; no token or workflow permission escalation. Do not
    # follow an arbitrary URL from a PR, event, comment or candidate file.
    require(path.startswith('/') and not path.startswith('//'), 'invalid API path')
    url = 'https://api.github.com/repos/' + REPOSITORY + path
    if query:
        url += '?' + urlencode(query)
    try:
        from urllib.request import Request
        with urlopen(Request(url, headers={'Accept': 'application/vnd.github+json',
                                           'User-Agent': 'ash-requiem-governance'}), timeout=10) as response:
            require(response.geturl().startswith('https://api.github.com/repos/' + REPOSITORY + '/'), 'unexpected API redirect')
            return json.load(response)
    except (OSError, ValueError) as exc:
        raise Denied('GitHub read-only evidence unavailable: ' + path) from exc


def api_list(path: str, query: dict | None = None) -> list:
    result = []
    for page in range(1, 21):
        batch = api(path, {**(query or {}), 'per_page': 100, 'page': page})
        require(isinstance(batch, list) and all(isinstance(x, dict) for x in batch), 'invalid API list: ' + path)
        result.extend(batch)
        if len(batch) < 100:
            return result
    raise Denied('incomplete paginated GitHub evidence: ' + path)


def remote_ref(source: str) -> str:
    data = api('/git/ref/heads/' + source)
    require(data['ref'] == 'refs/heads/' + source and data['object']['type'] == 'commit', 'wrong remote ref')
    return oid(data['object']['sha'])


def pr_identity(pr: dict, grant: Grant, base: str, candidate: str) -> int:
    require(type(pr['number']) is int and pr['number'] > 0, 'invalid PR identity')
    for side, ref, sha in (('head', grant.source, candidate), ('base', 'main', base)):
        obj = pr[side]
        require(obj['ref'] == ref and obj['sha'] == sha and obj['repo']['id'] == REPOSITORY_ID and
                obj['repo']['full_name'] == REPOSITORY, 'PR repository/ref/base/head mismatch')
    return pr['number']


# Owner-approved clarification for this one PR, not a reusable grant.
SINGLE_OWNER_PR = 19
SINGLE_OWNER_DECISION = 7374257365
SINGLE_OWNER_DECISION_HASH = '9a62bb562d8cf95c2d10c5d156ca1b4aaa0fcbb5690c320863737d582b731c06'
ADVISOR_SESSION = re.compile(r'(?:https://chatgpt\.com/(?:c|share)/|codex://threads/)[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}')
ADVISOR_ARTIFACT_BEGIN = 'AR_ADVISOR_ARTIFACT_BEGIN'
ADVISOR_ARTIFACT_END = 'AR_ADVISOR_ARTIFACT_END'


def body_hash(body: str) -> str:
    return hashlib.sha256(body.encode('utf-8')).hexdigest()


def timestamp(value: Any) -> str:
    # GitHub REST timestamps use whole-second UTC. Reject missing, malformed,
    # impossible or ambiguous values, including equal-second merge ordering.
    require(isinstance(value, str) and re.fullmatch(r'[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z', value),
            'missing or ambiguous attestation/merge timestamp')
    try:
        datetime.strptime(value, '%Y-%m-%dT%H:%M:%SZ')
    except ValueError as exc:
        raise Denied('invalid attestation/merge timestamp') from exc
    return value


def owner_record(record: dict) -> bool:
    return (type(record.get('id')) is int and record['id'] > 0 and
            record.get('user', {}).get('id') == OWNER_ID and
            record['user'].get('type') == 'User' and record.get('author_association') == 'OWNER' and
            isinstance(record.get('body'), str) and bool(record.get('created_at')) and
            record.get('created_at') == record.get('updated_at'))


def single_owner_attestations(comments: list, binding: dict, merged_at: str | None = None) -> tuple[int, int]:
    decisions = [c for c in comments if c.get('id') == SINGLE_OWNER_DECISION]
    require(len(decisions) == 1 and owner_record(decisions[0]) and
            body_hash(decisions[0]['body']) == SINGLE_OWNER_DECISION_HASH,
            'missing or altered single-owner decision record')
    decision = decisions[0]
    decision_time = timestamp(decision['created_at'])
    reports, approvals = [], []
    for comment in comments:
        # Other users cannot mint a report in the owner's trust boundary.
        if comment.get('user', {}).get('id') != OWNER_ID:
            continue
        body = comment.get('body')
        if not isinstance(body, str):
            continue
        markers = [(name, line) for name in ('AR_ADVISOR_REVIEW', 'AR_OWNER_APPROVAL')
                   for line in body.splitlines() if line.startswith(name + ' ')]
        if not markers:
            continue
        require(len(markers) == 1, 'combined or ambiguous advisor/owner record')
        name, line = markers[0]
        try:
            data = json.loads(line[len(name)+1:])
        except ValueError as exc:
            raise Denied('malformed attestation marker') from exc
        require(isinstance(data, dict) and marker(body, name, data), 'malformed attestation marker')
        # Old exact-head evidence is never promoted to the replacement head.
        if data.get('head') != binding['head']:
            oid(data.get('head'))
            continue
        require(owner_record(comment) and comment['id'] > decision['id'] and
                timestamp(comment['created_at']) > decision_time, 'untrusted or edited attestation record')
        if name == 'AR_ADVISOR_REVIEW':
            session = data.get('advisor_session')
            require(isinstance(session, str) and ADVISOR_SESSION.fullmatch(session), 'unidentifiable advisor session')
            expected = {**binding, 'advisor_session': session, 'verdict': 'PASS',
                        'scope_audit': 'PASS', 'open_blocker': 0, 'open_major': 0}
            require(marker(body, name, expected) and len(body.replace(line, '').strip()) >= 100,
                    'advisor report is incomplete, not PASS, or bound to another delivery')
            reports.append((comment, session))
        else:
            approvals.append(comment)
    require(len(reports) == 1 and len(approvals) == 1,
            'missing or ambiguous separate exact-head advisor report and owner attestation')
    report, session = reports[0]
    approval = approvals[0]
    expected = {**binding, 'decision_id': SINGLE_OWNER_DECISION, 'advisor_comment_id': report['id'],
                'advisor_session': session, 'advisor_report_sha256': body_hash(report['body']),
                'independent': True, 'full_diff_reviewed': True}
    require(approval['id'] > report['id'] and approval['created_at'] > report['created_at'] and
            marker(approval['body'], 'AR_OWNER_APPROVAL', expected),
            'owner did not separately attest to the exact independent report and full diff')
    if merged_at is not None:
        require(timestamp(report['created_at']) < timestamp(approval['created_at']) < timestamp(merged_at),
                'advisor and owner attestations must predate the integration')
    # CI authenticates the owner and binding, not the AI session's independence.
    # Independence and review quality are externally verified by that owner.
    return report['id'], approval['id']

def solo_advisor_attestations(comments: list, binding: dict, merged_at: str | None = None) -> tuple[int, int]:
    """Owner-relayed independent review for an explicitly opted-in grant."""
    reports, approvals = [], []
    for comment in comments:
        if comment.get('user', {}).get('id') != OWNER_ID:
            continue
        body = comment.get('body')
        if not isinstance(body, str):
            continue
        markers = [(name, line) for name in ('AR_ADVISOR_REVIEW', 'AR_OWNER_APPROVAL')
                   for line in body.splitlines() if line.startswith(name + ' ')]
        if not markers:
            continue
        require(len(markers) == 1, 'combined or ambiguous advisor/owner record')
        name, line = markers[0]
        try: data = json.loads(line[len(name)+1:])
        except ValueError as exc: raise Denied('malformed attestation marker') from exc
        require(isinstance(data, dict) and marker(body, name, data), 'malformed attestation marker')
        if data.get('head') != binding['head']:
            oid(data.get('head')); continue
        require(owner_record(comment), 'edited or untrusted owner attestation record')
        if name == 'AR_ADVISOR_REVIEW':
            session = data.get('advisor_session')
            artifact = data.get('advisor_artifact_sha256')
            reviewer, model = data.get('reviewer'), data.get('model')
            require(isinstance(reviewer, str) and reviewer.strip() and model == 'gpt-6.2-sol',
                    'advisor reviewer identity/model is missing or invalid')
            started, finished = data.get('review_started_at'), data.get('review_finished_at')
            started, finished = timestamp(started), timestamp(finished)
            require(started <= finished < timestamp(comment['created_at']),
                    'advisor review timestamps are missing or out of order')
            begin_token=ADVISOR_ARTIFACT_BEGIN+'\n'; end_token='\n'+ADVISOR_ARTIFACT_END
            require(body.count(begin_token)==1 and body.count(end_token)==1,
                    'missing or duplicate advisor artifact delimiters')
            begin=body.index(begin_token)+len(begin_token); end=body.index(end_token,begin)
            require(end > begin and end+len(end_token)==len(body), 'empty or malformed advisor artifact')
            artifact_bytes=body[begin:end].encode('utf-8')
            require(isinstance(artifact, str) and re.fullmatch(r'[0-9a-f]{64}', artifact) and
                    hashlib.sha256(artifact_bytes).hexdigest() == artifact,
                    'missing or mismatched advisor review artifact')
            artifact_text=artifact_bytes.decode('utf-8')
            sections=list(re.finditer(r'(?im)^\s*#+\s*(Scope|Checks|Findings)\s*$', artifact_text))
            require(len(sections)==3 and [m.group(1).casefold() for m in sections]==['scope','checks','findings'],
                    'advisor review artifact lacks required structure')
            for index,section in enumerate(sections):
                stop=sections[index+1].start() if index+1 < len(sections) else len(artifact_text)
                require(artifact_text[section.end():stop].strip(),
                        'advisor review artifact contains an empty required section')
            if session is not None:
                require(isinstance(session, str) and ADVISOR_SESSION.fullmatch(session),
                        'unidentifiable advisor session')
            identity = {'advisor_artifact_sha256': artifact, 'reviewer': reviewer, 'model': model,
                        'review_started_at': started, 'review_finished_at': finished}
            if session is not None: identity['advisor_session'] = session
            expected = {**binding, **identity, 'verdict': 'PASS',
                        'scope_audit': 'PASS', 'open_blocker': 0, 'open_major': 0}
            require(marker(body, name, expected) and len(body.replace(line, '').strip()) >= 100,
                    'advisor report is incomplete, not PASS, or bound to another delivery')
            reports.append((comment, identity))
        else:
            approvals.append(comment)
    require(len(reports) == 1 and len(approvals) == 1,
            'missing or ambiguous separate exact-head advisor report and owner attestation')
    report, identity = reports[0]; approval = approvals[0]
    expected = {**binding, 'advisor_comment_id': report['id'],
                **identity, 'advisor_report_sha256': body_hash(report['body']),
                'independent': True, 'full_diff_reviewed': True}
    require(approval['id'] > report['id'] and timestamp(report['created_at']) < timestamp(approval['created_at']) and
            marker(approval['body'], 'AR_OWNER_APPROVAL', expected),
            'owner did not separately attest to the exact independent report and full diff')
    if merged_at is not None:
        require(timestamp(approval['created_at']) < timestamp(merged_at),
                'advisor and owner attestations must predate the integration')
    return report['id'], approval['id']


def attestations(pr: dict, grant: Grant, base: str, candidate: str) -> tuple[int, int]:
    number = pr_identity(pr, grant, base, candidate)
    binding = {'grant': grant.identity, 'repo': REPOSITORY_ID, 'pr': number, 'base': base, 'head': candidate}
    merged_at = timestamp(pr.get('merged_at')) if pr.get('merged') is True else None
    if grant.review_mode == 'solo-advisor':
        return solo_advisor_attestations(api_list(f'/issues/{number}/comments'),
                                         {**binding, 'tree': tree_oid(candidate)}, merged_at)
    if grant.identity == BOOTSTRAP_ID:
        require(number == SINGLE_OWNER_PR, 'bootstrap is bound to PR #19')
        return single_owner_attestations(api_list(f'/issues/{number}/comments'), binding, merged_at)
    reviews = api_list(f'/pulls/{number}/reviews')
    # Only the latest submitted review per distinct account can authorize.
    latest = {}
    submitted = [r for r in reviews if r.get('state') != 'PENDING']
    require(all(timestamp(r.get('submitted_at')) and type(r.get('id')) is int for r in submitted) and
            len({r['id'] for r in submitted}) == len(submitted), 'unverifiable review chronology')
    for review in sorted(submitted, key=lambda r: (r['submitted_at'], r['id'])):
        user = review['user']
        require(type(user['id']) is int and type(review['id']) is int, 'invalid review identity')
        if review.get('state') != 'PENDING':
            latest[user['id']] = review
    eligible = {}
    for reviewer, review in latest.items():
        if (reviewer not in {OWNER_ID, pr['user']['id']} and review['user'].get('type') == 'User' and
                review.get('state') == 'APPROVED' and review.get('commit_id') == candidate and
                marker(review.get('body'), 'AR_INDEPENDENT_REVIEW', binding)):
            eligible[review['id']] = reviewer
    comments = api_list(f'/issues/{number}/comments')
    accepted = []
    for comment in comments:
        user = comment['user']
        if user.get('id') != OWNER_ID or user.get('type') != 'User' or comment.get('author_association') != 'OWNER':
            continue
        if not comment.get('created_at') or comment.get('updated_at') != comment.get('created_at'):
            continue
        for review_id, reviewer in eligible.items():
            if marker(comment.get('body'), 'AR_OWNER_APPROVAL', {**binding, 'review_id': review_id, 'reviewer_id': reviewer}):
                require(type(comment['id']) is int, 'invalid owner attestation identity')
                reviewed, approved = timestamp(latest[reviewer]['submitted_at']), timestamp(comment['created_at'])
                require(reviewed < approved and (merged_at is None or approved < merged_at),
                        'independent review and owner attestation must be ordered before integration')
                accepted.append((review_id, comment['id']))
    require(len(accepted) == 1, 'missing or ambiguous distinct-account exact-head owner/reviewer attestations')
    return accepted[0]


def marker(body: Any, name: str, expected: dict) -> bool:
    if not isinstance(body, str):
        return False
    lines = [line[len(name)+1:] for line in body.splitlines() if line.startswith(name + ' ')]
    if len(lines) != 1:
        return False
    try:
        def unique(pairs):
            result = {}
            for key, value in pairs:
                require(key not in result, 'duplicate attestation field')
                result[key] = value
            return result
        parsed = json.loads(lines[0], object_pairs_hook=unique)
        return isinstance(parsed, dict) and parsed == expected and all(type(parsed[k]) is type(v) for k, v in expected.items())
    except (TypeError, ValueError):
        return False


def maintenance_delivery(grant: Grant, base: str, head: str) -> None:
    require(base == grant.base, 'maintenance grant requires its exact unconsumed authorization base')
    event_name, event = event_context()
    # Check the entire lifetime of the source ref (not just open PRs).
    history = api_list('/pulls', {'state': 'all', 'head': 'rua-den:' + grant.source})
    require(len(history) == 1, 'missing or ambiguous single-use PR; source must never be reused')
    number = history[0]['number']
    require(type(number) is int and number > 0, 'invalid historical PR number')
    pr = api(f'/pulls/{number}')
    require(pr['number'] == number, 'PR identity mismatch')
    candidate = oid(pr['head']['sha'])
    pr_identity(pr, grant, base, candidate)
    require(parents(candidate) == [base], 'maintenance requires one atomic commit on the exact base')
    if event_name == 'pull_request':
        require(event['number'] == number and pr_identity(event['pull_request'], grant, base, candidate) == number and
                pr['state'] == 'open' and not pr['merged'] and not pr['draft'], 'wrong, draft, or already integrated PR')
        require(remote_ref('main') == base and remote_ref(grant.source) == candidate, 'moved source or destination; re-review required')
        synthetic = oid(os.environ.get('GITHUB_SHA'))
        require(os.environ.get('GITHUB_REF') == f'refs/pull/{number}/merge',
                'unverified synthetic governance merge')
        # GitHub can regenerate the live PR test merge after a reopen while
        # the trusted event still carries the earlier merge in GITHUB_SHA.
        # Only the explicitly authorized solo-advisor route may reconcile the
        # two identities; ordinary human deliveries retain the historical
        # single-object binding.
        live_synthetic = oid(pr.get('merge_commit_sha'))
        synthetic_objects = [(synthetic, api('/git/commits/' + synthetic))]
        if grant.review_mode == 'solo-advisor':
            synthetic_objects.append((live_synthetic, api('/git/commits/' + live_synthetic)))
        else:
            require(live_synthetic == synthetic, 'unverified synthetic governance merge')
        for merge_sha, merge in synthetic_objects:
            require(merge.get('sha') == merge_sha and
                    [p.get('sha') for p in merge.get('parents', [])] == [base, candidate] and
                    merge.get('tree', {}).get('sha') == tree_oid(candidate),
                    'unverified synthetic governance merge')
        require(head in (candidate, synthetic), 'checkout differs from exact product head and verified test merge')
        if head == synthetic:
            require(parents(head) == [base, candidate] and tree_oid(head) == tree_oid(candidate), 'local synthetic merge mismatch')
    elif event_name == 'push':
        require(event['ref'] == 'refs/heads/main' and os.environ.get('GITHUB_REF') == event['ref'] and
                event['before'] == base and event['after'] == head and os.environ.get('GITHUB_SHA') == head and
                not event.get('forced') and pr['merged'] is True and pr['state'] == 'closed' and
                pr['merge_commit_sha'] == head, 'not the first authorized main integration')
        require(parents(head) == [base, candidate] and tree_oid(head) == tree_oid(candidate), 'integration did not preserve reviewed candidate')
        mapping = api_list(f'/commits/{head}/pulls')
        require(len(mapping) == 1 and mapping[0]['number'] == number, 'ambiguous or absent merged PR mapping')
        require(remote_ref('main') == head, 'main moved; integration must be verified against its exact push')
    else:
        raise Denied('maintenance requires trusted PR or main push context')
    review_id, comment_id = attestations(pr, grant, base, candidate)
    print(f'AR_AUTH_RECEIPT grant={grant.identity} repo={REPOSITORY_ID} pr={number} base={base} head={candidate} checkout={head} review={review_id} owner_comment={comment_id}', file=sys.stderr)


def local_qa_preflight(grant: Grant, base: str, head: str, reader: TextReader, staged: bool) -> None:
    require(branch_name().strip() == grant.source, 'wrong QA branch')
    tip = remote_ref(grant.source)
    path = next(iter(grant.paths))
    text = reader(path)
    require(text is not None, 'QA workflow missing or unreadable')
    pins = set(re.findall(r'^[ \t]*PRODUCT_SHA:[ \t]*([0-9a-f]{40})[ \t]*$', text, re.M))
    require(len(pins) == 1, 'ambiguous QA product candidate')
    pin = next(iter(pins))
    if staged:
        # These are completed historical feature grants. No new publication is
        # authorized by the replay table. Only an active prior feature with its
        # actual remote QA base may provisionally author the recorded pin.
        current = load_status_from_ref(remote_ref('main'))
        require(current and grant.feature in active_features_of(current) and tip == base and
                pin == grant.candidate, 'historical QA grant no longer active or wrong pin/base')
    else:
        require(QA_HISTORY.get(grant.identity, {}).get(head) == pin and parents(head) == [base],
                'unknown or unauthorized historical QA delivery')
        if tip != head:
            comparison = api('/compare/' + head + '...' + tip)
            require(comparison['merge_base_commit']['sha'] == head and comparison['status'] in ('ahead', 'identical'),
                    'historical QA revision not on its authorized remote branch')
    product = api('/git/commits/' + pin)
    require(product['sha'] == pin, 'QA product candidate missing')


def scoped_patterns(grants: tuple[Grant, ...], features: str | Iterable[str], changed: set[str], base: str,
                    head: str, reader: TextReader, staged: bool = False,
                    qa_delivery: tuple[str, str] | None = None,
                    qualified_grants: set[str] | None = None) -> set[str]:
    # ADR-0032: grants resolve against every active lane. Lane ownership then
    # binds the change to exactly one lane, so no lane can use another's grant.
    features = {features} if isinstance(features, str) or features is None else set(features)
    protected = {p for p in changed if path_is_protected(p)}
    source = branch_name().strip() if not hosted_workspace() else ''
    if hosted_workspace() and os.environ.get('GITHUB_EVENT_NAME') == 'pull_request':
        _, event = event_context()
        source = event['pull_request']['head']['ref']
    named = [g for g in grants if g.kind == 'maintenance' and g.source == source]
    if named:
        require(len(named) == 1 and named[0].base == base and changed <= named[0].paths,
                'maintenance source may not reuse grant or carry other paths')
    ordinary = [g for g in grants if g.kind == 'feature' and g.feature in features]
    restricted = [g for g in grants if g.kind != 'feature' and changed & g.paths]
    # Maintenance paths can overlap historical ordinary product grants. Only a
    # grant on its authorized base/source can override the active-feature rule;
    # do not let the P1-F03 legacy lookup key leak to any gameplay PR.
    maintenance = [g for g in restricted if g.kind == 'maintenance' and g.base == base]
    if maintenance:
        require(len(maintenance) == 1, 'ambiguous maintenance grants')
        grant = maintenance[0]
        require(changed <= grant.paths if staged else changed == grant.paths, 'maintenance scope is not the exact grant')
        if staged:
            require(not hosted_workspace() and branch_name().strip() == grant.source, 'local authoring requires the named branch')
        else:
            maintenance_delivery(grant, base, head)
        if qualified_grants is not None: qualified_grants.add(grant.identity)
        return set(grant.paths)
    qa = [g for g in restricted if g.kind == 'qa' and g.feature in features and g.source == branch_name().strip()]
    if qa:
        require(len(qa) == 1 and changed == qa[0].paths, 'ambiguous or mixed QA scope')
        require(not hosted_workspace(), 'QA preflight must verify actual remote tip locally before publishing')
        qa_base, qa_head = qa_delivery if qa_delivery is not None else (base, head)
        local_qa_preflight(qa[0], qa_base, qa_head, reader, staged)
        if qualified_grants is not None: qualified_grants.add(qa[0].identity)
        return set(qa[0].paths)
    # Ordinary grants retain only their own eligible path permissions. A
    # restricted QA/maintenance grant is never added to this list.
    return {p for p in protected if not skill_protected(p) and any(fnmatch.fnmatchcase(p, pattern)
                                      for g in ordinary for pattern in g.paths)}

def validate_transitions(old:dict[str,Any],new:dict[str,Any],errors:list[str],reader:TextReader=fs_reader)->None:
    of=old.get('features',{}); nf=new.get('features',{})
    if isinstance(of,dict) and isinstance(nf,dict):
        for fid in set(of).intersection(nf):
            oe,ne=of.get(fid),nf.get(fid)
            if not isinstance(oe,dict) or not isinstance(ne,dict): continue
            before,after=oe.get('status'),ne.get('status')
            if before in FEATURE_TRANSITIONS and after not in FEATURE_TRANSITIONS[before]:
                if after=='PASS' and before in BATCHABLE_PASS_SOURCES:
                    gate_errors=[]; validate_feature_gate(fid,ne,gate_errors,reader,True)
                    if gate_errors: errors.append(f"invalid batched feature transition {fid}: {before} -> PASS"); errors.extend(gate_errors)
                else: errors.append(f"illegal feature transition {fid}: {before} -> {after}")
    op=old.get('phases',{}); np=new.get('phases',{})
    if isinstance(op,dict) and isinstance(np,dict):
        for pid in set(op).intersection(np):
            oe,ne=op.get(pid),np.get(pid)
            if not isinstance(oe,dict) or not isinstance(ne,dict): continue
            before,after=oe.get('status'),ne.get('status')
            if before in PHASE_TRANSITIONS and after not in PHASE_TRANSITIONS[before]:
                if after=='PASS' and before in {'READY','IN_PROGRESS','REVIEW'}: continue
                errors.append(f"illegal phase transition {pid}: {before} -> {after}")
def validate_accepted_adr_immutability(changed: Iterable[str], previous_reader: TextReader,
                                       current_reader: TextReader, errors: list[str], label: str) -> None:
    for path in changed:
        if ADR_PATH_RE.fullmatch(path):
            previous = previous_reader(path)
            if accepted_for_history(path, previous) and current_reader(path) != previous:
                errors.append(f'{label}: accepted ADR is immutable; supersede it with a new ADR: {path}')


def lane_grant_patterns(grants: Iterable[Grant] | None, status: dict[str, Any] | None,
                        eligible: set[str] | None = None) -> dict[str, set[str]]:
    lanes = set(active_features_of(status))
    result: dict[str, set[str]] = {}
    for grant in grants or ():
        if grant.feature in lanes:
            # A restricted grant contributes lane ownership only after the
            # actual source/base/scope decision has qualified it.
            if grant.kind != 'feature' and eligible is not None and grant.identity not in eligible:
                continue
            result.setdefault(grant.feature, set()).update(grant.paths)
    return result


def validate_change_policy(previous_status, current_status, changed, errors, previous_reader,
                           current_reader, authorization_patterns, label, grants=None,
                           eligible_grants: set[str] | None = None):
    if previous_status is None:
        errors.append(f'{label}: previous status unavailable')
        return
    validate_transitions(previous_status, current_status, errors, current_reader)
    if not bootstrap_is_locked(previous_status):
        return
    validate_accepted_adr_immutability(changed, previous_reader, current_reader, errors, label)
    protected = sorted(p for p in changed if path_is_protected(p))
    unauthorized = [p for p in protected if p not in authorization_patterns]
    if unauthorized:
        errors.append(f"{label}: protected files changed without a pre-existing owner-accepted ADR authorized for {active_features_of(current_status)}: " + ', '.join(unauthorized))
    # ADR-0032: lane ownership is judged against the lanes of the prior status,
    # so a change cannot widen its own lane or add a lane to escape the check.
    validate_lane_ownership(previous_status, changed, previous_reader, lane_grant_patterns(grants, previous_status,
                                eligible_grants), errors, label,
                            current_status, current_reader)


def validate_staged_policy(status: dict[str, Any], errors: list[str]) -> None:
    try:
        changed = staged_files()
        if not changed:
            return
        base = commit_oid('HEAD')
        previous = load_status_from_ref(base)
        current = load_status_from_ref('')
        require(previous is not None and current is not None, 'staged or prior status unavailable')
        reader = reader_for_ref('', base)
        prior_reader = reader_for_ref(base)
        validate_status(current, errors, [], reader)
        validate_skill_snapshot(reader, errors, installed_required(reader, prior_reader))
        if any(ADR_PATH_RE.fullmatch(p) for p in changed):
            grants_at_ref('')  # Reject invalid prospective grants before acceptance.
        base_grants = grants_at_ref(base)
        qualified=set()
        patterns = scoped_patterns(base_grants, active_features_of(current), set(changed), base, base, reader, True,
                                   qualified_grants=qualified)
        validate_change_policy(previous, current, changed, errors, reader_for_ref(base), reader, patterns, 'staged change', base_grants, qualified)
    except (Denied, SnapshotError, KeyError, TypeError, AttributeError, OSError, UnicodeError) as exc:
        errors.append('staged authorization denied: ' + str(exc))


def validate_remote_commit_message(commit_ref:str,previous_status:dict[str,Any],errors:list[str])->None:
    subject=(git_output(['show','-s','--format=%s',commit_ref]) or '').strip()
    features=set(FEATURE_DEPENDENCIES); pf=previous_status.get('features',{}); p0=pf.get('P0-F01') if isinstance(pf,dict) else None
    allowed=isinstance(p0,dict) and p0.get('status')!='PASS'
    if not commit_policy.is_valid_message(subject,features,allowed): errors.append(f"commit {commit_ref[:12]} has invalid commit message: {subject!r}")

def validate_ref_range(base_ref: str, head_ref: str, errors: list[str]) -> None:
    try:
        base, head = commit_oid(base_ref), commit_oid(head_ref)
        ancestor = subprocess.run(['git', 'merge-base', '--is-ancestor', base, head], cwd=ROOT, check=False)
        require(ancestor.returncode == 0, 'base is not an ancestor; refusing unsafe range check')
        commits = [oid(c) for c in git_required(['rev-list', '--reverse', '--topo-order', f'{base}..{head}']).splitlines()]
        base_status = load_status_from_ref(base)
        require(base_status is not None, 'cannot load status from range base')
        if hosted_workspace():
            name, event = event_context()
            if name == 'pull_request':
                require(event['pull_request']['base']['sha'] == base and head in
                        (event['pull_request']['head']['sha'], os.environ.get('GITHUB_SHA')), 'range does not match hosted PR event')
            elif name == 'push':
                require(event['before'] == base and event['after'] == head and not event.get('forced'), 'range does not match hosted push event')
            elif name != 'workflow_dispatch':
                raise Denied('unsupported hosted event')
        grants = grants_at_ref(base)
        # Check every commit against its own parent, including merge parents;
        # no union of unrelated sequential snapshots or hidden revert paths.
        deltas = []
        for commit in commits:
            ps = parents(commit)
            require(ps, 'range contains a root commit')
            parent = ps[0]
            # A GitHub integration/test merge of a descendant candidate with
            # the same tree contains no NEW edits beyond its validated side
            # history. Comparing to the first parent again would attribute
            # already authorized product edits to a later active feature (and
            # invent state transitions across the completed candidate).
            if len(ps) == 2 and ps[1] in commits and tree_oid(commit) == tree_oid(ps[1]):
                relation = subprocess.run(['git', 'merge-base', '--is-ancestor', ps[0], ps[1]],
                                          cwd=ROOT, check=False)
                if relation.returncode == 0:
                    parent = ps[1]
            changed = set(changed_files_for_commit(parent, commit))
            deltas.append((commit, parent, changed, len(ps) > 1))
        all_changed = set().union(*(d[2] for d in deltas)) if deltas else set()
        if all_changed and all_changed <= LANE_SHARED_LEDGERS:
            moved=changed_entries_across_range(deltas)
            if len(moved)>1:
                errors.append(f'range: shared-ledger bookkeeping may change only one feature entry, found: {sorted(moved)}')
        active = active_features_of(base_status)
        global_patterns = None
        source = branch_name().strip() if not hosted_workspace() else ''
        if hosted_workspace() and os.environ.get('GITHUB_EVENT_NAME') == 'pull_request':
            _, context = event_context()
            source = context['pull_request']['head']['ref']
        named = [g for g in grants if g.kind == 'maintenance' and g.source == source]
        if named:
            require(len(named) == 1 and all_changed == named[0].paths and base == named[0].base,
                    'named maintenance range does not match its unspent grant')
        qualified_global=set()
        if named or any(g.kind == 'maintenance' and g.base == base and all_changed & g.paths for g in grants):
            global_patterns = scoped_patterns(grants, active, all_changed, base, head, reader_for_ref(head),
                                              qualified_grants=qualified_global)
        activated = ref_has_provenance_scanner(base)
        for commit, parent, changed, is_merge in deltas:
            previous, current = load_status_from_ref(parent), load_status_from_ref(commit)
            require(previous is not None and current is not None, 'commit status unavailable')
            reader = reader_for_ref(commit, parent)
            prior_reader = reader_for_ref(parent)
            validate_status(current, errors, [], reader)
            validate_skill_snapshot(reader, errors, installed_required(reader, prior_reader))
            # The effective delta may be empty for an identical-tree merge.
            # Its actual first-parent publication history must still be valid.
            if is_merge or any(ADR_PATH_RE.fullmatch(p) for p in changed):
                grants_at_ref(commit)  # Validate publication; authority remains grants_at_ref(base).
            if global_patterns is not None:
                patterns=global_patterns; eligible=qualified_global
            else:
                qualified=set()
                patterns = scoped_patterns(grants, active_features_of(current), changed, base, head, reader,
                                           qa_delivery=(parent, commit), qualified_grants=qualified)
                eligible=qualified
            validate_change_policy(previous, current, sorted(changed), errors, reader_for_ref(parent), reader, patterns, f'commit {commit[:12]}', grants, eligible)
            validate_remote_commit_message(commit, previous, errors)
            if activated or ref_has_provenance_scanner(commit):
                validate_provenance_ref(commit, errors)
                activated = True
        if not commits:
            reader = reader_for_ref(head)
            validate_skill_snapshot(reader, errors, installed_required(reader))
        if activated and not commits:
            validate_provenance_ref(head, errors)
    except (Denied, SnapshotError, KeyError, TypeError, AttributeError, OSError, UnicodeError) as exc:
        errors.append('range authorization denied: ' + str(exc))
