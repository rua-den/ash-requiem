extends RefCounted
## Region test fixture only: original owner formats retain previously earned seals on replay.
## This is NOT a claim that the earlier eight chapters were organically traversed in this run.
const Gate:=preload("res://game/campaign/throne/logic/seal_gate.gd")
var paths:Array[String]=[]
var saved_paths:Array[String]=[]
var owners:Array[GDScript]=[]
func setup()->bool:
	for i in 8:
		var owner:=load(Gate.ADAPTERS[i]) as GDScript
		owners.append(owner)
		saved_paths.append(owner.save_path)
		var path:="user://throne-earlier-%d-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec(),i]
		paths.append(path)
		owner.save_path=path
		var run:RefCounted=owner.Run.new(path)
		var state:Dictionary=run.call("_snapshot")
		if i<3:
			state.entitlements[Gate.IDS[i]]=true
			if i==1: state.kagari_reborn=true
			if i==2: state.entitlements[MorthisChapter.Run.ENDING_ACK]=true
		else:
			state.seal=true
			state.ending_ack=true
		if run.get("_store").write(state)!=OK: return false
	return Gate.inspect().ready()
func close()->void:
	for i in owners.size():
		owners[i].save_path=saved_paths[i]
		DirAccess.remove_absolute(paths[i])
