extends RefCounted
## Four observation distances. Each building is made of opaque clusters on a 400 × 230 plate.

const INK := Color("#17242e")
const DEEP := Color("#233643")
const BLUE := Color("#3c5365")
const SLATE := Color("#536c7a")
const FOG := Color("#819193")
const SKY := Color("#a7aaa0")
const GREY := Color("#a19b84")
const STONE := Color("#c4b799")
const PAPER := Color("#f3e0b7")
const GOLD := Color("#edb361")
const LIT := Color("#ffe4a1")
const MINT := Color("#80cdbc")
const TEAL := Color("#4a898c")
const WOOD := Color("#9c6551")
const RUST := Color("#835445")
const BRICK := Color("#b57b61")
const PLUM := Color("#66576b")
const VIOLET := Color("#b59ac5")
const LEAF := Color("#577367")


static func paint(p, level: int, view: Dictionary, t: float, pulse: float) -> void:
	match level:
		0: _echo(p, view, t, pulse)
		1: _hermes(p, view, t, pulse)
		2: _argus(p, view, t, pulse)
		3: _prometheus(p, view, t, pulse)


static func _face(p, points: Array, color: Color) -> void:
	var vertices: Array = []
	for i in range(0, points.size(), 2):
		vertices.append(Vector2(points[i], points[i + 1]))
	p.poly(vertices, color)


## Front elevation with one consistent up-right axis. Draw a top return and right cheek.
static func _case(p, x: int, y: int, w: int, h: int, d: int, front: Color, top: Color, side: Color) -> void:
	var dy := ceili(d * 0.52)
	_face(p, [x,y,x+d,y-dy,x+w+d,y-dy,x+w,y],top)
	_face(p, [x+w,y,x+w+d,y-dy,x+w+d,y+h-dy,x+w,y+h],side)
	p.rect(x,y,w,h,front)


static func _sky(p, level: int, t: float) -> void:
	var colors := [Color("#526676"),Color("#6d7c84"), Color("#839297"),Color("#a8a49a")]
	var horizon := [Color("#b5a39b"),Color("#c8b49c"), Color("#cbc0a7"),Color("#e2bf97")]
	p.rect(0,0,400,230,colors[level])
	p.rect(0,50,400,180,colors[level].lerp(horizon[level], .32))
	p.rect(0,76,400,154,colors[level].lerp(horizon[level], .70))
	p.rect(0,102,400,128,horizon[level])
	# Long horizontal low clouds group the background into broad values.
	for strip in [[9,39,48],[23,36,18],[119,23,28],[133,22,10],[292,57,48],[301,54,53],[354,52,16]]:
		p.rect(strip[0],strip[1],strip[2],1,colors[level].lerp(horizon[level], .52))
	var distant: Color = colors[level].lerp(horizon[level], .15)
	for i in 25:
		var w := 10 + (i*7 % 15)
		var x := i*18 - 12
		var top := 88 + ((i*29+7) % 27)
		p.rect(x,top,w,43,distant)
		if i % 3 == 0:
			p.rect(x+2,top-5,2,7,distant)
		if i % 4 == 1:
			p.rect(x+5,top+4,3,2,horizon[level])
	# Two crossing birds; the scale changes while the skyline keeps its orientation.
	if level > 0:
		for i in 3:
			var x := 28+i*10+int(t*2)%30
			var y := 26+absi(i-1)*3
			p.line(x,y,x+2,y+1,BLUE)
			p.line(x+2,y+1,x+4,y-1,BLUE)


static func _shadow(p, x: int, y: int, w: int, depth: int) -> void:
	_face(p,[x,y,x+w,y,x+w+depth,y-ceili(depth*.5),x+depth,y-ceili(depth*.5)],INK)


static func _window(p,x: int,y: int,w: int,h: int,lit: bool) -> void:
	p.rect(x-1,y-1,w+2,h+3,INK)
	p.rect(x,y,w,h,SLATE if not lit else WOOD)
	p.rect(x+1,y+1,w-2,h-2,BLUE if not lit else GOLD)
	if lit and w>8:
		p.rect(x+2,y+2,w-4,1,LIT)
		p.rect(x+2,y+3,2,h-5,STONE)
	p.rect(x+w/2,y,1,h,INK)
	p.rect(x-2,y+h,w+4,1,STONE)


static func _brickwork(p, x:int,y:int,w:int,h:int, c:Color) -> void:
	for row in range(0,h,7):
		for col in range(-10,w,15):
			var xx := x+col+(7 if row%2 else 0)
			if xx>x and xx<x+w-5 and (col+row)%3!=0:
				p.rect(xx,y+row,4+(row+col)%3,1,c)


