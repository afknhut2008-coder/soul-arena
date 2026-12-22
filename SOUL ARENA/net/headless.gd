extends Node
const Server=preload("res://net/room_server.gd")
func _ready()->void:
	var server:=Server.new()
	add_child(server)
	var ip:=OS.get_environment("SOUL_BIND")
	var port:=int(OS.get_environment("SOUL_PORT"))
	if port==0: port=9245
	if ip.is_empty(): ip="127.0.0.1"
	if server.serve(ip,port)!=OK:
		push_error("Could not listen on %s:%d"%[ip,port])
		get_tree().quit(1)
	else:
		print("SOUL ARENA v10 ready on %s:%d"%[ip,port])
