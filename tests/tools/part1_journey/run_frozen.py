#!/usr/bin/env python3
"""Run independent first-clear drivers serially on one named local Git commit. Linux, Python 3.12+."""
import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess as sp
import sys
import tarfile
import tempfile
import time
import zipfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
REL = "tests/tools/part1_journey"
REGIONS = ("I", "II", "III", "IV", "V", "VI", "VII", "VIII", "Throne")
NAMES = tuple(s+"_r01.cfg" for s in ("veyr", "garden", "morthis", "bragor", "nerissa", "gharoth", "nocthar", "azrakar", "throne"))
NAMES = ("veyr_r03.cfg", *NAMES[1:])
ENGINE = "4.8.stable.official.6b1d9928d"
KNOWN_IMPORT = {
    "quaternius_superhero_female/T_Hair_2_Normal.png",
    "quaternius_superhero_female/T_Eye_Normal_png.png",
    "quaternius_superhero_female/T_Superhero_Female_Roughness.png",
    "quaternius_superhero/T_Hair_1_Normal_png.png",
    "quaternius_superhero/T_Eye_Normal_png.png",
    "quaternius_superhero/T_Superhero_Male_Roughness.png",
}
KNOWN_IMPORT = {f"ERROR: Can't open file from path 'res://game/characters/models/third_party/{name}'." for name in KNOWN_IMPORT}


def need(ok, why):
    if not ok:
        raise ValueError(why)


def git(*args):
    return sp.check_output(["git", "-C", str(ROOT), *args])


def sha(data):
    return hashlib.sha256(data).hexdigest()


def digest(path):
    return sha(path.read_bytes())


def inventory(data):
    return {name: digest(data/name) for name in NAMES if (data/name).is_file()}