static func _person(p,x:int,foot:int,coat:Color,pose:int,t:float,paid:bool=false) -> void:
	# Taller silhouette with jacket, hairline, bent elbow, trousers and two soles.
	var lean := 1 if pose==1 else 0
	p.rect(x-3,foot-2,8,2,INK)
	p.rect(x-2,foot-6,3,5,BLUE)
	p.rect(x+2,foot-6,2,5,INK)
	p.rect(x-4,foot-12,8,8,INK)
	p.rect(x-3,foot-12,6,6,coat)
	p.rect(x-4,foot-11,2,6,coat.darkened(.16))
	p.rect(x-2,foot-14,4,3,WOOD)
	p.rect(x-3+lean,foot-18,6,5,INK)
	p.rect(x-2+lean,foot-16,5,3,STONE)
	p.rect(x+2+lean,foot-15,2,2,STONE)
	p.rect(x-3+lean,foot-19,5,2,INK)
	if pose == 2:
		p.rect(x-4,foot-20,7,2,RUST)
		p.rect(x-2,foot-22,4,3,RUST)
	if pose == 1 or paid:
		p.rect(x+3,foot-10,4,2,coat)
		p.rect(x+6,foot-12,2,3,STONE)
		p.rect(x+7,foot-14,3,4,MINT if paid else BLUE)
	else:
		var shift := int(sin(t*2.0+x)>0.65)
		p.rect(x+3,foot-11+shift,2,5,coat)


static func _tiny_person(p,x:int,y:int,alt:int=0) -> void:
	p.rect(x,y-5,2,2,STONE)
	p.rect(x-1,y-3,3,3,[WOOD,BLUE,TEAL,PLUM][posmod(alt,4)])
	p.rect(x,y,1,2,INK)


static func _paid_groups(view:Dictionary, places:int) -> int:
	var reachable:=maxf(1,float(view.get("model",{}).get("human_limit",1)))
	var share:=clampf(float(view.get("humans",0))/reachable,0.0,1.0)
	return ceili(places*sqrt(share))


static func _rack(p,x:int,y:int,w:int,h:int,t:float,active:bool=true) -> void:
	_case(p,x,y,w,h,4,DEEP,SLATE,INK)
	p.rect(x+2,y+2,w-4,h-5,INK)
	var rows := maxi(1,(h-6)/5)
	for r in rows:
		var yy:=y+3+r*5
		p.rect(x+3,yy,w-6,3,BLUE)
		p.rect(x+4,yy+1,maxi(2,w/2-2),1,SLATE)
		p.rect(x+w-6,yy+1,2,1,MINT if active and (r+int(t*2))%5!=0 else TEAL)
	p.rect(x+1,y+h-2,3,3,INK)
	p.rect(x+w-4,y+h-2,3,3,INK)


static func _lab(p,x:int,y:int,t:float,running:bool) -> void:
	_case(p,x,y,19,3,4,PLUM,VIOLET,INK)
	p.rect(x+1,y+3,2,8,SLATE)
	p.rect(x+16,y+3,2,8,SLATE)
	p.rect(x+1,y+8,17,2,PLUM)
	p.rect(x,y+11,4,2,INK)
	p.rect(x+15,y+11,4,2,INK)
	p.rect(x+2,y-7,2,7,PLUM)
	p.line(x+3,y-7,x+9,y-11,VIOLET,2)
	p.rect(x+8,y-11,5,2,VIOLET)
	p.rect(x+11,y-9,2,2,INK)
	if running:
		p.rect(x+8,y-5,6,4,PLUM)
		p.rect(x+9,y-5,3,1,LIT if int(t*3)%2==0 else VIOLET)
	else:
		p.rect(x+9,y-2,5,1,VIOLET)


static func _receipt(p,x:int,y:int,t:float,scale:int=1) -> void:
	# A concertina of continuous paper turns over itself at each fold.
	var shift := int(t*3)%5
	_face(p,[x,y,x+10*scale,y,x+7*scale,y+9*scale,x-3*scale,y+9*scale],PAPER)
	_face(p,[x-3*scale,y+9*scale,x+7*scale,y+9*scale,x+13*scale,y+15*scale,x+3*scale,y+15*scale],GOLD)
	_face(p,[x+3*scale,y+15*scale,x+13*scale,y+15*scale,x+9*scale,y+21*scale,x-1*scale,y+21*scale],LIT)
	for mark in 2:
		var yy := (shift+mark*4)%8
		p.rect(x+2*scale-yy/4,y+yy*scale,4*scale,1,WOOD)


static func _operator(p, x:int, y:int, coat:Color, t:float) -> void:
	# Sixteen-pixel head-and-shoulders sprites in the near room; y is the top of the seat.
	p.rect(x-8,y+1,16,3,BLUE)
	p.rect(x-2,y+4,2,7,INK)
	p.line(x-7,y+12,x+5,y+10,INK,2)
	p.rect(x-10,y-12,3,15,SLATE)
	p.rect(x-8,y-4,12,6,INK)
	p.rect(x-6,y-3,11,3,BLUE)
	p.rect(x+4,y-2,4,9,BLUE)
	p.rect(x+4,y+7,8,2,INK)
	_face(p,[x-6,y-17,x-2,y-20,x+3,y-19,x+6,y-14,x+4,y-4,x-6,y-4,x-8,y-9],coat)
	p.rect(x-6,y-15,3,9,coat.darkened(.18))
	p.rect(x-2,y-23,6,5,WOOD)
	p.rect(x-5,y-32,12,11,INK)
	p.rect(x-2,y-29,9,8,Color("#d8a37d"))
	p.rect(x+1,y-28,6,5,Color("#f3c797"))
	p.rect(x+5,y-27,1,1,INK)
	p.rect(x+6,y-26,3,2,STONE)
	p.rect(x-4,y-32,11,4,INK)
	p.rect(x-6,y-31,5,8,RUST)
	p.rect(x-9,y-27,5,6,RUST)
	p.rect(x-7,y-22,3,2,GOLD)
	p.rect(x-2,y-18,5,2,GOLD)
	p.rect(x+1,y-14,4,8,coat.darkened(.1))
	var key_down := int(t*4+x)%4==0
	p.rect(x+3,y-10,9,3,coat)
	p.rect(x+11,y-10+int(key_down),5,2,STONE)


