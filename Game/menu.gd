extends Control

# Every screen except the fight itself. Buttons are steel plates, seen by the light of a
# torch that follows the mouse or the arrow keys.
const Data=preload("res://campaign.gd")
const BONE=Color("ded5c1")
const MUTED=Color("a39b8b")
const DIM=Color("6f695e")
const BLOOD=Color("b5281f")
const STENCIL=preload("res://assets/fonts/StardosStencil-Bold.ttf")
const TEXT=preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const STEEL=preload("res://assets/textures/rusty_metal_02_Diffuse.jpg")
const LEFT=96.0
const PLATE_HEIGHT=52.0
const PLATE_GAP=12.0
const KEYS=[["W A S D","Move"],["Shift","Run"],["Space","Evade"],["Right mouse","Aim"],["Left mouse","Fire"],
	["R","Reload"],["1 to 5","Choose gun"],["Q","Change shoulder"],["E","Use"],["G","Knock, to lure them away"],["F11","Full screen"],["Esc","Pause"]]

var game
var page="main"        # On the title and pause screens: main, sectors or controls.
var chosen=0
var plates=Control.new()
var words=Control.new()
var labels=Control.new()
var shade:GradientTexture2D
var torch=Vector2(250,360)

func _ready():
	var dark=Gradient.new()
	dark.set_color(0,Color(0.02,0.018,0.015,0.94))
	dark.set_color(1,Color(0.02,0.018,0.015,0.0))
	shade=GradientTexture2D.new()
	shade.gradient=dark
	shade.fill_to=Vector2(1,0)
	for layer in [plates,words,labels]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		layer.mouse_filter=MOUSE_FILTER_IGNORE
	mouse_filter=MOUSE_FILTER_IGNORE
	plates.material=shader("""
uniform vec2 torch;
varying vec2 at;
void vertex(){ at=VERTEX; }
void fragment(){
	float lit=smoothstep(300.0,20.0,distance(at,torch));
	COLOR.rgb*=mix(vec3(0.20,0.19,0.18),vec3(1.0,0.93,0.80),lit);
}""")
	# Old paint: the big letters are worn through in places.
	words.material=shader("""
varying vec2 at;
float grain(vec2 p){ return fract(sin(dot(floor(p),vec2(12.9898,78.233)))*43758.5453); }
float cloud(vec2 p){
	vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(grain(p),grain(p+vec2(1,0)),f.x),mix(grain(p+vec2(0,1)),grain(p+vec2(1,1)),f.x),f.y);
}
void vertex(){ at=VERTEX; }
void fragment(){
	float wear=cloud(at/26.0)*0.5+cloud(at/9.0)*0.3+cloud(at/2.6)*0.2;
	COLOR.a*=mix(0.25,1.0,smoothstep(0.24,0.36,wear));
	COLOR.rgb*=0.75+0.35*cloud(at/14.0);
}""")
	plates.draw.connect(draw_plates)
	words.draw.connect(draw_heading)
	labels.draw.connect(draw_labels)

func shader(body):
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="shader_type canvas_item;\n"+body
	return mat

# Called when the game changes to another screen.
func open():
	page="main"
	chosen=0
	visible=game.state!="play"

# The buttons of the current screen, as [label, note, action].
func buttons():
	if game.state in ["menu","pause"] and page=="controls":
		return [["Mouse speed","%d" % roundi(game.sensitivity*10000),""],["Back","","main"]]
	match game.state:
		"menu":
			if page=="sectors":
				var list=[]
				for i in range(Data.SECTORS.size()):
					var open_now=i<=game.unlocked
					list.append([Data.SECTORS[i].title if open_now else "Locked",str(i+1),"sector" if open_now else ""])
				return list+[["Back","","main"]]
			var going=game.unlocked>0
			return [["Continue" if going else "Start",Data.SECTORS[game.unlocked].title,"continue"],["Choose sector","","sectors"],["Controls","","controls"],["Quit","","quit"]]
		"brief": return [["Go in","","enter"],["Main menu","","menu"]]
		"pause": return [["Resume","","resume"],["Restart sector","","retry"],["Controls","","controls"],["Main menu","","menu"]]
		"dead": return [["Try again","","retry"],["Main menu","","menu"]]
		"ending": return [["Credits","","next"]]
		"credits": return [["Main menu","","next"]]
	return []

