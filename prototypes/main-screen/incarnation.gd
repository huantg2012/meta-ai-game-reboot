extends "res://pixel_scene.gd"
## Model performances without geographic scale. The apparent body is a visual metaphor.

const BLACK := Color("#11121e")
const VELVET := Color("#242139")
const FRAME := Color("#433752")
const SHELL := Color("#696070")
const EDGE := Color("#a89a9e")
const WARM := Color("#c68676")
const BONE := Color("#ecd1b4")
const CORE := Vector2(320, 193)


func paint() -> void:
	for y in range(68):
		rect(0, 59 + y * 4, 640, 4, BLACK.lerp(VELVET, sin(y * PI / 68) * 0.74))
	for i in range(78):
		dot(Vector2(65+seeded(i+4,2)*510,74+seeded(i+4,4)*246), ink(BONE, 0.17),1)
	for i in range(9):
		ellipse(Vector2(320, 289), 56 + i * 19, 9 + i * 2, 0, ink(WARM, 0.10 + i * 0.019))
	for rail in range(5):
		var level := 274+rail*13
		line(Vector2(8+rail*11,level),Vector2(140+rail*6,level),ink(SHELL,0.26),2)
		line(Vector2(503-rail*6,level),Vector2(630-rail*11,level),ink(SHELL,0.26),2)
	match rank:
		0: _echo()
		1: _hermes()
		2: _argus()
		3: _prometheus()
		4: _talos()
		5: _hydra()
		6: _themis()
		7: _mimir()
		8: _atlas()
		_: _aleph()
	draw_service_lights(Vector2(269,317),Vector2(9,0),LILAC)
	_feedback()


func _case(p: Vector2, w: float, h: float, color: Color = SHELL) -> void:
	var pts: Array[Vector2] = [p+Vector2(-w,-h+8),p+Vector2(-w+12,-h),p+Vector2(w-11,-h),
		p+Vector2(w,-h+10),p+Vector2(w,h-10),p+Vector2(w-12,h),p+Vector2(-w+10,h),p+Vector2(-w,h-8)]
	shape(pts, color.darkened(0.34))
	path([pts[0],pts[1],pts[2],pts[3]],color.lightened(0.22),2)
	path([pts[0],pts[7],pts[6],pts[5],pts[4],pts[3]],color.darkened(0.47),2)
	rect(p.x-w+7,p.y-h+10,w*2-14,h*2-20,BLACK)
	for edge_y in range(8, mini(28, int(h)), 4):
		rect(p.x-w+3,p.y-h+edge_y,4,1,color.lightened(0.30))
		rect(p.x+w-7,p.y+h-edge_y,4,1,color.darkened(0.42))
	for i in range(3):
		rect(p.x+w-10,p.y-h+13+i*6,3,3,ink(BONE,0.38))


func _eye(p: Vector2, w: float, color: Color, aperture: float = 1.0) -> void:
	var h := w * 0.43
	var pts: Array[Vector2] = [p+Vector2(-w,0),p+Vector2(-w*0.63,-h),p+Vector2(w*0.56,-h),p+Vector2(w,0),
		p+Vector2(w*0.53,h),p+Vector2(-w*0.58,h)]
	shape(pts, FRAME)
	path([pts[0],pts[1],pts[2],pts[3]],EDGE,2)
	path([pts[0],pts[5],pts[4],pts[3]],WARM.darkened(0.42),2)
	var inside: Array[Vector2] = [p+Vector2(-w*0.87,0),p+Vector2(-w*0.57,-h*0.57),p+Vector2(w*0.48,-h*0.57),
		p+Vector2(w*0.87,0),p+Vector2(w*0.5,h*0.52),p+Vector2(-w*0.54,h*0.52)]
	shape(inside, BLACK)
	circle(p, maxf(2, h*0.56), ink(color,0.67))
	rect(p.x-maxf(1,w*0.09*aperture),p.y-h*0.49,maxf(2,w*0.18*aperture),h*0.94,BLACK)
	light(p+Vector2(2,-h*0.42),color,2)


func _echo() -> void:
	_case(CORE, 88, 48)
	for row in range(15):
		rect(245,157+row*5,146,1, ink(CYAN,0.07))
	var waveform: Array[Vector2] = []
	for i in range(27):
		var y := 194 + sin(clock * 5 + i * 0.85) * (2 + absf(sin(i*0.15)) * 13)
		waveform.append(Vector2(255 + i * 5, y))
	path(waveform, ink(CYAN, 0.58), 2)
	travel(waveform, 3, CYAN, 0.49)
	rect(335,209,13,3, ink(AMBER,0.75+sin(clock*5)*0.25))
	path([Vector2(314,241),Vector2(314,257),Vector2(305,268),Vector2(262,276)], FRAME, 4)