static func _technician(p,x:int,foot:int,t:float) -> void:
	# A standing technician holds a tray at chest height; the front edge enters the open rack.
	_shadow(p,x-6,foot,20,5)
	p.rect(x-4,foot-13,5,12,BLUE)
	p.rect(x+2,foot-14,4,12,DEEP)
	p.rect(x-6,foot-2,8,3,INK)
	p.rect(x+2,foot-3,8,3,INK)
	_face(p,[x-6,foot-32,x+2,foot-33,x+8,foot-27,x+7,foot-13,x-5,foot-12,x-8,foot-21],TEAL)
	p.rect(x-6,foot-29,3,13,BLUE)
	p.rect(x-4,foot-14,12,2,INK)
	p.rect(x+2,foot-15,3,2,STONE)
	p.rect(x+1,foot-34,6,4,WOOD)
	p.rect(x-2,foot-44,11,12,INK)
	p.rect(x,foot-41,9,7,STONE)
	p.rect(x+3,foot-39,7,4,Color("#d4aa85"))
	p.rect(x+4,foot-40,6,2,DEEP)
	p.rect(x+7,foot-40,2,1,PAPER)
	p.rect(x+8,foot-37,3,2,STONE)
	p.rect(x-3,foot-44,12,3,BRICK)
	p.rect(x-2,foot-46,8,3,RUST)
	p.rect(x+4,foot-43,9,2,WOOD)
	var lift:=int(sin(t*2+x)>0.8)
	p.rect(x+8,foot-27-lift,14,4,INK)
	p.rect(x+9,foot-27-lift,11,1,FOG)
	p.rect(x+17,foot-25-lift,3,1,MINT)
	p.rect(x,foot-27,5,8,TEAL.lightened(.12))
	p.rect(x+3,foot-24,10,4,TEAL)
	p.rect(x+10,foot-25-lift,6,3,STONE)


