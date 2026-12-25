extends Node

# Plays the recordings in assets/audio (sources in CREDITS.md). Most sounds have several
# takes, numbered from 1. A different take and a slightly different pitch every time keeps
# gunfire and footsteps from sounding like a machine.
const TAKES={"pistol":3,"rifle":4,"rocket":1,"boom":2,"flame":1,"blaster":2,"dry":1,"reload_out":5,"reload_in":5,"reload_bolt":2,"shell":3,
	"step":8,"step_metal":8,"stomp":3,"flesh":4,"gore":3,"fall":4,"growl":5,"attack":5,"pain":5,"die":3,
	"zombie_growl":6,"zombie_attack":3,"zombie_pain":4,"zombie_die":2,"big_growl":5,"big_attack":4,"big_pain":4,"big_die":2,
	"hurt":3,"heart":1,"switch":1,"pickup":2,"click":1,"knock":1,"spark":3,"metal_hit":2,"gate":1,
	"distant":5,"drip":4,"drone":1,"vent":1,"room":1,"pump":1,"portal":1}
const LOOPS=["flame","drone","vent","room","pump","portal"]
const MAX_VOICES=28
var sounds={}
var last_take={}
var voices=0
var beds=[]
var held={}

func _ready():
	# Everything in the world goes through a small concrete echo. Menus and ambience do not.
	if AudioServer.get_bus_index("World")==-1:
		AudioServer.add_bus()
		var bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"World")
		var room=AudioEffectReverb.new()
		room.room_size=0.55
		room.damping=0.55
		room.wet=0.16
		room.dry=0.95
		AudioServer.add_bus_effect(bus,room)
		AudioServer.add_bus_effect(bus,AudioEffectHardLimiter.new())
	for key in TAKES:
		sounds[key]=[]
		for i in range(TAKES[key]):
			var stream=load("res://assets/audio/%s_%d.ogg" % [key,i+1])
			stream.loop=key in LOOPS
			sounds[key].append(stream)

func pick(key):
	var takes=sounds[key]
	var n=randi()%takes.size()
	if n==last_take.get(key,-1): n=(n+1)%takes.size()
	last_take[key]=n
	return takes[n]

func start(speaker,stream,volume,spread):
	voices+=1
	speaker.stream=stream
	speaker.volume_db=volume
	speaker.pitch_scale=randf_range(1.0-spread,1.0+spread)
	speaker.finished.connect(func():
		voices-=1
		speaker.queue_free())
	speaker.play()

# A sound at the player's own ears: guns, steps, menus.
func play(key,volume=-6.0,take=-1):
	if voices>=MAX_VOICES: return
	var speaker=AudioStreamPlayer.new()
	speaker.bus="World" if key!="click" else "Master"
	add_child(speaker)
	start(speaker,pick(key) if take<0 else sounds[key][take],volume,0.04)

func play_later(key,delay,volume):
	get_tree().create_timer(delay).timeout.connect(play.bind(key,volume))

# A sound somewhere in the level. The player can hear which side it comes from.
func play_at(key,at,volume=0.0,spread=0.07):
	if voices>=MAX_VOICES: return
	var speaker=speaker_at(self,at)
	start(speaker,pick(key),volume,spread)

func speaker_at(parent,at):
	var speaker=AudioStreamPlayer3D.new()
	speaker.bus="World"
	speaker.unit_size=5.0
	speaker.max_distance=45.0
	speaker.position=at
	parent.add_child(speaker)
	return speaker

# A loop that belongs to a thing in the level and is removed together with it.
func loop_at(key,parent,at,volume):
	var speaker=speaker_at(parent,at)
	speaker.stream=sounds[key][0]
	speaker.volume_db=volume
	speaker.play()
	return speaker

# A loop that is on while something is true, such as the flamethrower.
func hold(key,on,volume):
	if key not in held:
		held[key]=AudioStreamPlayer.new()
		held[key].stream=sounds[key][0]
		held[key].bus="World"
		held[key].volume_db=volume
		add_child(held[key])
	if on and not held[key].playing: held[key].play()
	if not on and held[key].playing: held[key].stop()

# Background loops, given as [name, volume]. The old ones fade out under the new ones.
func ambience(list):
	for old in beds:
		var fade=create_tween()
		fade.tween_property(old,"volume_db",-60.0,1.5)
		fade.tween_callback(old.queue_free)
	beds.clear()
	for bed in list:
		var speaker=AudioStreamPlayer.new()
		speaker.stream=sounds[bed[0]][0]
		speaker.volume_db=-45.0
		add_child(speaker)
		speaker.play()
		create_tween().tween_property(speaker,"volume_db",bed[1],2.0)
		beds.append(speaker)