func act(action):
	if action=="": return
	game.sfx.play("switch",-8.0)
	match action:
		"main","sectors","controls":
			page=action
			chosen=0
			if action=="sectors":
				chosen=game.selected
				game.preview(chosen)
		"continue":
			game.selected=game.unlocked
			game.set_mode("brief")
		"sector":
			game.selected=chosen
			game.set_mode("brief")
		"enter": game.start_stage(game.selected)
		"retry": game.start_stage(game.stage)
		"resume": game.set_mode("play")
		"menu": game.set_mode("menu")
		"next": game.confirm()
		"quit": get_tree().quit()

func choose(index):
	if index==chosen: return
	chosen=index
	game.sfx.play("click",-14.0)
	# The corridor behind the list belongs to the sector under the torch.
	if page=="sectors" and chosen<=game.unlocked: game.preview(chosen)

func key(k):
	var list=buttons()
	if list.is_empty(): return
	if k in [KEY_W,KEY_UP]: choose(posmod(chosen-1,list.size()))
	elif k in [KEY_S,KEY_DOWN]: choose(posmod(chosen+1,list.size()))
	elif k in [KEY_A,KEY_LEFT]: change_speed(-1)
	elif k in [KEY_D,KEY_RIGHT]: change_speed(1)
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: act(list[chosen][2])
	elif k==KEY_ESCAPE:
		if page!="main": act("main")
		elif game.state=="pause": act("resume")
		elif game.state!="menu": act("menu")

func change_speed(direction):
	if page!="controls" or chosen!=0: return
	game.change_sensitivity(direction)
	game.sfx.play("click",-14.0)

func plate_under(p):
	for i in range(buttons().size()):
		if plate_rect(i).has_point(p): return i
	return -1

func hover(p):
	var i=plate_under(p)
	if i>=0: choose(i)

func click(p):
	var i=plate_under(p)
	if i<0: return
	choose(i)
	if page=="controls" and i==0: change_speed(1 if p.x>plate_rect(0).get_center().x else -1)
	else: act(buttons()[i][2])

func plate_rect(i):
	var count=buttons().size()
	var bottom=640.0
	var top=bottom-count*(PLATE_HEIGHT+PLATE_GAP)+PLATE_GAP
	return Rect2(LEFT,top+i*(PLATE_HEIGHT+PLATE_GAP),340,PLATE_HEIGHT)

func _process(dt):
	if not visible: return
	chosen=clampi(chosen,0,maxi(0,buttons().size()-1))
	var place=plate_rect(chosen)
	var wanted=Vector2(clampf(get_local_mouse_position().x,place.position.x+60,place.end.x-40),place.get_center().y)
	torch=torch.lerp(wanted,minf(1.0,dt*14.0))
	plates.material.set_shader_parameter("torch",torch)
	queue_redraw()
	plates.queue_redraw()
	words.queue_redraw()
	labels.queue_redraw()

func write(canvas,x,y,line,size,color,font=TEXT,align=HORIZONTAL_ALIGNMENT_LEFT,width=-1.0):
	canvas.draw_string(font,Vector2(x,y),line,align,width,size,color)

func paragraph(y,line,color,size=22):
	var width=500.0
	draw_multiline_string(TEXT,Vector2(LEFT,y),line,HORIZONTAL_ALIGNMENT_LEFT,width,size,-1,color)
	return y+TEXT.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,width,size).y+12.0

