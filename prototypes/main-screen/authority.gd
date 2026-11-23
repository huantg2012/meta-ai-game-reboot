extends "res://pixel_scene.gd"
## One recurring human sprite follows the transfer of authority across ten tableaux.

const COAL := Color("#271b2a")
const SHADE := Color("#402737")
const RUSSET := Color("#814352")
const LACQUER := Color("#a94851")
const SAND := Color("#d8a77b")
const FLAG := Color("#e86a5d")
const GOLD := Color("#ffd294")

const HUMAN_ANCHORS := [
	Vector2(177, 277), Vector2(167, 277), Vector2(119, 277), Vector2(124, 277), Vector2(143, 277),
	Vector2(168, 302), Vector2(194, 303), Vector2(263, 309), Vector2(227, 314), Vector2(320, 319)]
const COMMAND_ANCHORS := [
	Vector2(333, 223),Vector2(326,197),Vector2(323,163),Vector2(325,164),Vector2(375,204),
	Vector2(359,181),Vector2(336,150),Vector2(320,150),Vector2(320,138),Vector2(320,133)]


func paint() -> void:
	_room()
	match rank:
		0: _switchboard()
		1: _switches()
		2: _archive()
		3: _approval()
		4: _shop()
		5: _franchises()
		6: _gate()
		7: _oracle()
		8: _subscription()
		_: _sovereignty()
	_human(HUMAN_ANCHORS[rank], 1.35 if rank <= 1 else 1.0, true)
	_feedback()


func _room() -> void:
	for i in range(68):
		var lightness := sin(i * PI / 68.0) * (1.0 - rank * 0.049)
		rect(0,59+i*4,640,4, COAL.lerp(RUSSET, lightness))
	for i in range(13):
		var x := 20+i*50.0
		rect(x,82,1,204,ink(SAND,0.13))
		rect(x+6,83,4,191,ink(COAL,0.40))
		for notch in range(3):
			rect(x+notch*4,89+notch*3,4,3,ink(SAND,0.13-notch*0.025))
	shape([Vector2(0,59),Vector2(42,59),Vector2(90,291),Vector2(0,306)],ink(COAL,0.58))
	shape([Vector2(598,59),Vector2(640,59),Vector2(640,306),Vector2(550,291)],ink(COAL,0.58))
	for beam in range(5):
		var lx := 12+beam*6
		path([Vector2(lx,62),Vector2(lx+7,112),Vector2(lx+6,177),Vector2(lx+38,272)],ink(SAND,0.11))
		path([Vector2(640-lx,62),Vector2(633-lx,112),Vector2(634-lx,177),Vector2(602-lx,272)],ink(SAND,0.11))
	var anchor: Vector2 = COMMAND_ANCHORS[rank]
	shape([anchor+Vector2(-64,-48),anchor+Vector2(61,-48),Vector2(510,290),Vector2(131,290)],ink(FLAG,0.10+rank*0.014))
	for i in range(80):
		var p := Vector2(seeded(i,31)*640, 63+seeded(i,15)*268)
		dot(p, ink(SAND,0.13),1)
	rect(0,291,640,41,COAL)
	rect(0,291,640,3,ink(SAND,0.35))
	for i in range(13):
		line(Vector2(30+i*45,294),Vector2(10+i*50,329),ink(RUSSET,0.67))


func _human(p: Vector2, s: float, active: bool = false) -> void:
	rect(p.x-8*s,p.y-1,17*s,3,ink(COAL,0.54))
	rect(p.x-3*s,p.y-24*s,7*s,7*s, GOLD if active else SAND.darkened(0.08))
	rect(p.x-4*s,p.y-15*s,9*s,10*s,GOLD.darkened(0.36) if active else RUSSET)
	rect(p.x-3*s,p.y-5*s,2*s,5*s,SAND)
	rect(p.x+3*s,p.y-5*s,2*s,5*s,SAND)
	if active:
		rect(p.x+5*s,p.y-14*s,6*s,3*s,GOLD)
		dot(p+Vector2(4,-22)*s,COAL,1)


func _bureau(p: Vector2, w: float, h: float, active: bool = true) -> void:
	rect(p.x-w/2-3,p.y-h-4,w+6,h+9,COAL)
	rect(p.x-w/2,p.y-h,w,h,RUSSET if active else SHADE)
	rect(p.x-w/2,p.y-h,w,2,SAND if active else RUSSET)
	rect(p.x+w/2-4,p.y-h+2,4,h-2,RUSSET.darkened(0.36))
	for corner in [-1,1]:
		dot(p+Vector2(corner*(w*0.5-4),-h+3),ink(SAND,0.57),1)
	rect(p.x-w/2+4,p.y-h+5,w-8,h*0.46,COAL)
	var c := GOLD if active else RUSSET
	for i in range(3):
		rect(p.x-w*0.28+i*w*0.22,p.y-h*0.69,w*0.13,2,c)
	rect(p.x-w*0.22,p.y+5,w*0.44,maxf(4,h*0.21),SHADE)


