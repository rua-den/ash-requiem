from __future__ import annotations
import json
from pathlib import Path
from typing import Any, Callable, Iterable
from governance_config import ROOT
TextReader = Callable[[str], str | None]
def fs_reader(path: str) -> str | None:
    p=ROOT/path
    if not p.is_file(): return None
    try: return p.read_text(encoding='utf-8')
    except (OSError,UnicodeDecodeError): return None
def path_label(path: Path)->str:
    try: return path.relative_to(ROOT).as_posix()
    except ValueError: return str(path)
def parse_json_text(text: str|None,label:str,errors:list[str])->dict[str,Any]|None:
    if text is None: errors.append(f"missing JSON file: {label}"); return None
    try: value=json.loads(text)
    except json.JSONDecodeError as exc: errors.append(f"invalid JSON in {label}: {exc}"); return None
    if not isinstance(value,dict): errors.append(f"JSON root must be an object: {label}"); return None
    return value
def read_json(path:Path,errors:list[str])->dict[str,Any]|None:
    try: return parse_json_text(path.read_text(encoding='utf-8'),path_label(path),errors)
    except FileNotFoundError: errors.append(f"missing JSON file: {path_label(path)}"); return None
def reader_path_exists(reader:TextReader,value:Any)->bool:
    return isinstance(value,str) and bool(value.strip()) and reader(value) is not None
def report_contains(reader:TextReader,path:str,required:Iterable[str],errors:list[str],label:str)->None:
    text=reader(path)
    if text is None: errors.append(f"{label} references missing report: {path}"); return
    for marker in required:
        if marker not in text: errors.append(f"{label} report {path} does not contain required marker {marker!r}")