func _hermes() -> void:
	for side in [-1,1]:
		for segment in range(5):
			var x: float = 320 + side * (38 + segment * 25)
			var y := 184 - segment * 12
			var blade: Array[Vector2] = [Vector2(x,y-28),Vector2(x+side*51,y-46),Vector2(x+side*37,y+24),Vector2(x,y+37)]
			shape(blade,SHELL.lerp(WARM,segment*0.09))
			path([blade[0],blade[1],blade[2]],EDGE,2)
			travel([blade[2],blade[0]],2,CYAN if side < 0 else AMBER,0.76)
	_case(CORE,41,63)
	_eye(CORE,34,CYAN)
	line(Vector2(320,211),Vector2(320,243),EDGE,2)


func _argus() -> void:
	_case(CORE,92,74)
	_eye(CORE,56,CYAN)
	for idx in range(10):
		var a := TAU * idx / 10
		var eye_p := CORE+Vector2(138*cos(a),86*sin(a))
		line(CORE,eye_p,ink(EDGE,0.21),2)
		_eye(eye_p,22+((idx*5)%8),AMBER if idx%3==0 else CYAN)
		if idx < 3 + roundi(volume("humans",7)*7):
			travel([eye_p,CORE],2,ink(CYAN,0.7),0.59+idx*0.02)


func _prometheus() -> void:
	var furnace := Vector2(318,207)
	_case(furnace, 74, 83, WARM.darkened(0.14))
	for i in range(5):
		var w := 47 - i * 8.0
		var offset := sin(clock * 2 + i) * 8
		var stream: Array[Vector2] = [furnace+Vector2(-w,45-i*3),furnace+Vector2(-w*0.75,-1-i*3),
			furnace+Vector2(offset,-62+i*9),furnace+Vector2(w*0.85,-18+i*7),furnace+Vector2(w,44-i*3)]
		shape(stream,[Color("#743c57"),WARM,Color("#fcab6e"),AMBER,BONE][i])
	for idx in range(5):
		var bends: Array[Vector2] = [Vector2(135,255),Vector2(227,251-idx*22),Vector2(243,251-idx*21)]
		path(bends,ink(AMBER,0.22 if idx!=2 else 0.74),2)
		if idx==2:
			travel(bends,4,AMBER)
	path([Vector2(393,207),Vector2(418,207),Vector2(468,162),Vector2(541,162)],AMBER,2)


func _talos() -> void:
	var armor := Color("#a26663")
	for side in [-1,1]:
		var foot := Vector2(320+side*65,292)
		path([Vector2(320+side*29,224),Vector2(320+side*57,253),foot],FRAME,19)
		rect(foot.x-20,foot.y-3,43,12,WARM.darkened(0.31))
		var arm: Array[Vector2] = [Vector2(320+side*62,170),Vector2(320+side*98,206),Vector2(320+side*111,247)]
		path(arm, armor.darkened(0.40), 23)
		path(arm, armor, 13)
		light(arm[-1], CYAN if agents() else WARM, 4)
	_case(Vector2(320,191),73,43,armor)
	_case(Vector2(320,133),28,27,armor)
	_eye(Vector2(320,132),22,AMBER)
	for n in range(7):
		rect(282+n*11,185,5,13,ink(AMBER,0.25+n*0.06))


func _hydra() -> void:
	_case(Vector2(320,258),124,45,WARM.darkened(0.2))
	for head in range(5):
		var anchor := Vector2(98+head*111,174-abs(head-2)*-11.0)
		anchor.y -= 35 if head == 2 else 0
		var stem: Array[Vector2] = [Vector2(320+(head-2)*29,258),Vector2(320+(head-2)*82,226),
			Vector2(anchor.x,205),anchor]
		path(stem,FRAME,22)
		path(stem,SHELL,13)
		path(stem,EDGE,2)
		var active := head == 2 or (agents() >= 1 and head in [1,3]) or agents() >= 2
		_eye(anchor,40, LILAC if active else EDGE,0.56)
		if active:
			travel(stem,3,LILAC,0.42+head*0.06)
	_eye(Vector2(320,251),44,AMBER)