func _table(x: float, y: float, w: float, h: float = 18) -> void:
	rect(x-4,y-2,w+8,4,SAND)
	rect(x,y+2,w,h,RUSSET)
	rect(x+5,y+4,w-10,h-3,SHADE)
	rect(x+6,y+h,4,17,COAL)
	rect(x+w-10,y+h,4,17,COAL)


func _record(p: Vector2, stamped: bool, scale: float = 1) -> void:
	rect(p.x+2,p.y+2,12*scale,15*scale,ink(COAL,0.57))
	rect(p.x,p.y,12*scale,15*scale,GOLD.darkened(0.13))
	for i in range(3):
		rect(p.x+2*scale,p.y+(3+2*i)*scale,7*scale,1,RUSSET)
	if stamped:
		circle(p+Vector2(7,9)*scale,3.1*scale,LACQUER,false)
		rect(p.x+6*scale,p.y+8*scale,3*scale,2*scale,FLAG)


func _switchboard() -> void:
	_table(184,254,250)
	_bureau(Vector2(333,247),107,50)
	rect(186,236,55,13,SAND)
	for i in range(9):
		dot(Vector2(192+i*5,240),SHADE,2)
	var circuit: Array[Vector2] = [Vector2(198,242),Vector2(255,242),Vector2(274,217),Vector2(333,217)]
	path(circuit,ink(GOLD,0.6),2)
	travel(circuit,3,GOLD)
	for i in range(6):
		_record(Vector2(449+i*12,263+3*(i%2)),i<roundi(volume("humans",2.5)*6))


func _switches() -> void:
	_table(188,248,330)
	for i in range(7):
		var x := 213+i*45
		_bureau(Vector2(x,246-4*(i%3)),33,31,i<5+volume("humans",4)*2)
	var route: Array[Vector2] = [Vector2(208,216),Vector2(208,180),Vector2(345,170),Vector2(506,197),Vector2(506,215)]
	path(route,ink(GOLD,0.49),2)
	travel(route,5,GOLD)
	_record(Vector2(121,232),false,1.5)


func _archive() -> void:
	for i in range(7):
		var x := 161+i*61.0
		rect(x,115,52,133,SHADE)
		rect(x,115,52,3,SAND.darkened(0.36))
		for row in range(4):
			for col in range(4):
				rect(x+6+col*11,127+row*28,8,20,RUSSET.darkened(seeded(row*4+col,i)*0.4))
				dot(Vector2(x+9+col*11,138+row*28),SAND,1)
	_table(256,249,191)
	_bureau(Vector2(323,246),69,41)
	path([Vector2(148,264),Vector2(200,264),Vector2(217,233),Vector2(286,233)],GOLD,2)
	_record(Vector2(180,235),false,1.4)


func _approval() -> void:
	for i in range(4):
		var x := 172+i*107
		rect(x,130,68,115,COAL)
		rect(x+3,133,62,110,SHADE if i==1 else COAL)
		path([Vector2(x,245),Vector2(x,130),Vector2(x+68,130),Vector2(x+68,245)], RUSSET if i!=1 else GOLD,3)
		_record(Vector2(x+22,159),i==1,1.65)
		var signs: Array[Vector2] = [Vector2(x+34,243),Vector2(x+34,265),Vector2(195,276),Vector2(150,276)]
		path(signs,ink(FLAG if i!=1 else GOLD,0.29 if i!=1 else 0.83),2)
		if i==1:
			travel(signs,5,GOLD,0.66)
	_table(163,250,51)


func _shop() -> void:
	_table(242,240,298)
	for i in range(3):
		var active := agents()>0
		_bureau(Vector2(280+i*104,239),51,53,active)
		var route: Array[Vector2] = [Vector2(273+i*100,187),Vector2(292+i*100,153),Vector2(329+i*100,153)]
		path(route,ink(FLAG,0.44))
		if active:
			travel(route,3,FLAG)
	_table(117,259,61,12)
	rect(139,238,19,6,SAND)


func _franchises() -> void:
	for tier in range(3):
		var n := 2+tier*2
		var y := 167+tier*55.0
		rect(261-tier*65,y+7,118+tier*130,4,RUSSET)
		for i in range(n):
			var x := 320 + (i-(n-1)*0.5)*63
			var active := tier <= agents()
			_bureau(Vector2(x,y),43,30,active)
			if tier:
				var parent := (i/2.0 - (n-2-1)*0.5)*46+320
				var leads: Array[Vector2] = [Vector2(parent,y-49),Vector2(parent,y-38),Vector2(x,y-34)]
				path(leads,ink(GOLD,0.53 if active else 0.13))
				if active:
					travel(leads,2,GOLD,0.43)
	for i in range(3):
		_human(Vector2(99+i*23,301),0.82)