static func _echo(p, view:Dictionary, t:float, pulse:float) -> void:
	_sky(p,0,t)
	# Steel-blue street, apartment seen from slightly above; only two walls survive the cut.
	p.rect(0,173,400,57,BLUE)
	_face(p,[0,198,400,175,400,203,0,225],SLATE)
	p.line(0,223,400,201,FOG,1)
	for i in 20:
		p.rect((i*83)%400,203+(i*7)%23,4+i%7,1,SLATE)
	_case(p,38,146,282,54,43,DEEP,STONE,BLUE)
	p.rect(40,149,279,4,INK)
	# Lower shop holds remain visible after the queue clears.
	p.rect(53,157,53,36,INK)
	for i in 5:
		p.rect(56+i*10,158,7,30,BLUE)
		p.rect(57+i*10,161,2,19,SLATE)
	p.rect(116,152,104,46,WOOD)
	for i in 3:
		_window(p,121+i*31,162,25,25,true)
	p.rect(119,189,97,5,RUST)
	_face(p,[111,153,217,153,225,159,117,159],PAPER)
	for i in 8:
		_face(p,[113+i*13,153,119+i*13,153,125+i*13,159,119+i*13,159],BRICK)
	p.rect(118,159,105,2,INK)
	# The ticket window contains a register and reveals its brass money drawer.
	p.rect(233,155,71,39,INK)
	p.rect(238,160,61,27,WOOD)
	p.rect(240,161,57,19,GOLD)
	p.rect(243,165,6,13,PAPER)
	p.rect(252,161,2,21,INK)
	p.rect(276,165,15,13,DEEP)
	p.rect(278,166,10,5,MINT)
	p.rect(240,180,57,4,INK)
	p.rect(233,186,71,3,STONE)
	var login := mini(4,1+int(float(view.get("humans",0))/22))
	for i in login:
		p.rect(241+i*8,185,5,1,MINT)
	# Back wall, end wall, timber deck and the visible insulation under the saw cut.
	p.rect(81,27,282,93,Color("#bda584"))
	_face(p,[38,50,81,27,81,120,38,146],Color("#8c7d70"))
	_face(p,[38,146,81,120,363,120,320,146],Color("#bf956c"))
	for i in 13:
		p.line(41+i*23,145,83+i*23,121,Color("#a47c5e"))
	p.rect(38,146,282,5,WOOD)
	p.rect(38,150,282,2,STONE)
	for i in 13:
		p.rect(45+i*22,149,4,2,INK)
	p.rect(80,23,285,5,DEEP)
	p.rect(82,28,280,2,PAPER)
	p.line(37,48,81,23,INK,4)
	p.line(39,49,81,26,STONE,2)
	p.rect(83,119,280,3,WOOD)
	_brickwork(p,84,35,269,77,Color("#b39a7c"))
	# Side window receives cooler street light; the single tungsten pendant throws a pool over the model.
	_face(p,[44,63,71,47,71,78,44,94],WOOD)
	_face(p,[46,64,69,51,69,76,46,89],BLUE)
	p.line(57,58,57,82,FOG,2)
	p.line(46,77,69,64,FOG,2)
	p.line(44,94,73,77,STONE,2)
	p.line(118,28,118,44,INK)
	_face(p,[108,52,110,48,115,44,121,44,127,49,129,52],WOOD)
	p.rect(109,52,19,2,LIT)
	p.rect(113,54,11,2,GOLD)
	_face(p,[112,56,126,56,153,110,86,110],Color("#d8b88a"))
	# One-direction light strips from the window carry across the rear wall and floor.
	for sun in 3:
		var sx := 161+sun*14
		_face(p,[sx,94,sx+8,94,sx-16,119,sx-25,119],Color("#ceb38a"))
		_face(p,[sx-25,122,sx-16,122,sx-35,141,sx-49,141],Color("#d1a775"))
	# Tall window with its own planes of sky, blind, sash and light thrown on the plaster.
	p.rect(154,33,66,60,WOOD)
	p.rect(157,36,60,53,INK)
	p.rect(159,38,56,49,SLATE)
	p.rect(160,59,54,26,FOG)
	p.rect(164,66,10,19,BLUE)
	p.rect(177,71,8,14,BLUE)
	p.rect(200,63,14,22,BLUE)
	p.rect(202,68,3,2,GOLD)
	p.rect(183,38,3,49,WOOD)
	p.rect(159,69,55,2,WOOD)
	p.rect(151,89,71,4,PAPER)
	for i in 4:
		p.line(156,36+i*4,215,38+i*4,STONE,2)
	p.line(218,37,218,66,WOOD)
	p.rect(217,65,3,3,WOOD)
	# Exposed conduit, the fuse box and wall-mounted meeting notes.
	p.line(89,38,140,38,RUST)
	p.line(140,38,140,50,RUST)
	p.rect(86,36,6,6,SLATE)
	p.rect(89,38,2,2,MINT)
	p.rect(230,42,21,16,WOOD)
	p.rect(232,44,17,12,PAPER)
	p.rect(234,46,7,2,BRICK)
	p.rect(234,50,12,1,FOG)
	p.rect(240,53,7,1,FOG)
	p.line(258,38,342,38,SLATE,2)
	p.line(342,38,342,86,SLATE,2)
	p.rect(336,54,12,15,BLUE)
	p.rect(339,57,5,6,STONE)
	p.rect(340,58,2,3,BRICK)
	p.rect(257,72,3,36,WOOD)
	p.line(258,109,265,113,WOOD)
	p.rect(232,69,15,18,STONE)
	p.rect(233,68,13,2,BRICK)
	p.rect(235,73,9,2,WOOD)
	for i in 6:
		p.rect(235+i%3*3,78+i/3*3,2,1,FOG)
	# Everything has a place: an empty expansion bay, a live rack and a lab on casters.
	_shadow(p,261,125,71,14)
	var built := int(view.get("racks",0))
	_rack(p,272,73,25,49,t,true)
	if built>0:
		_rack(p,305,78,23,47,t+.6,true)
		if built>1:
			_rack(p,333,85,15,34,t+.2,true)
	else:
		p.line(303,124,326,124,MINT)
		p.line(326,124,334,120,MINT)
		p.rect(301,121,3,4,MINT)
		_case(p,307,105,17,14,7,WOOD,STONE,RUST)
		p.rect(313,105,3,11,PAPER)
		p.rect(309,110,3,3,DEEP)
	# Low couch, upholstery, magazine, tiny ceramic plant.
	_case(p,57,105,38,16,8,TEAL,Color("#73968a"),BLUE)
	p.rect(58,99,35,9,TEAL)
	p.rect(56,107,5,13,BLUE)
	p.rect(90,108,5,14,BLUE)
	p.rect(60,121,3,5,INK)
	p.rect(87,121,3,5,INK)
	p.rect(63,110,15,2,FOG)
	p.rect(81,109,8,2,STONE)
	p.rect(64,74,8,7,RUST)
	p.rect(62,73,12,2,STONE)
	p.line(68,73,65,61,LEAF,2)
	p.line(67,68,59,64,LEAF,2)
	p.line(68,70,75,62,LEAF,2)
	# Hero prop: a heavy double-bevel beige CRT. A blinking two-pixel face sits behind curved glass.
	_shadow(p,90,139,95,15)
	_case(p,87,110,107,5,10,WOOD,PAPER,RUST)
	_face(p,[87,110,95,106,145,106,136,110],LIT)
	p.rect(92,115,5,23,INK)
	p.rect(185,115,4,20,INK)
	_case(p,114,99,39,7,9,GREY,STONE,WOOD)
	_case(p,100,66,50,34,12,STONE,PAPER,GREY)
	p.rect(102,68,46,28,Color("#d9c8a7"))
	p.rect(105,70,38,24,WOOD)
	p.rect(107,71,34,22,INK)
	p.rect(109,73,30,18,Color("#254947"))
	p.rect(111,74,25,2,Color("#36625b"))
	var blink := int(t*3)%14==0
	p.rect(116,80,3,1 if blink else 3,MINT)
	p.rect(129,80,3,1 if blink else 3,MINT)
	p.rect(121,86,7 if int(t*2)%3 else 4,1,MINT)
	if view.get("product_learned",false):
		# Three replies now build up on the live terminal once the trolley signs off.
		for reply in 1+int(t*1.4)%3:
			p.rect(112,85+reply*2,5+reply*3,1,MINT)
	p.rect(144,88,2,2,MINT)
	p.rect(103,97,15,1,WOOD)
	for i in 4:
		p.line(153+i*2,68-i,153+i*2,77-i,WOOD)
	p.rect(120,64,11,3,PAPER)
	p.rect(128,63,5,3,GOLD)
	p.rect(156,107,22,3,SLATE)
	p.rect(158,107,15,1,STONE)
	p.rect(183,104,5,5,BRICK)
	p.rect(188,105,2,2,WOOD)
	# Low desktop fan and a flex that actually reaches the rear machines.
	p.line(156,98,156,105,BLUE)
	p.rect(152,105,8,2,BLUE)
	p.dot(157,94,6,BLUE)
	p.dot(157,94,4,FOG)
	p.line(155,92,159,96,SLATE)
	p.line(159,92,155,96,SLATE)
	p.rect(156,93,2,2,STONE)
	p.line(176,114,175,126,INK)
	p.line(175,126,192,131,INK)
	p.line(192,131,221,126,INK)
	p.line(221,126,252,126,INK)
	p.line(252,126,274,122,INK)
	_case(p,97,112,18,2,5,GREY,PAPER,WOOD)
	for i in 6:
		p.rect(100+i*2,110,1,1,WOOD)
	_operator(p,85,123,BRICK,t)
	_technician(p,253,130,t)
	# Typewriter receipt printer and paper stack; ticket route spans both storeys.
	_case(p,204,119,23,16,6,SLATE,FOG,BLUE)
	p.rect(207,121,17,3,INK)
	_receipt(p,211,123,t,1)
	p.rect(211,145,7,3,WOOD)
	_lab(p,239,131,t,bool(view.get("running",false)))
	var waiting := int(view.get("pending",0))
	if waiting>0:
		for i in mini(4,ceili(float(waiting)/10)):
			_person(p,151-i*13,208+i%2,[PLUM,BRICK,TEAL,BLUE][i],i%3,t)
	else:
		_person(p,166,207,PLUM,1,t,true)
		_person(p,191,202,TEAL,1,t,true)
	_person(p,266,203,BLUE,1,t,true)
	var drawer := clampi(int(log(1.0+float(view.get("cash",0)))),1,11)
	for i in drawer:
		p.rect(246+(i%4)*7,194-(i/4)*2,6,2,GOLD)
	# Parked courier bike, door sill and wet gutter ground the lower floor.
	p.dot(72,201,6,INK)
	p.dot(72,201,4,SLATE)
	p.dot(91,201,6,INK)
	p.dot(91,201,4,SLATE)
	p.line(72,201,78,193,BRICK,2)
	p.line(78,193,83,200,BRICK,2)
	p.line(72,201,83,200,BRICK)
	p.line(83,200,88,190,STONE)
	p.line(88,190,91,201,STONE)
	p.rect(86,189,6,1,INK)
	p.rect(75,191,6,2,INK)
	for gutter in 7:
		p.line(302+gutter*2,199,303+gutter*2,201,INK)
	# Overhead wire, utility cut-off, then one brief glint when a rack lands.
	p.line(0,48,28,57,INK)
	p.line(28,57,44,55,INK)
	p.line(360,49,399,57,INK)
	if pulse>.12 and str(view.get("pulse_kind",""))=="rack":
		var glow := Color(MINT, pulse)
		p.line(304,76,329,76,glow,2)


