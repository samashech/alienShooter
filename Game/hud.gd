extends Control

const Data=preload("res://campaign.gd")
const MILK="F6ECDB"
const DIM="B5C2CA"
const YELLOW="FFC170"
const RED="FF7561"
const BLUE="74E6DF"
const NIGHT="0C1B25"
var game
var font=ThemeDB.fallback_font
var big
var hover=Vector2.ZERO

func _ready():
	big=FontVariation.new()
	big.base_font=font
	big.variation_embolden=0.84

func rect(x,y,w,h,c,alpha=1.0):
	draw_rect(Rect2(x,y,w,h),Color(Color(c),alpha))

func line(a,b,c,w=1.0,alpha=1.0):
	draw_line(a,b,Color(Color(c),alpha),w,true)

func txt(x,y,t,sz=18,c=MILK,bold=false):
	draw_string(big if bold else font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(c))

func mid(x,y,t,sz=18,c=MILK,bold=false):
	var f=big if bold else font
	txt(x-f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x/2.0,y,t,sz,c,bold)

func paragraph(x,y,t,w,sz=19,c=MILK):
	var text=""
	for word in t.split(" "):
		var next=text+" "+word if text!="" else word
		if font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w:
			txt(x,y,text,sz,c)
			y+=sz+9
			text=word
		else: text=next
	txt(x,y,text,sz,c)
	return y+sz+24

func clicked(p):
	if game.state=="menu" and p.y>=406 and p.y<=481:
		if p.x>=74 and p.x<=124: game.cycle(-1)
		if p.x>=412 and p.x<=468: game.cycle(1)
	elif game.state=="menu" and Rect2(76,500,390,62).has_point(p): game.confirm()
	elif game.state in ["brief","dead","credits","ending","pause"]: game.confirm()

func panorama():
	for i in range(90):
		var color=Color("102632").lerp(Color("B1684F"),pow(i/90.0,2.0))
		draw_rect(Rect2(0,i*8,1280,8),color)
	var sun=Vector2(949,302)
	draw_circle(sun,166,Color("FFAE6E"),true,-1,true)
	for i in range(13):
		var y=323+i*11
		var r=sqrt(166.0*166.0-(y-302)*(y-302))
		rect(949-r,y,r*2,1+i*0.44,"964E45")
	for i in range(3):
		var edge=PackedVector2Array([Vector2(0,720)])
		for j in range(65):
			edge.push_back(Vector2(j*20,410+i*48+29*cos(j*0.26+i*11)+16*sin(j*0.71)+7*sin(j*1.23)))
		edge.push_back(Vector2(1280,720))
		draw_colored_polygon(edge,Color(["965F51","533F42","28313A"][i]))
	for i in range(14):
		var h=38+(i*23)%82
		rect(675+i*45,511-h,43,h,NIGHT)
		rect(680+i*45,518-h,18,3,YELLOW if i%3==0 else DIM,0.73)
	# Repeater tower on the salt flat.
	for x in [813,1030,1172]:
		var h=360 if x==1030 else 213
		var p=Vector2(x,485-h)
		for s in [-1,1]:
			line(Vector2(x+s*30,486),p,NIGHT,5)
			line(Vector2(x+s*136,486),p+Vector2(0,53),NIGHT,1.5)
		for j in range(9):
			var q=p+Vector2(0,h*(j+1)/10.0)
			var w=(j+1)*3.0
			line(q-Vector2(w,0),q+Vector2(w,0),NIGHT,3.0)
			line(q-Vector2(w,0),q+Vector2(w+3,h/10.0),NIGHT,2.0)
		rect(x-13,p.y+14,26,29,NIGHT)
		rect(x-4,p.y-4,8,7,RED)
	rect(0,511,1280,209,NIGHT)
	for i in range(34):
		rect(650+(43*i)%550,522+(i*31)%161,40+i*1.2,2,"EAAA7F",0.12)
	for i in range(76):
		rect(i*10,0,10,720,"091923",1.0-pow(i/76.0,3.7))
	rect(75,66,26,6,YELLOW)
	txt(116,75,"K H A R   /   0 7       •       K U T C H",14,DIM,true)
	txt(1106,668,"SR    01.00",14,DIM,true)

