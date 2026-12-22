extends RefCounted

# Pose channels in source order. Height is in metres, rotations in degrees.
enum { HEIGHT, YAW, PITCH, TWIST, SHOULDER, HEAD, KNEE }
const ATTACKS := ["hit1","hit2","hit3"]
static var tracks:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/motion_curves.json"))

static func peak(name:String) -> Array:
	return tracks[name].poses[1]

static func expo(x:float)->float:
	return (1.-pow(2.,-9.*clampf(x,0.,1.)))/.998046875

# Reuse the working buffer. Gameplay owns contact time and clip duration.
static func sample(track:Dictionary, ms:float, result:PackedFloat32Array)->void:
	var keys:Array=track.poses
	var start:float=track.anticipation_ms
	var contact:float=start+track.snap_ms
	var hold:float=contact+track.pose_hold_ms
	var over:float=hold+track.overshoot_ms
	var phase:=0
	var weight:=smoothstep(0.,start,ms)
	if ms>=over:
		phase=4
		weight=smoothstep(over,over+track.recovery_ms,ms)
	elif ms>=hold:
		phase=3
		weight=smoothstep(hold,over,ms)
	elif ms>=contact:
		phase=2
		weight=smoothstep(contact,hold,ms)
	elif ms>=start:
		phase=1
		weight=expo((ms-start)/track.snap_ms) if track.snap_easing=="expo_out" else smoothstep(start,contact,ms)
	for axis in 7:
		var prev:float=keys[phase-1][axis] if phase>0 else 0.
		result[axis]=lerpf(prev,keys[phase][axis],weight)