static func _tenement(p,x:int,y:int,w:int,h:int,rows:int,cols:int,tone:Color,t:float) -> void:
	_case(p,x,y,w,h,9,tone,tone.lightened(.22),tone.darkened(.27))
	p.rect(x-2,y-1,w+4,3,INK)
	p.rect(x,y+2,w,1,STONE)
	var floor_h := (h-6)/rows
	var gap := w/cols
	for row in rows:
		var yy:=y+6+row*floor_h
		p.rect(x,yy+floor_h-4,w,2,tone.darkened(.25))
		for col in cols:
			var xx:=x+col*gap+3
			_window(p,xx,yy,maxi(3,gap-6),maxi(4,floor_h-9),posmod(row+col*3+x,5)<3)
			if gap>=18 and (row+col)%3==0:
				p.rect(xx+1,yy+floor_h-12,4,3,INK)
				p.rect(xx+2,yy+floor_h-14,2,3,INK)
	if w>=32:
		p.rect(x+w-4,y+5,2,h-4,tone.darkened(.45))
		p.rect(x+w-4,y+13,3,1,STONE)
		p.rect(x+3,y-8,8,7,tone.darkened(.30))
		p.rect(x+2,y-9,10,2,INK)
		if int(t)%5 == 0:
			p.rect(x+6,y-12,3,1,FOG)


static func _street(p) -> void:
	p.rect(0,177,400,53,BLUE)
	_face(p,[0,188,400,171,400,187,0,203],FOG)
	p.line(0,203,399,187,INK,2)
	p.line(0,204,399,188,STONE)
	for i in 9:
		var x := i*53-5
		p.line(x,218-i*2,x+12,217-i*2,GREY)
	for i in 11:
		p.rect(i*39%400,223-(i*13)%22,6,1,SLATE)