func _draw():
	if game==null: return
	var mode=game.state
	match mode:
		"menu":
			panorama()
			txt(69,220,"SALT",106,MILK,true)
			txt(69,316,"RELAY",106,YELLOW,true)
			txt(78,365,"Something below remembers every shot.",21,MILK)
			rect(76,409,390,63,"243845")
			mid(102,449,"‹",30,YELLOW)
			mid(439,449,"›",30,YELLOW)
			mid(271,448,"0%d   /   %s" % [game.selected+1,Data.SECTORS[game.selected].title.to_upper()],18,MILK,true)
			rect(76,500,390,62,"FFD097" if Rect2(76,500,390,62).has_point(get_local_mouse_position()) else YELLOW)
			mid(271,539,"ENTER      /      PLAY SECTOR",19,NIGHT,true)
			txt(77,604,"A  /  D     Select unlocked sector",16,DIM)
			txt(77,637,"N   New run       F11   Fullscreen       Esc   Quit",15,DIM)
		"brief","ending","credits":
			panorama()
			if mode=="credits":
				txt(76,200,"SALT RELAY",64,YELLOW,true)
				txt(78,251,"END OF TRANSMISSION    /    06 OF 06",18,MILK,true)
				txt(78,338,"Nila Vora     •     Rescue",21,MILK)
				txt(78,378,"Imran Sheikh     •     Maintenance",21,MILK)
				txt(78,418,"Dr Leela Sen     •     Survey lead",21,MILK)
				txt(78,503,"An original game built with Godot Engine",18,DIM)
				txt(78,541,"All six sectors are open for replay.",18,DIM)
				txt(78,650,"ENTER    /    TITLE",20,YELLOW,true)
				return
			var end=mode=="ending"
			var sec=Data.SECTORS[game.selected]
			txt(77,145,"SURFACE   /   DAWN" if end else "SECTOR   0%d    /    %s" % [game.selected+1,sec.tool.to_upper()],16,YELLOW,true)
			txt(73,218,"The last click" if end else sec.title,54,MILK,true)
			var y=279
			for msg in (Data.EPILOGUE if end else sec.intro):
				y=paragraph(78,y,msg,551,19)
			if not end: paragraph(78,550,sec.hint,544,17,BLUE)
			txt(78,650,"ENTER    /    CREDITS" if end else "ENTER    /    DEPLOY",20,YELLOW,true)
		"pause","dead":
			rect(0,0,1280,720,NIGHT,0.89)
			mid(640,129,"SECTOR   0%d     /     %s" % [game.stage+1,game.sector.title.to_upper()],18,YELLOW,true)
			mid(640,223,"Signal lost" if mode=="dead" else "On standby",60,MILK,true)
			mid(640,304,"WASD   Move      Shift   Run      Space   Evade      E   Use",20,MILK)
			mid(640,347,"LMB   Fire      RMB   Aim      Q   Shoulder      R   Reload",20,MILK)
			mid(640,390,"G   Echo lure      1–4   Weapons      F11   Fullscreen",20,MILK)
			if mode=="pause":
				mid(640,458,"←    Mouse sensitivity    %d    →" % roundi(game.sensitivity*10000),18,BLUE)
				mid(640,549,"ESC    Resume          R    Retry sector          M    Menu",19,YELLOW,true)
			else:
				mid(640,549,"ENTER    Retry sector          ESC    Menu",19,YELLOW,true)
		"play": draw_play()

func diamond(world,col,tag):
	var cam=game.camera
	var p=cam.unproject_position(world)
	if cam.is_position_behind(world):
		p=Vector2(1224 if cam.to_local(world).x>=0 else 56,350)
	p=p.clamp(Vector2(57,144),Vector2(1223,521))
	var shape=PackedVector2Array([p+Vector2(0,-9),p+Vector2(9,0),p+Vector2(0,9),p+Vector2(-9,0),p+Vector2(0,-9)])
	draw_polyline(shape,Color(NIGHT),5.0,true)
	draw_polyline(shape,Color(col),2.7,true)
	var width=font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+14
	rect(p.x-width/2,p.y+14,width,23,NIGHT,0.9)
	mid(p.x,p.y+31,tag,14,col,true)

