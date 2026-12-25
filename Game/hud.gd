extends Control

# Drawn over the fight. No boxes: small words with a dark edge, in the corners, out of the way.
const Data=preload("res://campaign.gd")
const BONE=Color("ded5c1")
const MUTED=Color("a39b8b")
const BLOOD=Color("d2402f")
const GOLD=Color("e0b060")
const STENCIL=preload("res://assets/fonts/StardosStencil-Bold.ttf")
const TEXT=preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
var game

func write(x,y,line,size,color,align=HORIZONTAL_ALIGNMENT_LEFT,font=TEXT):
	var width=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if align==HORIZONTAL_ALIGNMENT_CENTER: x-=width/2
	if align==HORIZONTAL_ALIGNMENT_RIGHT: x-=width
	draw_string_outline(font,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,Color(0,0,0,0.6*color.a))
	draw_string(font,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func bar(x,y,width,height,part,color):
	draw_rect(Rect2(x-1,y-1,width+2,height+2),Color(0,0,0,0.55))
	draw_rect(Rect2(x,y,width*clampf(part,0,1),height),color)

func _draw():
	if game==null or game.state!="play": return
	draw_hurt()
	draw_threat()
	draw_markers()
	draw_crosshair()
	draw_corners()
	if game.caption_left>0:
		write(640,590,game.caption,22,Color(BONE,clampf(game.caption_left*3.0,0,1)),HORIZONTAL_ALIGNMENT_CENTER)

# Red creeps in from the edges after a hit, and stays a little when health is low.
func draw_hurt():
	var low=0.3*(1.0-game.health/36.0) if game.health<36 else 0.0
	var strength=maxf(game.hurt,low)
	if strength<=0: return
	for i in range(14):
		draw_rect(Rect2(i*8,i*8,size.x-i*16,size.y-i*16),Color(0.5,0.02,0.01,strength*(14-i)/15.0),false,8)

# A red arc points at whatever did the damage. While aiming, the player cannot see the
# floor at their feet, so acid about to land there is announced.
func draw_threat():
	var g=game
	if g.hurt_shown>0:
		var to=(g.hurt_from-g.player.position).rotated(Vector3.UP,-g.yaw)
		var angle=atan2(to.x,-to.z)-PI/2
		draw_arc(Vector2(640,360),130,angle-0.32,angle+0.32,20,Color(BLOOD,minf(1.0,g.hurt_shown*1.5)),7,true)
	if g.in_danger(): write(640,500,"Acid incoming, move",26,Color("b8e04a"),HORIZONTAL_ALIGNMENT_CENTER)

func draw_corners():
	var g=game
	write(40,56,g.objective(),24,BONE)
	write(40,82,g.sector.title,18,MUTED)
	for e in g.enemies:
		if e.kind in Data.BOSSES:
			var shield=g.shielded(e)
			write(640,52,Data.SPECIES[e.kind][0]+(", shielded" if shield else ""),24,BONE,HORIZONTAL_ALIGNMENT_CENTER,STENCIL)
			bar(440,64,400,5,float(e.hp)/e.hp_max,MUTED if shield else BLOOD)
	# Health.
	var weak=g.health<36
	write(40,672,str(g.health),40,BLOOD if weak else BONE)
	bar(104,656,180,8,g.health/100.0,BLOOD if weak else BONE)
	if g.dash_wait>0: bar(104,670,180*(1.0-g.dash_wait/1.2),2,1.0,MUTED)
	# Gun. The number in brightest print is in hand; missing numbers are not found yet.
	var spare="no limit" if g.reserve[g.weapon]<0 else str(g.reserve[g.weapon])
	write(1168,672,"reloading" if g.reload>0 else str(g.ammo[g.weapon]),26 if g.reload>0 else 48,BONE,HORIZONTAL_ALIGNMENT_RIGHT)
	write(1178,672,spare,22,MUTED)
	write(1240,624,Data.GUNS[g.weapon][0].capitalize(),20,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	for n in range(g.owned.size()):
		if g.owned[n]: write(1240-(g.owned.size()-1-n)*20,596,str(n+1),18,BONE if n==g.weapon else Color(MUTED,0.6),HORIZONTAL_ALIGNMENT_RIGHT)
	if g.timer<14 and g.stage==0:
		write(640,690,"W A S D move, right mouse aim, left mouse fire, E use, G knock, Esc all controls",20,MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func draw_crosshair():
	var g=game
	var center=Vector2(640,360)
	var color=BLOOD if g.targeted else BONE
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var gap=(4.0 if g.aim else 9.0)+g.kick*13
		draw_line(center+direction*gap,center+direction*(gap+7),Color(0,0,0,0.6),4)
		draw_line(center+direction*gap,center+direction*(gap+7),color,2)
	# A cross on every hit, bigger and red on a kill.
	if g.hit>0 or g.killed>0:
		var reach=15.0 if g.killed>0 else 9.0
		for corner in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			draw_line(center+corner*6,center+corner*reach,BLOOD if g.killed>0 else BONE,2.5,true)

func draw_markers():
	var g=game
	var target=g.target_pos()
	var can=g.can_use()
	var distance=g.player.position.distance_to(target)
	var task=g.tele_task()
	# The dynamite is only marked once the player is close: finding it is the point.
	var searching=task=="find" and distance>9.0
	var hunting=task=="" and g.panel_no>=g.panels.size() and not g.enemies.is_empty()
	if not searching and (not hunting or distance>4.0):
		diamond(target+Vector3.UP*1.95,BLOOD if hunting else GOLD,"E  use" if can else "%d m" % roundi(distance))
	if g.echo.remaining>0:
		diamond(g.outlets[g.echo.side].position+Vector3.UP*2.5,BONE,"knock in %.1f" % g.echo.remaining)

func diamond(world,color,tag):
	var cam=game.camera
	var p=cam.unproject_position(world)
	if cam.is_position_behind(world): p=Vector2(1224 if cam.to_local(world).x>=0 else 56,350)
	p=p.clamp(Vector2(57,120),Vector2(1223,540))
	var shape=PackedVector2Array([p+Vector2(0,-7),p+Vector2(7,0),p+Vector2(0,7),p+Vector2(-7,0)])
	draw_colored_polygon(shape,Color(color,0.85))
	write(p.x,p.y+28,tag,18,color,HORIZONTAL_ALIGNMENT_CENTER)