def manifest(rev, through):
    need(re.fullmatch("[0-9a-f]{40}", rev), "name the full local 40-character commit, not a moving branch/ref")
    need(git("rev-parse", rev+"^{commit}").decode().strip() == rev, "not the requested commit")
    raw = git("show", f"{rev}:{REL}/frozen_chain.json")
    need(git("show", f"{rev}:{REL}/run_frozen.py") == Path(__file__).read_bytes(), "run the runner revision stored in the frozen product")
    spec = json.loads(raw)
    regions = REGIONS[:REGIONS.index(through)+1]
    missing = [r for r in regions if not spec["steps"].get(r)]
    need(not missing, "not authorized/packaged for this recipe: "+", ".join(missing)+"; no run/profile created")
    files, capsules = {}, {}
    for r in regions:
        for step in spec["steps"][r]:
            script = step["script"]
            if script.startswith("qa/"):
                for name in step.get("harness", []):
                    if name in files: continue
                    need(re.fullmatch(r"[a-z0-9_]+\.gd", name), "unexpected independent harness filename")
                    bundle, pin = spec["bundle_members"][name]
                    need(re.fullmatch(r"docs/campaign/endgame-r01/evidence/[a-z]+/[a-z-]+\.zip", bundle), "unexpected archive path")
                    if bundle not in capsules:
                        capsule = git("show", rev+":"+bundle)
                        origin = spec["bundle_provenance"][bundle]
                        need(re.fullmatch("[0-9a-f]{40}",origin["reviewed_product"]) and sha(capsule)==origin["sha256"],
                             "whole independent QA capsule changed: "+bundle)
                        capsules[bundle] = capsule
                    with zipfile.ZipFile(io.BytesIO(capsules[bundle])) as z:
                        member = "harness/"+name
                        need(z.namelist().count(member)==1 and z.getinfo(member).file_size<200000, "missing/ambiguous/oversize GDScript "+name)
                        data = z.read(member)  # Never extract any archive save, log, ZIP or Python program.
                    need(sha(data) == pin, "independent script changed: "+name)
                    # OC-02. Adapt only reviewed world gestures after authenticating the archive.
                    if name in spec["world_interact_sha256"]:
                        data = data.replace(b"tap(KEY_ENTER)", b"tap(KEY_G)").replace(
                            b"input_edge(KEY_ENTER,", b"input_edge(KEY_G,")
                        need(sha(data) == spec["world_interact_sha256"][name], "input adapter drift: "+name)
                    if name == "iv_v_handoff.gd":
                        # Steer around the billet cradle after the smith, then walk the west lane.
                        old = b"\t\t\tvar goal:=Vector3(0,0,-9 if rz==0 else -22 if rz==1 else -32 if not rr.run.mark_seen else -44)\n"
                        new = old + b"\t\t\tif rz == 1: goal = Vector3(-3,0,-16) if pos.x > -2.3 else Vector3(-3,0,-23)\n"
                        need(data.count(old) == 1, "billet-cradle waypoint source drift")
                        data = data.replace(old, new)
                        need(sha(data) == spec["billet_cradle_route_sha256"], "billet-cradle input adapter drift")
                    # The newer native guard poses change the player's approach to the old trunk corner.
                    # After authenticating the original capsule AND G adapter, correct only the QA bot's
                    # physical west-gap route. No collider, entitlement, input dispatch or save changes.
                    if name == "vi_vii_handoff.gd":
                        old = b"\t\t\t\telif rr.run.road and pos.z>-31:moving_to(Vector3(-6.1,0,-33),0.5)"
                        new = (b"\t\t\t\telif rr.run.road and pos.z>-31.5:\n"
                               b"\t\t\t\t\tif pos.x> -5.7: moving_to(Vector3(-6.25,0,-28.8),0.3)\n"
                               b"\t\t\t\t\telse: moving_to(Vector3(-6.15,0,-33),0.4)")
                        need(data.count(old) == 1, "west-gap waypoint source drift")
                        data = data.replace(old, new)
                        need(sha(data) == spec["west_gap_route_sha256"], "west-gap input adapter drift")
                    files[name] = data
                need(script[3:] in files, "missing independent entry: "+script)
            else:
                need(re.fullmatch(r"tests/tools/part1_journey/[a-z0-9_]+\.gd", script), "unexpected entry script")
                git("cat-file", "-e", rev+":"+script)
    # A manifest cannot silently inherit an old/missing helper at the fixed QA path.
    for data in files.values():
        for ref in re.findall(rb'res://\.agent-work/independent/([a-z0-9_]+\.gd)', data):
            need(ref.decode() in files, "not all independent dependencies are pinned")
    return regions, spec, files, sha(raw), {key:spec["bundle_provenance"][key] for key in capsules}


def environment(home):
    # A dedicated clean directory for the editor as well as the game, not ~/.local or a player's profile.
    env = dict(os.environ, HOME=str(home), XDG_DATA_HOME=str(home), XDG_CONFIG_HOME=str(home/"config"),
               XDG_CACHE_HOME=str(home/"cache"), XDG_STATE_HOME=str(home/"state"), APPDATA=str(home),
               LOCALAPPDATA=str(home), ASH_PART1_TEST_HOME=str(home))
    return env


def launch(args, project, env, log, timeout, require=(), editor=False):
    begun = time.monotonic()
    with log.open("x") as out:
        proc = sp.run(args, stdout=out, stderr=sp.STDOUT, cwd=project, env=env, timeout=timeout)
    elapsed_s = round(time.monotonic()-begun,3)
    lines=log.read_text(errors="replace").splitlines()
    hard = [l for l in lines if ("SCRIPT ERROR" in l or l.startswith(("ERROR:", "FAIL ", "STEP FAIL"))) and not (editor and l in KNOWN_IMPORT)]
    need(proc.returncode == 0 and not hard, f"{log.name}: exit {proc.returncode}; {hard[:2]}; retained full log")
    for text in require:
        need(any(text in l for l in lines), f"{log.name}: missing assertion {text!r}")
    return {"log":log.name,"sha256":digest(log),"required":require,"wall_s":elapsed_s,
            "argv":[str(v).replace(str(project.parent),"<RUN>") for v in args],"cwd":"<RUN>/project",
            **({"known_optional_model_import_errors":[l for l in lines if l in KNOWN_IMPORT]} if editor else {})}


