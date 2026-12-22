extends Control

var bar_state: Dictionary = {"pos": 0.5, "dir": 1.0, "active": true}

func _process(delta: float) -> void:
	if not bool(bar_state.get("active", false)):
		return
	var pos: float = float(bar_state.get("pos", 0.5))
	var dir: float = float(bar_state.get("dir", 1.0))
	pos += dir * delta * 1.22
	if pos >= 0.96:
		pos = 0.96
		dir = -1.0
	elif pos <= 0.04:
		pos = 0.04
		dir = 1.0
	bar_state["pos"] = pos
	bar_state["dir"] = dir
	queue_redraw()
