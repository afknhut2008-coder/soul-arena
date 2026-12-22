extends RefCounted
const PORT:=9245
const BASE:="23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const DEFAULT:="ws://127.0.0.1:9245"

static func local_ip()->String:
	for iface in IP.get_local_interfaces():
		if not str(iface.name).begins_with("wlan"): continue
		for ip in iface.addresses:
			if private_ip(ip): return ip
	var other:=""
	for addr in IP.get_local_addresses():
		if not addr.is_valid_ip_address() or ":" in addr: continue
		if addr.begins_with("192.168."): return addr
		if private_ip(addr): other=addr
	return other

static func private_ip(addr:String)->bool:
	return addr.begins_with("192.168.") or addr.begins_with("10.") or (addr.begins_with("172.") and int(addr.get_slice(".",1)) in range(16,32))

# LAN codes carry a private IPv4 address and 18 random bits.
static func encode(ip:String,salt:int)->String:
	var bits:=0
	for x in ip.split("."): bits=(bits<<8)|int(x)
	bits=(bits<<18)|(salt&262143)
	var code:=""
	for i in 10:
		code=BASE[bits&31]+code
		bits>>=5
	return code

static func decode(code:String)->String:
	if code.length()!=10: return ""
	var bits:=0
	for c in code:
		var v:=BASE.find(c)
		if v<0: return ""
		bits=(bits<<5)|v
	var ip:="%d.%d.%d.%d"%[(bits>>42)&255,(bits>>34)&255,(bits>>26)&255,(bits>>18)&255]
	return ip if private_ip(ip) else ""

static func endpoint(value:String)->String:
	var url:=value.strip_edges().trim_suffix("/")
	if url.begins_with("wss://") and url.length()>6: return url
	if url.begins_with("ws://") and url.length()>5: return url
	return ""