static func _ticker(p,x:int,y:int,w:int,t:float,revenue:float) -> void:
	_case(p,x,y,w,9,4,RUST,STONE,INK)
	p.rect(x+2,y+2,w-4,4,INK)
	var count := clampi(int(log(1.0+maxf(0.0,revenue))*.65),2,10)
	for i in count:
		var pos := int(t*9+i*w/count)%maxi(1,w-8)
		p.rect(x+2+pos,y+3,2,2,LIT)


static func _ledger(p,x:int,y:int,cash:float) -> void:
	# Sealed packets rest in the dark cashier's pigeonhole; white top edges denote accumulated stock.
	_case(p,x,y,16,10,3,WOOD,STONE,RUST)
	p.rect(x+2,y+1,12,7,INK)
	var packets:=clampi(ceili(log(1.0+cash)*.32),1,6)
	for i in packets:
		p.rect(x+3+(i%2)*5,y+6-(i/2)*2,4,1,LIT)
		p.rect(x+3+(i%2)*5,y+7-(i/2)*2,4,1,GOLD)


static func _hermes(p,view:Dictionary,t:float,pulse:float) -> void:
	_sky(p,1,t)
	_street(p)
	_tenement(p,-9,104,39,86,3,3,SLATE,t)
	_tenement(p,291,106,54,71,3,4,SLATE,t)
	_tenement(p,349,91,43,86,4,3,BLUE,t)
	# A single cross-section: old room, messenger exchange and annex share the same stair.
	_case(p,51,49,223,136,22,Color("#a67660"),STONE,WOOD)
	p.rect(48,49,229,5,INK)
	p.rect(50,54,224,2,PAPER)
	_brickwork(p,55,60,215,114,RUST)
	for r in 3:
		var yy:=65+r*34
		p.rect(53,yy+24,219,4,WOOD)
		p.rect(53,yy+24,219,1,STONE)
		for c in 2:
			_window(p,64+c*20,yy,13,19,(r+c)%3!=0)
		_window(p,249,yy,15,19,r!=0)
	for col in 4:
		var xx := 111+col*33
		_window(p,xx,65,24,19,true)
		_window(p,xx,99,24,19,true)
		_window(p,xx,133,24,19,col!=3)
	# Sunlit stone lintels, rainwater standpipe and a fire stair give this brick wall real depth.
	p.rect(54,61,3,116,STONE)
	p.rect(266,60,2,105,BLUE)
	for i in 8:
		p.rect(265,68+i*12,4,2,INK)
	for floor_index in 2:
		var sy:=92+floor_index*34
		p.line(225,sy+27,243,sy+8,INK,2)
		p.line(225,sy+21,242,sy+3,BLUE)
		for rung in 5:
			p.rect(225+rung*4,sy+25-rung*4,6,1,STONE)
		p.rect(240,sy+6,13,2,INK)
		p.rect(251,sy,1,6,INK)
	p.rect(66,164,41,19,INK)
	p.rect(68,166,15,15,BLUE)
	p.rect(85,166,19,15,WOOD)
	p.rect(87,168,15,8,GOLD)
	_face(p,[61,158,104,158,111,163,65,163],STONE)
	for i in 4:
		_face(p,[63+i*10,158,68+i*10,158,72+i*10,163,67+i*10,163],TEAL)
	p.rect(63,163,48,2,INK)
	# A winged, brass pneumatic receiver crowns the house. Its profile reads against clear sky.
	_case(p,131,42,72,8,7,WOOD,STONE,RUST)
	_face(p,[153,40,137,36,125,21,139,26,153,29,165,38],RUST)
	_face(p,[155,38,142,32,129,23,140,25,156,29,166,35],GOLD)
	_face(p,[179,36,189,24,211,10,204,27,196,35,184,41],RUST)
	_face(p,[176,34,187,24,209,11,199,26,189,32,180,38],GOLD)
	p.line(189,29,200,20,LIT)
	p.line(145,29,153,32,LIT)
	p.rect(159,25,24,16,INK)
	p.rect(162,26,18,12,WOOD)
	p.rect(165,27,13,7,GOLD)
	p.rect(162,38,21,3,STONE)
	# Messages physically travel on the front of the switchboard.
	p.rect(101,69,4,84,INK)
	p.rect(103,68,36,2,INK)
	p.rect(103,149,62,2,INK)
	p.rect(103,70,1,78,STONE)
	var yy:=70+int(t*13)%79
	p.rect(99,yy,8,4,PAPER)
	p.rect(100,yy+4,6,1,WOOD)
	p.rect(137,66,6,5,TEAL)
	if int(t*2)%5<2:
		p.rect(139,67,3,2,MINT)
	# Rooftop plant and little switches grow when capacity is bought.
	var racks:=int(view.get("racks",0))
	for i in mini(4,1+racks):
		_rack(p,231-i*14,40,11,11,t+i)
	# Progress stays at this glass room while subscribers downstairs keep using the exchange.
	p.rect(174,100,29,18,INK)
	p.rect(177,102,22,13,PLUM)
	p.rect(180,104,2,9,VIOLET)
	p.rect(182,105,10,2,VIOLET)
	p.rect(189,107,2,3,VIOLET)
	if view.get("running",false):
		p.rect(185,110,7,3,VIOLET if int(t*3)%3 else LIT)
	_ticker(p,134,165,47,t,float(view.get("revenue",0)))
	_receipt(p,172,169,t)
	_ledger(p,190,170,float(view.get("cash",0)))
	for i in _paid_groups(view,6):
		_tiny_person(p,89+i*17,192-i%2,i)
	if int(view.get("pending",0))>0:
		for i in 3: _tiny_person(p,212+i*5,191,i)
	# Streetlamp and slumped telephone wire frame the elevation.
	p.rect(33,99,3,96,INK)
	p.rect(25,99,20,3,INK)
	p.rect(26,102,6,3,GOLD)
	p.line(35,102,64,110,INK)
	p.line(64,110,99,103,INK)
	if pulse>.1 and view.get("pulse_kind","")=="research":
		p.rect(177,100,23,1,Color(VIOLET,pulse))