func draw_play():
	var g=game
	if g.hurt>0:
		for i in range(12):
			draw_rect(Rect2(i*6,i*6,1280-i*12,720-i*12),Color(1.0,0.18,0.08,g.hurt*(12-i)/13.0),false,6)
	rect(32,28,366,81,NIGHT,0.9)
	rect(32,28,4,81,YELLOW)
	txt(52,55,"0%d    /    %s" % [g.stage+1,g.sector.title.to_upper()],15,YELLOW,true)
	txt(52,87,g.objective(),18,MILK,true)
	rect(1032,28,215,55,NIGHT,0.89)
	txt(1047,61,"CONTACTS    %02d" % g.enemies.size(),16,MILK,true)
	txt(1200,61,"ESC",14,DIM)
	for e in g.enemies:
		if e.kind>=4:
			rect(450,31,380,55,NIGHT,0.87)
			var shield=e.kind==5 and g.panel_no<3
			mid(640,57,Data.SPECIES[e.kind][0].to_upper()+("   /   SHIELDED" if shield else ""),16,MILK,true)
			rect(466,68,348,6,"425763")
			rect(466,68,348.0*e.hp/e.hp_max,6,BLUE if shield else RED)
	var target=g.target_pos()
	var can=g.can_use()
	var dist=g.player.position.distance_to(target)
	var task=g.tele_task()
	# The dynamite is only marked once the player is close: finding it is the point.
	var searching=task=="find" and dist>9.0
	var hunting=task=="" and g.panel_no>=g.panels.size() and not g.enemies.is_empty()
	if not searching and (not hunting or dist>4.0):
		diamond(target+Vector3.UP*1.95,RED if hunting else (BLUE if g.gate.visible else YELLOW),"E   USE" if can else "%d m" % roundi(dist))
	if g.echo.remaining>0:
		diamond(g.outlets[g.echo.side].position+Vector3.UP*2.5,BLUE,"%.1f s" % g.echo.remaining)
	var center=Vector2(640,360)
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var gap=(4 if g.aim else 8)+g.kick*13
		line(center+dir*gap,center+dir*(gap+8),NIGHT,4)
		line(center+dir*gap,center+dir*(gap+8),RED if g.targeted else MILK,2)
		if g.hit>0:
			var d=dir.rotated(PI/4)
			line(center+d*9,center+d*16,YELLOW,3)
	draw_circle(center,1.7,Color(MILK))
	if g.caption_left>0:
		var w=font.get_string_size(g.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+38
		rect(640-w/2,542,w,39,NIGHT,0.88)
		mid(640,568,g.caption,17,MILK)
	rect(32,603,246,83,NIGHT,0.91)
	txt(49,634,"VITALS     %03d" % g.health,16,MILK,true)
	txt(184,634,"EVADE",13,BLUE if g.dash_wait<=0 else DIM)
	rect(50,650,209,11,"46555B")
	rect(50,650,2.09*g.health,11,RED if g.health<36 else YELLOW)
	rect(998,603,250,83,NIGHT,0.91)
	var gun=Data.GUNS[g.weapon]
	txt(1012,633,"%d   /   %s" % [g.weapon+1,gun[0]],15,DIM,true)
	txt(1012,665,"RELOADING" if g.reload>0 else "R    RELOAD",14,YELLOW,true)
	mid(1190,656,"%02d" % g.ammo[g.weapon],38,MILK,true)
	rect(456,617,368,59,NIGHT,0.86)
	mid(640,642,"G    SEND KNOCK" if g.echo.remaining<=0 else "REPLAY     /     %.1f s" % g.echo.remaining,15,BLUE,true)
	rect(473,655,334*(1-g.echo.remaining/2.0),4,BLUE)
	if g.timer<13 and g.stage==0:
		mid(640,705,"WASD   Move     •     RMB   Aim     •     LMB   Fire     •     E   Use     •     Esc   Controls",15,MILK,true)
