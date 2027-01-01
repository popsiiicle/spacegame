extends Node

const IP_ADDRESS := "localhost"
const PORT := 46985
var roomid: String
var pscene := preload("res://scenes/pcharacter/character.tscn")
var peer: NodeTunnelPeer

# join relay server
func _ready():
	peer = NodeTunnelPeer.new()

	peer.connect_to_relay("us-east.nodetunnel.io:8080", "33fcacdj7j0thrs") # https://www.nodetunnel.io/
	multiplayer.multiplayer_peer = peer
	
	gfunc.cprint(self,"Authenticating")
	await peer.authenticated
	gfunc.cprint(self,"Authenticated!")

	peer.error.connect(
		func(error_msg):
			push_error("NodeTunnel Error: ", error_msg)
	)


#create server
func start_server() -> void:
	#peer = ENetMultiplayerPeer.new()
	#peer.create_server(PORT)
	#multiplayer.multiplayer_peer = peer
	
	#Unnecessary, but will keep in case it is needed
	gfunc.cprint(self,"server started")
	
	peer.host_room(true, "My Room")
	
	gfunc.cprint(self,"Hosting room...")
	await peer.room_connected
	roomid = peer.get_room_id()
	gfunc.cprint(self,str("Connected to room: ", roomid))
	
	#adds players when they connect
	multiplayer.peer_connected.connect(add_player)
	
	#adds host to lobby
	add_player(multiplayer.get_unique_id())

	#port forwarding with UPNP #HACK 
	#var upnp = UPNP.new()
	#var discover_result = upnp.discover()
	#
	#if discover_result == UPNP.UPNP_RESULT_SUCCESS:
		#if upnp.get_gateway() and upnp.get_gateway().is_valid_gateway():
			#
			#var map_result_udp = upnp.add_port_mapping(PORT,PORT,"godot_udp", "UDP", 0)
			#var map_result_tcp = upnp.add_port_mapping(PORT,PORT,"godot_tcp", "TCP", 0)
			#
			#if not map_result_udp == UPNP.UPNP_RESULT_SUCCESS:
				#upnp.add_port_mapping(PORT,PORT,"", "UDP")
			#if not map_result_tcp == UPNP.UPNP_RESULT_SUCCESS:
				#upnp.add_port_mapping(PORT,PORT,"", "TCP")
			#if not map_result_udp == UPNP.UPNP_RESULT_SUCCESS or map_result_tcp == UPNP.UPNP_RESULT_SUCCESS:
				#printerr("Upnp port forwarding failed")



#called on host only (hopefully)
signal player_joined(id, playernode: Node3D) #HACK: won't work if there's a main menu or spectator or smth as Node3D may not exist yet
func add_player(peer_id):
	gfunc.cprint(self,"player joined (peer id: %d)" % peer_id)
	
	if peer_id != 1:
		pass
		#peer.get_peer(peer_id).set_timeout(30000,30000,60000)
		#HACK
	
	player_joined.emit(peer_id)
	
	#spawns player as being dead
	spawn_deathcamera.rpc(peer_id)

#spawn player as respawning camera 
#should only run on server, and MultiplayerSpawner replicates it to clients
@rpc("any_peer","call_local")
func spawn_deathcamera(id: int):
	if !multiplayer.is_server(): return
	DeathCamera.create(id) 

#spawns player after respawn timer runs out.  runs on server only 
func spawn_player(peer_id: int) -> Node3D:
	if !multiplayer.is_server():
		printerr("spawning players should only happen on client")
		return
	
	#spawn player, set name to peer id, and add to tree
	var player = pscene.instantiate()
	player.name = str(peer_id)
	gvars.level.add_child(player,true)
	
	return player
	
	
	
#CLIENT CODE (server should worry about everything and send back a replicated deathcamera node.)
func start_client(inputroomid: String) -> void:
	print(inputroomid)
	peer.join_room(inputroomid)
	gfunc.cprint(self,"Joining room...")
	await peer.room_connected
	roomid = peer.get_room_id()
	gfunc.cprint(self,str("Connected to room: ", roomid))


	

# Get this from a LineEdit or something
#func join_room() -> void:
	
	#peer = ENetMultiplayerPeer.new()
	#peer.create_client(ipaddress,port)
	#multiplayer.multiplayer_peer = peer