static func _dome(p,x:int,y:int,rx:int,ry:int,wall:Color,lit:Color) -> void:
	_face(p,[x-rx,y,x-rx+2,y-ry/3,x-rx/2,y-ry+3,x-3,y-ry,x+4,y-ry,x+rx/2,y-ry+3,x+rx-2,y-ry/3,x+rx,y],wall)
	_face(p,[x-rx+4,y-2,x-rx+6,y-ry/3,x-rx/2,y-ry+5,x-4,y-ry+2,x+1,y-ry+2,x-rx/4,y-ry+6,x-rx/2,y-ry/3,x-rx/2,y-2],lit)
	p.rect(x-rx-2,y,rx*2+4,3,INK)
	p.rect(x-rx-1,y,rx*2+2,1,STONE)


static func _eye(p,x:int,y:int,s:int,t:float) -> void:
	_face(p,[x-s,y,x-s/2,y-s/2,x+s/2,y-s/2,x+s,y,x+s/2,y+s/2,x-s/2,y+s/2],INK)
	_face(p,[x-s+2,y,x-s/2,y-s/2+2,x+s/2,y-s/2+2,x+s-2,y,x+s/2,y+s/2-2,x-s/2,y+s/2-2],PAPER)
	var shift:=roundi(sin(t*.7+x*.02)*s*.23)
	p.dot(x+shift,y,maxi(1,s/4),TEAL)
	p.rect(x+shift-1,y-1,2,3,INK)


static func _argus(p,view:Dictionary,t:float,pulse:float) -> void:
	_sky(p,2,t)
	_street(p)
	for block in [[-9,107,41,74,3,4],[32,116,31,64,3,3],[251,85,49,89,4,4],[307,111,38,61,3,3],[348,96,43,73,3,4]]:
		_tenement(p,block[0],block[1],block[2],block[3],block[4],block[5],SLATE,t)
	# A civic library's three observatory lanterns share an old arcade.
	_case(p,65,107,174,65,16,Color("#ad8e71"),STONE,WOOD)
	_case(p,83,73,58,39,12,Color("#9d7965"),STONE,RUST)
	_case(p,150,61,65,48,13,Color("#ba9676"),STONE,WOOD)
	_dome(p,116,73,33,26,TEAL,FOG)
	_dome(p,187,61,37,35,TEAL,FOG)
	_dome(p,232,105,16,18,TEAL,FOG)
	p.rect(185,19,2,8,INK)
	p.rect(181,19,9,2,STONE)
	_eye(p,106,66,10,t)
	_eye(p,180,51,13,t+.9)
	_eye(p,230,99,7,t+1.4)
	# Long continuous archive stacks remain recognizable when the eyes refocus.
	for i in 9:
		var x:=72+i*18
		_face(p,[x,141,x,126,x+3,120,x+10,120,x+14,126,x+14,141],INK)
		p.rect(x+2,128,10,11,WOOD)
		for j in 3:
			p.rect(x+3+j*3,128+j%2,2,8,[PAPER,STONE,BRICK][(i+j)%3])
		p.rect(x+1,140,13,3,STONE)
		p.rect(x+1,147,4,20,WOOD)
	p.rect(63,111,177,3,PAPER)
	for i in 3:
		_window(p,87+i*16,83,11,17,true)
		_window(p,156+i*18,73,12,24,true)
	# Loading apron with photo/caption matching and a research light table.
	_case(p,154,150,42,16,6,RUST,STONE,WOOD)
	p.rect(160,152,12,10,PAPER)
	p.rect(162,154,8,5,SLATE)
	p.rect(175,152,13,10,PAPER)
	p.rect(177,155,8,1,WOOD)
	p.rect(177,158,5,1,WOOD)
	_lab(p,204,160,t,bool(view.get("running",false)))
	for i in mini(5,2+int(view.get("racks",0))):
		_rack(p,248+i*13,152,11,15,t+i)
	_ticker(p,87,156,34,t,float(view.get("revenue",0)))
	_ledger(p,126,156,float(view.get("cash",0)))
	for i in _paid_groups(view,8): _tiny_person(p,67+i*21,178+(i%3),i)
	if int(view.get("pending",0))>0:
		for i in 4: _tiny_person(p,216+i*4,181,i)
	# Wider foreground: multiple city blocks, a tram rail, wires and canopies.
	p.line(0,219,399,193,DEEP,2)
	p.line(0,223,399,197,STONE,1)
	for pole in [32,290]:
		p.rect(pole,145,2,56,DEEP)
		p.rect(pole-5,145,12,2,DEEP)
	p.line(0,151,80,155,DEEP)
	p.line(80,155,180,147,DEEP)
	p.line(180,147,290,145,DEEP)
	if pulse>.15 and view.get("pulse_kind","")=="market":
		p.line(64,174,120,174,Color(GOLD,pulse),2)