func _draw():
	var state=game.state
	if state in ["pause","dead"]: draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.018,0.015,0.55 if state=="pause" else 0.72))
	draw_texture_rect(shade,Rect2(0,0,size.x*0.68,size.y),false)
	if page=="controls" and state in ["menu","pause"]:
		for i in range(KEYS.size()):
			write(self,LEFT,196+i*28,KEYS[i][0],20,BONE)
			write(self,LEFT+140,196+i*28,KEYS[i][1],20,MUTED)
	elif state=="menu" and page=="main": write(self,LEFT+4,240,"They come through the teleporters",24,MUTED)
	elif state=="brief":
		var sector=Data.SECTORS[game.selected]
		write(self,LEFT+2,112,"Sector %d of %d" % [game.selected+1,Data.SECTORS.size()],22,MUTED)
		var y=236.0
		for i in range(sector.intro.size()): y=paragraph(y,sector.intro[i],BONE if i==sector.intro.size()-1 else MUTED)
	elif state=="ending":
		var y=236.0
		for line in Data.EPILOGUE: y=paragraph(y,line,MUTED)
	elif state=="credits":
		var y=236.0
		for line in ["Built with Godot Engine","Monsters, sounds, textures and props by artists who gave their work away under CC0. Their names are in CREDITS.md","Fonts: Stardos Stencil by Vernon Adams, Barlow by Jeremy Tribby"]: y=paragraph(y,line,MUTED)
	elif state in ["pause","dead"]: write(self,LEFT+2,240,"%s, sector %d" % [game.sector.title,game.stage+1],24,MUTED)

func draw_heading():
	var state=game.state
	if state in ["menu","pause"] and page!="main":
		write(words,LEFT,150,"Controls" if page=="controls" else "Choose sector",56,BONE,STENCIL)
		return
	match state:
		"menu": write(words,LEFT,200,"Salt Relay",124,BONE,STENCIL)
		"brief": write(words,LEFT,182,Data.SECTORS[game.selected].title,72,BONE,STENCIL)
		"pause": write(words,LEFT,196,"Paused",96,BONE,STENCIL)
		"dead": write(words,LEFT,196,"You died",116,BLOOD,STENCIL)
		"ending": write(words,LEFT,182,"Silence",84,BONE,STENCIL)
		"credits": write(words,LEFT,182,"Credits",84,BONE,STENCIL)

func draw_plates():
	var list=buttons()
	for i in range(list.size()):
		var place=plate_rect(i)
		var c=7.0
		# A plate with its corners cut off. Each one shows another piece of the same steel sheet.
		var corners=PackedVector2Array([place.position+Vector2(c,0),Vector2(place.end.x-c,place.position.y),place.position+Vector2(place.size.x,c),place.end-Vector2(0,c),place.end-Vector2(c,0),Vector2(place.position.x+c,place.end.y),Vector2(place.position.x,place.end.y-c),place.position+Vector2(0,c)])
		var uvs=PackedVector2Array()
		for p in corners: uvs.append((p-place.position)/620.0+Vector2(0.07+fmod(i*0.31,0.4),0.05+fmod(i*0.23,0.8)))
		plates.draw_colored_polygon(corners,Color(0.62,0.58,0.54),uvs,STEEL)
		corners.append(corners[0])
		plates.draw_polyline(corners,Color(0,0,0,0.75),2.0,true)
		plates.draw_line(place.position+Vector2(c,1.5),Vector2(place.end.x-c,place.position.y+1.5),Color(1,0.95,0.85,0.35),1.0)
		for rivet in [place.position+Vector2(14,12),Vector2(place.end.x-14,place.position.y+12),place.end-Vector2(14,12),Vector2(place.position.x+14,place.end.y-12)]:
			plates.draw_circle(rivet+Vector2(0,1),3.4,Color(0,0,0,0.6),true,-1,true)
			plates.draw_circle(rivet,2.8,Color(0.6,0.56,0.5),true,-1,true)

# On a layer without the torch, so the words can always be read.
func draw_labels():
	var list=buttons()
	for i in range(list.size()):
		var place=plate_rect(i)
		var on=i==chosen
		var usable=list[i][2]!="" or page=="controls"
		var color=(BONE if on else MUTED) if usable else DIM
		var note=list[i][1]
		var x=place.position.x+32
		if page=="sectors" and note!="":
			write(labels,x,place.position.y+35,note,24,color,STENCIL)
			x+=32
		elif note!="": write(labels,place.position.x,place.position.y+34,note,20,color,TEXT,HORIZONTAL_ALIGNMENT_RIGHT,place.size.x-32)
		write(labels,x,place.position.y+35,list[i][0],26,color,STENCIL)