def verify_plates(project):
    # The editor's cache alone is insufficient: a fresh ending also needs the sidecar binding to its real CTEX.
    plates = sorted((project/"game/campaign").rglob("*.webp"))
    need(plates and len([p for p in plates if re.match(r"AR1_R0[1-4]_", p.name)])==4, "missing Garden source plates")
    for p in plates:
        side = Path(str(p)+".import")
        need(side.is_file(), f"missing import sidecar: {p.relative_to(project)}")
        refs = re.findall(r'^path(?:\.[^. =]+)?="res://(\.godot/imported/[^"]+)"',side.read_text(), re.M)
        need(refs and all((project/ref).is_file() and (project/ref).stat().st_size>0 for ref in refs), f"missing imported image: {p.relative_to(project)}")
    return len(plates)


def flag(slot, key, want):
    # A Godot ConfigFile is not necessarily JSON. Read only; never reconstruct campaign state.
    v = ("true" if want else "false") if type(want) is bool else str(want)
    return bool(re.search(r'^"'+re.escape(key)+r'":\s*'+v+r'(?=\s*[,\n])', slot.read_text(), re.M))


def run(args):
    regions, spec, helpers, manifest_hash, origins = manifest(args.revision,args.through)
    desc = [{"region":r, "stops":[s["label"] for s in spec["steps"][r]]} for r in regions]
    if args.plan:
        print(json.dumps({"revision":args.revision,"through":args.through,"stages":desc,"pinned_qa_gd":sorted(helpers),"capsules":origins,
                          "status":"plan only; no game or saves touched"},indent=2)); return
    need(sys.platform.startswith("linux") and sys.version_info >= (3,12), "Linux + Python 3.12+ required")
    engine = shutil.which(args.godot)
    need(engine and sp.check_output([engine,"--version"],text=True).strip() == ENGINE, "requires Godot "+ENGINE)
    parent=ROOT/".agent-work/part1-frozen"
    parent.mkdir(parents=True,exist_ok=True)
    need(shutil.disk_usage(parent).free >= 1024**3, "allow at least 1 GiB for the private export, resource import and logs")
    root=Path(tempfile.mkdtemp(prefix="run-", dir=parent)).resolve()
    print("Retaining isolated run including failures:", root, flush=True)
    project, home, scratch, editor = root/"project", root/"home", root/"home/part1-harness", root/"editor-home"
    for p in (project, scratch, editor): p.mkdir(parents=True)
    (home/".ash-part1-test").touch(exist_ok=False)
    receipt={"revision":args.revision,"git_tree":git("rev-parse",args.revision+"^{tree}").decode().strip(),"engine":ENGINE,
             "scope":args.through,"manifest_sha256":manifest_hash,"capsules":origins,"independent_gd":{k:sha(v) for k,v in helpers.items()},
             "result":"INCOMPLETE","completed":[]}
    report=root/"receipt.json"
    def record(): report.write_text(json.dumps(receipt,indent=2)+"\n")
    record()
    try:
        archive = root/"immutable-project.tar"
        git("archive","--format=tar","--output="+str(archive),args.revision)
        with tarfile.open(archive) as tar: tar.extractall(project,filter="data")
        archive.unlink()  # only the private disposable tar, never source or saves
        dst=project/".agent-work/independent"; dst.mkdir(parents=True,exist_ok=True)
        for name, data in helpers.items(): (dst/name).write_bytes(data)
        cmd=[engine,"--headless","--path",str(project)]
        receipt["import"]=launch(cmd+["--editor","--audio-driver","Dummy","--import"],project,environment(editor),root/"editor-import.log",900,editor=True)
        receipt["campaign_webp_imports"]=verify_plates(project); record()
        env=environment(home)
        data=home/"godot/app_userdata/ASH REQUIEM"
        need(not data.exists(), "game HOME is not pristine after isolated editor import")
        for index, r in enumerate(regions):
            first=inventory(data)
            need(set(first).issubset(NAMES[:index+1]) and all(n in first for n in NAMES[:index]), r+": out-of-order slot(s)")
            if NAMES[index] in first:
                need(index>=3 and flag(data/NAMES[index],"rooms",0),r+": not a fresh entrance checkpoint")
                if r=="Throne":
                    need(all(flag(data/NAMES[index],k,False) for k in ("withdrawal_ordered","cradle_released","part_i_complete")),r+": pre-existing world result")
                else:
                    need(flag(data/NAMES[index],"seal",False) and flag(data/NAMES[index],"ending_pending",False),r+": pre-existing progress, not first clear")
            stable={n:first[n] for n in NAMES[:index]}
            verified={"region":r,"prior_sha256":stable,"steps":[]}
            receipt["in_progress"]=verified;record()
            for step in spec["steps"][r]:
                before=inventory(data)
                script=step["script"]
                script=".agent-work/independent/"+script[3:] if script.startswith("qa/") else script
                replacements={"scratch":str(scratch), "i":stable.get(NAMES[0],""),"ii":stable.get(NAMES[1],"")}
                cli=[arg.format(**replacements) for arg in step["args"]]
                meta=launch(cmd+["--fixed-fps","60","--single-threaded-scene","--audio-driver","Dummy","--script","res://"+script,"--",*cli],
                            project,env,root/(step["label"]+".log"),900,step["must"])
                after=inventory(data)
                need(all(after.get(n)==v for n,v in stable.items()),step["label"]+": a predecessor changed")
                if step.get("unchanged"): need(before==after,step["label"]+": read-only cold proof changed a slot")
                for k,v in step.get("flags",{}).items(): need(flag(data/NAMES[index],k,v),step["label"]+": wrong durable "+k)
                if "json" in step:
                    raw=scratch/step["json"]; j=json.loads(raw.read_bytes())
                    need(j["chain_verified"] is True and j["journey_failures"]==[] and j["outcome"]=="VICTORY",r+": rejected JSON first clear")
                    need(j["i_digest"]==after[NAMES[0]] and j["ii_digest"]==after[NAMES[1]],r+": JSON handoff mismatch")
                    if r=="III": need(j["iii_digest"]==after[NAMES[2]] and j["entered_iv"] is True,r+": missing observed IV handoff")
                    meta["json_sha256"]=digest(raw)
                meta["slots_after_sha256"]=after
                verified["steps"].append(meta)
                record()
            need(NAMES[index] in after and set(after).issubset(NAMES[:index+2]),r+": missing result or future save")
            verified["earned_sha256"]=after[NAMES[index]]
            receipt["completed"].append(verified);receipt.pop("in_progress");record()
            print("VERIFIED",r,after[NAMES[index]],flush=True)
        receipt["result"]="FINAL_VERIFIED" if args.through=="Throne" else "QUALIFIED_PREFIX_ONLY"
        record()
    except (Exception, KeyboardInterrupt) as exc:
        receipt["result"]="STOPPED";receipt["reason"]=str(exc);record();raise
    print(receipt["result"],report)


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--revision",required=True,help="40-character local commit containing the final product, this runner and the recipe")
    p.add_argument("--through",choices=REGIONS,default="Throne",help="explicit partial prefix or complete Part I (default)")
    p.add_argument("--godot",default="godot");p.add_argument("--plan",action="store_true",help="validate pinned recipe without launching Godot or creating a HOME")
    try: run(p.parse_args())
    except (ValueError,OSError,sp.SubprocessError,KeyError,zipfile.BadZipFile) as e:
        print("STOP:",e,file=sys.stderr);sys.exit(1)