static func _house(p,x:int,y:int,w:int,c:Color) -> void:
	p.rect(x,y,w,9,c)
	_face(p,[x-2,y,x+w/2,y-6,x+w+2,y],BLUE)
	p.rect(x+3,y+2,2,3,GOLD)
	p.rect(x+w-6,y+2,2,4,INK)


static func _prometheus(p,view:Dictionary,t:float,pulse:float) -> void:
	_sky(p,3,t)
	# A whole river bend sits between us and the district. Its geometry places every block on the same shore.
	_face(p,[0,114,39,94,69,99,117,78,167,94,232,65,285,88,330,70,399,95,399,150,0,150],FOG)
	_face(p,[0,122,68,107,141,117,209,95,287,107,356,92,399,106,399,155,0,160],SLATE)
	p.rect(0,135,400,95,Color("#637c82"))
	_face(p,[0,141,68,123,164,128,258,119,400,102,400,155,303,172,195,164,98,178,0,172],Color("#ab9d83"))
	_face(p,[0,172,98,178,195,164,303,172,400,155,400,159,302,177,195,169,98,183,0,176],DEEP)
	_face(p,[0,208,82,198,159,202,229,192,305,199,400,179,400,230,0,230],LEAF)
	for i in 35:
		p.rect(i*41%400,180+i*7%22,4+i%5,1,FOG)
	for i in 21:
		var x:=i*19-8
		var y:=126+i*11%15
		if x<113 or x>239:
			_house(p,x,y,12+i%4,[WOOD,STONE,GREY][i%3])
	# Gasometer, structural hoops, hoist and the two projected alternatives in the fire.
	_case(p,110,107,115,55,16,Color("#846e60"),STONE,RUST)
	_dome(p,174,98,52,51,Color("#8c6960"),Color("#c79067"))
	p.rect(122,99,105,43,WOOD)
	_face(p,[128,131,129,91,138,76,158,62,186,59,205,74,217,92,219,131],INK)
	_face(p,[134,130,135,93,145,78,159,68,183,65,198,76,211,93,213,130],Color("#ad6a48"))
	_face(p,[139,129,143,103,149,107,154,83,161,101,168,78,174,94,184,75,191,101,201,84,208,107,210,129],GOLD)
	_face(p,[145,129,153,112,160,117,171,94,179,110,185,100,192,118,200,111,205,129],LIT)
	# Two roofline trial pieces, one rejected, one matching the standing real city.
	_face(p,[147,121,147,115,152,112,157,115,157,121],WOOD)
	p.rect(189,110,3,12,INK)
	p.rect(186,112,8,2,INK)
	p.rect(186,117,8,1,INK)
	for x in [129,171,211]:
		p.rect(x,94,3,36,RUST)
	p.rect(123,99,102,3,RUST)
	p.rect(122,130,105,5,INK)
	p.rect(118,136,111,2,STONE)
	p.rect(158,141,35,17,DEEP)
	p.rect(161,144,29,10,INK)
	for i in 6:
		p.rect(163+i*4,145,2,7,GOLD if i%3!=int(t)%3 else WOOD)
	# Two old stacks and the visible steam, separated from the research hut.
	for i in 2:
		var x:=94+i*10
		_face(p,[x,123,x+2,71+i*10,x+8,71+i*10,x+9,123],RUST)
		p.rect(x+1,72+i*10,8,3,STONE)
		p.rect(x,68+i*10,10,4,DEEP)
		for puff in 4:
			var drift:=int(t*3+puff*5)%20
			p.rect(x+3+drift,66+i*10-drift/2,3+puff,1,FOG)
	_case(p,239,130,36,23,8,PLUM,VIOLET,DEEP)
	_window(p,243,135,19,11,bool(view.get("running",false)))
	if view.get("running",false):
		p.rect(250,138,5,3,VIOLET if int(t*4)%3 else LIT)
	for i in mini(7,3+int(view.get("racks",0))):
		_rack(p,30+i*12,151,10,12,t+i)
	_ticker(p,197,149,31,t,float(view.get("revenue",0)))
	_ledger(p,172,155,float(view.get("cash",0)))
	for i in _paid_groups(view,9): _tiny_person(p,86+i*16,162+i%2,i)
	if int(view.get("pending",0))>0:
		for i in 4: _tiny_person(p,243+i*4,160,i)
	# Narrow houses and their roofs occupy the near bank as an independent foreground plane.
	for i in 9:
		if i==2 or i==6: continue
		_house(p,i*49-8,209+(i*7)%12,18+i%5,Color("#65736d"))
	# Four basalt piers and riveted truss span both banks, providing a true district-size reference.
	for i in 4:
		p.rect(302+i*12,163+i*4,3,14,BLUE)
	p.line(295,157,346,176,DEEP,3)
	p.line(295,149,346,168,BLUE)
	for i in 5:
		p.line(296+i*10,151+i*4,301+i*10,161+i*4,SLATE)
		p.line(301+i*10,161+i*4,306+i*10,155+i*4,SLATE)
	if pulse>.15 and view.get("pulse_kind","")=="research":
		p.rect(241,128,33,1,Color(VIOLET,pulse))