func _gate() -> void:
	shape([Vector2(187,296),Vector2(233,114),Vector2(287,94),Vector2(385,94),Vector2(426,114),Vector2(488,296)],COAL)
	for cap in range(5):
		rect(225-cap*10,114+cap*11,207+cap*20,9,SHADE.lerp(RUSSET,0.5-cap*0.06))
	for i in range(5):
		var x := 224+i*53
		rect(x,164,29,126,RUSSET)
		rect(x+4,171,20,119,SHADE)
		rect(x+4,267,20,5,FLAG if i!=2 else GOLD)
	_bureau(Vector2(336,160),84,45)
	_table(196,282,43,9)
	_record(Vector2(211,263),false)


func _oracle() -> void:
	shape([Vector2(157,89),Vector2(482,89),Vector2(381,283),Vector2(263,283)],COAL)
	for i in range(9):
		var water := 108+i*20.0
		var inset := i*10
		var rim: Array[Vector2] = [Vector2(156+inset,water),Vector2(483-inset,water),Vector2(468-inset,water+14),Vector2(171+inset,water+14),Vector2(156+inset,water)]
		shape(rim,SHADE.lerp(RUSSET,0.30+i*0.057))
		path(rim,ink(SAND,0.47),1)
	for i in range(12):
		var x := 231+(i%6)*31
		var p := Vector2(x,111+floori(i/6.0)*31)
		_record(p,i<3+floori(volume("humans")*9))
		travel([p,Vector2(x,191),Vector2(320,273)],2,ink(GOLD,0.68),0.60)
	_bureau(Vector2(320,296),51,27)
	_record(Vector2(280,282),false)


func _subscription() -> void:
	circle(Vector2(321,176),100,SHADE)
	circle(Vector2(321,176),95,RUSSET,false,2)
	ellipse(Vector2(321,177),176,65,-0.31,ink(FLAG,0.7),3)
	ellipse(Vector2(321,177),162,69,0.33,ink(FLAG,0.7),2)
	for i in range(18):
		var a := TAU*i/18.0
		var p := Vector2(321,177)+Vector2(cos(a)*136,sin(a)*79)
		_bureau(p,22,18,i%4!=0)
	_bureau(Vector2(321,208),113,79)
	for i in range(5):
		_table(241-i*14,242+i*10,162+i*28,5)
	_record(Vector2(244,280),false)


func _sovereignty() -> void:
	for i in range(14):
		var x := 224-i*14.0
		rect(x,132+i*12,640-x*2,7,SHADE.lerp(FLAG,0.41-i*0.025))
	rect(159,78,322,116,COAL)
	rect(165,81,310,106,RUSSET)
	rect(175,88,290,92,COAL)
	var p := Vector2(320,134)
	shape([p+Vector2(-97,0),p+Vector2(-45,-37),p+Vector2(49,-37),p+Vector2(97,0),p+Vector2(51,37),p+Vector2(-47,37)],SAND)
	circle(p,33,RUSSET)
	circle(p,21,COAL)
	light(p+Vector2(9,-11),GOLD,6)
	for i in range(5):
		var x := 103+i*108.0
		var lane: Array[Vector2] = [Vector2(320,170),Vector2(x,245),Vector2(x,297),Vector2(320,303)]
		path(lane,ink(FLAG,0.63 if i<agents() else 0.15),2)
		if i<agents():
			travel(lane,4,GOLD,0.35+i*0.04)
	_record(Vector2(340,296),true,1.3)
	draw_service_lights(Vector2(275,187),Vector2(8,0),FLAG)


func _feedback() -> void:
	if effect == -1 or pulse(1.5) <= 0:
		return
	var p: Vector2 = COMMAND_ANCHORS[rank]
	var human: Vector2 = HUMAN_ANCHORS[rank]
	if effect == 0:
		var w := 36+age*114
		rect(p.x-w, p.y+40, w*2,5,ink(GOLD,pulse()))
		rect(p.x-w-8,p.y+22,4,27,ink(FLAG,pulse()))
	elif effect == 1:
		for i in range(6):
			var start := p+Vector2((i-2.5)*26,-37+(i%2)*14)
			_record(start.lerp(human+Vector2(14,-24),fposmod(age*0.8+i*0.13,1)),true)
	elif effect == 2:
		travel([human+Vector2(0,-20),p+Vector2(0,32),p],6,GOLD,0.67)
	elif effect == 3:
		var mark := p+Vector2(60, maxf(0,36-age*90))
		circle(mark,26,ink(FLAG,pulse()),false,4)
		path([mark+Vector2(-14,2),mark+Vector2(-3,12),mark+Vector2(15,-10)],ink(GOLD,pulse()),3)