func _themis() -> void:
	var p := Vector2(320, 185)
	shape([p+Vector2(-55,113),p+Vector2(-100,45),p+Vector2(-41,-72),p+Vector2(0,-98),p+Vector2(39,-72),
		p+Vector2(100,45),p+Vector2(55,113)], FRAME)
	_case(p,46,90,EDGE)
	for sign in [-1,1]:
		var pivot := p+Vector2(sign*128,-20+sign*5)
		path([p+Vector2(0,-33),pivot,pivot+Vector2(-43,65),pivot+Vector2(43,65),pivot], BONE,2)
		path([pivot+Vector2(-43,65),pivot+Vector2(-22,77),pivot+Vector2(22,77),pivot+Vector2(43,65)],WARM,4)
		line(pivot+Vector2(0,79),pivot+Vector2(0,101),ink(CYAN,0.6),4)
	_eye(p+Vector2(0,-34),34,CYAN)
	rect(315,177,10,64,CYAN.darkened(0.26))


func _mimir() -> void:
	for i in range(3):
		ellipse(Vector2(320,151+i*4),148-i*3,41-i*2,-0.07,ink(WARM,0.56-i*0.14),4)
	for i in range(12):
		var step := 12.0*i
		var c := Vector2(320,153+step)
		ellipse(c,139-i*8,37-i*1.9,-0.07,FRAME.lightened(i*0.035),5)
		ellipse(c+Vector2(0,-2),139-i*8,37-i*1.9,-0.07,ink(BONE,0.31+i*0.021),1)
	for side in [-1,1]:
		line(Vector2(320+side*111,130),Vector2(320+side*54,276),ink(CYAN,0.45),2)
		travel([Vector2(320+side*111,130),Vector2(320+side*54,276)],7,CYAN,0.75)
	_eye(Vector2(320,285),37,AMBER)


func _atlas() -> void:
	var p := Vector2(320,163)
	for sign in [-1,1]:
		var brace: Array[Vector2] = [Vector2(320,301),Vector2(320+sign*93,278),Vector2(320+sign*114,212),Vector2(320+sign*65,139)]
		path(brace,FRAME,26)
		path(brace,WARM.darkened(0.25),13)
		path(brace,BONE,2)
		travel(brace,5,AMBER,0.45)
	circle(p,81,FRAME)
	circle(p,76,Color("#303c58"))
	for i in range(8):
		ellipse(p,73,10+8*i, -0.22, ink(CYAN,0.34+i*0.03),1)
	for i in range(19):
		var v := Vector2((seeded(i,8)-0.5)*115,(seeded(i,2)-0.5)*118)
		if v.length() < 70 and i < 5+volume("humans")*18:
			light(p+v,CYAN if i%3 else AMBER,3)
	_eye(Vector2(320,270),38,AMBER)


func _aleph() -> void:
	var p := Vector2(320,195)
	for i in range(13):
		var r := 181-i*12.5
		var pts: Array[Vector2] = []
		for corner in range(7):
			var a := corner*TAU/6+float(i)*0.125+clock*0.018
			pts.append(p+Vector2(cos(a)*r,sin(a)*r*0.69))
		shape(pts, BLACK.lerp(WARM,0.15+(i%3)*0.07))
		path(pts, EDGE.lerp(AMBER, float(i)/13), 2 if i%3==0 else 1)
		if i%2==0:
			travel(pts,2,CYAN,0.19+i*0.015)
	_eye(p,35,PAPER)
	light(p,AMBER,5)
	for i in range(agents()):
		var a := i * TAU / 5 + clock * 0.32
		light(p + Vector2(cos(a)*181,sin(a)*131),LILAC,4)
	var echoes: Array[Vector2] = [Vector2(135,159),Vector2(495,159),Vector2(480,242),Vector2(153,243)]
	for i in range(echoes.size()):
		_case(echoes[i],20,14,FRAME)
		var key := echoes[i]
		for sample in range(9):
			dot(key+Vector2(-11+sample*2,roundf(sin(sample*0.7+clock*2+i)*(3+i))),ink(CYAN,0.74),1)


func _feedback() -> void:
	if effect == -1 or pulse(1.5) <= 0:
		return
	var color := signal_color()
	if effect == 0:
		for sign in [-1,1]:
			var x: float = 320+sign*(44+age*117)
			path([Vector2(x,123),Vector2(x+sign*12,143),Vector2(x+sign*12,231),Vector2(x,254)],ink(color,pulse()),4)
	elif effect == 1:
		for i in range(11):
			var a := TAU * i/11
			var p := CORE+Vector2.from_angle(a)*(22+age*144)
			light(p,ink(color,pulse(1.3)),3)
	elif effect == 2:
		travel([Vector2(170,272),Vector2(256,301),Vector2(389,301),Vector2(481,272)],11,color)
	elif effect == 3:
		ellipse(CORE,age*188+19,age*121+11,-0.18,ink(PAPER,pulse(1.5)),3)
		ellipse(CORE,age*144+9,age*64+7,0.18,ink(CYAN,pulse(1.7)),2)
