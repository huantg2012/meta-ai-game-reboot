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


static func _contacts(p,x:int,y:int,count:int,dx:int,dy:int,view:Dictionary) -> void:
	# Physical latches on the shared bus. Reserve at least one violet latch for a genuinely running job.
	var capacity:=maxf(1,float(view.get("capacity",1)))
	var lock:=float(view.get("locked",0))
	var locked:=clampi(roundi(count*lock/capacity),1 if lock>0 else 0,count)
	var service:=clampi(roundi(count*float(view.get("used",0))/capacity),0,count-locked)
	for i in count:
		var color:=VIOLET if i<locked else (MINT if i<locked+service else SLATE)
		p.rect(x+i*dx,y+i*dy,3,2,color)
		if i<locked: p.rect(x+i*dx-1,y+i*dy-1,1,3,PLUM)


static func _lab(p,x:int,y:int,t:float,view:Dictionary) -> void:
	var running:bool=view.get("running",false)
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
		_face(p,[x+9,y-9,x+13,y-9,x+17,y-1,x+5,y-1],Color("#b59ac560"))
		_case(p,x+6,y-7,9,6,3,PLUM,VIOLET,DEEP)
		p.rect(x+8,y-6,4,2,LIT if int(t*3)%2==0 else VIOLET)
		p.rect(x+3,y-3,3,2,VIOLET)
		p.rect(x+15,y-3,3,2,VIOLET)
	else:
		p.rect(x+9,y-2,5,1,VIOLET)
	if _completed_research(view)>0:
		p.rect(x+6,y+4,7,4,PAPER)
		p.rect(x+8,y+5,4,1,VIOLET)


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
	_contacts(p,289,78,8,0,5,view)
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
	_lab(p,239,131,t,view)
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


static func _bought(view: Dictionary, key: String) -> bool:
	for row in view.get("purchases",[]):
		if str(row.id).ends_with("/"+key): return row.count>0
	return false


static func _completed_research(view:Dictionary) -> int:
	var count:=0
	for row in view.get("research",[]):
		if row.learned: count+=1
	return count


static func _tube(p, points:Array, width:int, color:Color) -> void:
	for i in range(0,points.size()-2,2):
		p.line(points[i],points[i+1],points[i+2],points[i+3],INK,width+2)
	for i in range(0,points.size()-2,2):
		p.line(points[i],points[i+1],points[i+2],points[i+3],color,width)
		p.line(points[i],points[i+1]-1,points[i+2],points[i+3]-1,color.lightened(.3))


static func _wheel(p,x:int,y:int,r:int,strut:Color) -> void:
	p.dot(x,y,r,INK)
	p.dot(x,y,r-2,SLATE)
	p.dot(x,y,maxi(2,r-4),DEEP)
	p.line(x-r+2,y,x+r-2,y,strut)
	p.line(x,y-r+2,x,y+r-2,strut)
	p.dot(x,y,maxi(1,r/4),STONE)


static func _platform(p,x:int,y:int,w:int,d:int,thick:int,top:Color,side:Color) -> void:
	_case(p,x,y,w,thick,d,side,top,side.darkened(.25))
	p.rect(x,y,w,2,top.lightened(.18))
	p.rect(x,y+thick-2,w,2,INK)


static func _queue(p,x:int,y:int,view:Dictionary,small:bool=false) -> void:
	# A physical rope and the amber waiting lane survive when the queue empties.
	p.rect(x-8,y+1,28,2,WOOD)
	p.rect(x-7,y-6,2,8,GREY)
	p.rect(x+18,y-6,2,8,GREY)
	p.line(x-6,y-4,x+6,y-2,BRICK)
	p.line(x+6,y-2,x+18,y-4,BRICK)
	if int(view.get("pending",0))>0:
		var n:=clampi(ceili(log(1.0+float(view.pending))),1,5)
		for i in n:
			if small: _tiny_person(p,x+i*4,y+3-i%2,i)
			else: _person(p,x+i*6,y+4-i%2,[PLUM,WOOD,TEAL][i%3],0,0)


static func _paid(p,x:int,y:int,n:int,gap:int,view:Dictionary,t:float,small:bool=false,active_count:int=-1) -> void:
	var active:=_paid_groups(view,n) if active_count<0 else active_count
	for i in n:
		var xx:=x+i*gap
		var yy:=y+((i%2)*2)
		if i<active:
			if small: _tiny_person(p,xx,yy,i)
			else: _person(p,xx,yy,[BRICK,PLUM,TEAL,BLUE][i%4],1,t,true)
		if small:
			p.rect(xx+2,yy-4,2,1,MINT if i<active else SLATE)
		elif i>=active:
			p.rect(xx-1,yy-4,5,2,WOOD)


static func _test_bench(p,x:int,y:int,era:int,view:Dictionary,t:float) -> void:
	# Open bench at the dock: in succession a patch-cord tester, a paired light table, a load frame.
	var running:bool=view.get("running",false)
	var learned:bool=view.get("product_learned",false)
	var lit:=VIOLET if running else PLUM
	_platform(p,x-16,y+3,36,7,6,STONE,WOOD)
	p.rect(x-14,y+9,3,8,INK)
	p.rect(x+15,y+9,3,7,INK)
	p.rect(x-11,y+2,24,2,PLUM)
	# One workshop has exactly one socket for a test piece. Its side lamp and hooked cable
	# move together as the experiment engages; finished proofs stay in the delivery rack.
	p.rect(x-16,y-27,3,30,DEEP)
	p.line(x-14,y-27,x-4,y-31,SLATE,2)
	_face(p,[x-8,y-29,x-3,y-32,x+1,y-31,x+4,y-27,x-5,y-26],PLUM)
	p.rect(x-5,y-27,8,2,VIOLET if running else GREY)
	if running:
		_face(p,[x-4,y-25,x+3,y-25,x+13,y,x-10,y],Color("#af8cc84b"))
		p.rect(x-15,y-20,2,12,VIOLET)
		p.rect(x-15,y-17+int(t*4)%4,2,3,PAPER)
	else:
		p.line(x-15,y-16,x-21,y-12,SLATE,2)
		p.line(x-21,y-12,x-20,y-5,SLATE,2)
		p.rect(x-22,y-6,5,3,PLUM)
	match era:
		1:
			_case(p,x-9,y-15,18,15,4,PLUM,VIOLET,DEEP)
			for i in 3:
				p.rect(x-6+i*5,y-12,3,3,lit)
				p.rect(x-6+i*5,y-5,3,3,SLATE)
			if running:
				_tube(p,[x-5,y-11,x-11,y-7,x-7,y-2,x+5,y-4],2,VIOLET)
				p.rect(x-9,y-22,13,6,INK)
				var ping:=int(t*5)%8
				p.line(x-8,y-19,x-5+ping/2,y-21,VIOLET)
				p.line(x-5+ping/2,y-21,x+2,y-18,VIOLET)
			elif learned:
				p.rect(x-5,y-11,12,2,VIOLET)
		2:
			_face(p,[x-13,y+1,x-7,y-13,x+13,y-13,x+8,y+1],DEEP)
			_face(p,[x-11,y-1,x-6,y-11,x+11,y-11,x+7,y-1],VIOLET if running else GREY)
			p.rect(x-7,y-8,5,4,PLUM)
			for i in 3: p.rect(x+1,y-9+i*2,5-i,1,PLUM)
			p.rect(x+11,y-23,2,21,INK)
			p.line(x-1,y-22,x+13,y-23,PLUM,3)
			if running: p.rect(x-6+int(t*5)%13,y-10,2,9,PAPER)
		3:
			p.rect(x-11,y-24,3,25,DEEP)
			p.rect(x+10,y-24,3,25,DEEP)
			p.rect(x-13,y-26,28,4,VIOLET)
			var descend:=4+int((sin(t*2.5)+1)*3) if running else 2
			p.rect(x-1,y-23,3,descend,SLATE)
			p.rect(x-4,y-23+descend,9,3,VIOLET)
			if running:
				_face(p,[x-6,y-3,x-6,y-8,x-3,y-8,x-3,y-11,x+1,y-11,x+1,y-6,x+5,y-6,x+5,y-2],VIOLET)
			p.rect(x-5,y-3,12,4,GREY)
	if running: p.rect(x+10,y+5,5,2,VIOLET if int(t*4)%3 else LIT)
	if learned: p.rect(x-14,y+5,5,2,VIOLET)
	var complete:=_completed_research(view)
	if complete>0:
		for i in mini(4,complete):
			var sx:=x+17+i*2
			p.rect(sx,y-7-i,4,8+i,PAPER)
			p.rect(sx+1,y-5-i,2,2,VIOLET)
		p.rect(x+15,y+1,14,2,GOLD)


static func _envelope(p,x:int,y:int,size:int=1) -> void:
	p.rect(x,y,8*size,5*size,WOOD)
	p.rect(x,y,8*size,4*size,PAPER)
	p.line(x,y,x+4*size,y+3*size,BRICK)
	p.line(x+4*size,y+3*size,x+7*size,y,BRICK)


static func _relay_swallow(p,t:float,learned:bool) -> void:
	# A folded-brass courier with a carrier cylinder for a chest, feathers and a toothed beak.
	# Its perch and landing gear carry its weight into the mail-truck chassis.
	_shadow(p,99,132,93,16)
	_case(p,128,123,44,10,9,WOOD,STONE,RUST)
	_tube(p,[141,121,136,115,143,106],3,SLATE)
	_tube(p,[156,122,160,117,157,106],3,SLATE)
	_face(p,[133,90,114,72,96,63,77,38,80,63,92,78,119,96],INK)
	_face(p,[131,88,116,73,99,65,80,43,85,62,101,77,120,90],WOOD)
	_face(p,[133,87,117,68,99,57,87,38,92,62,107,76],GOLD)
	_face(p,[137,88,113,59,110,44,98,28,102,53,112,70],STONE)
	_face(p,[128,81,128,52,119,31,117,12,111,27,117,56],INK)
	_face(p,[125,75,125,52,118,32,118,20,114,29,119,55],PAPER)
	_face(p,[138,86,141,52,134,29,137,17,128,29,127,53],GOLD)
	# Forked tail under the articulated wing and neck.
	_face(p,[116,85,98,89,71,84,88,96,67,102,107,102,129,94],DEEP)
	_face(p,[113,89,91,94,79,89,91,96,77,100,104,97],BRICK)
	_face(p,[108,83,121,74,153,70,167,75,164,95,150,108,127,105,114,97],INK)
	_face(p,[111,84,125,77,154,74,161,77,155,96,145,102,129,101,117,94],WOOD)
	_face(p,[114,83,127,77,151,75,155,79,141,84,123,89],GOLD)
	_face(p,[126,91,138,85,151,84,145,96,135,100],BRICK)
	for feather in 4:
		p.line(119+feather*4,89+feather%2,131+feather*3,83,GOLD)
	p.dot(144,96,5,DEEP)
	p.dot(144,96,3,STONE)
	p.rect(142,96,4,1,WOOD)
	_face(p,[151,75,164,60,169,49,187,46,200,53,204,65,195,76,176,79,163,90,153,88],INK)
	_face(p,[154,77,167,62,171,52,185,49,197,54,200,65,191,73,175,75,162,85],GOLD)
	_face(p,[166,70,171,58,179,52,190,51,194,55,182,56,176,64],LIT)
	_face(p,[168,74,180,69,197,67,191,73,176,75,164,84],WOOD)
	_face(p,[198,56,222,61,202,65],INK)
	_face(p,[198,56,216,61,201,62],STONE)
	p.dot(188,60,5,INK)
	p.dot(188,60,3,MINT)
	p.rect(188,59,2,2,INK)
	p.rect(186,58,1,1,PAPER)
	_envelope(p,203,65)
	if learned:
		for i in 3: _envelope(p,131+i*9,108-i%2)
	else: _envelope(p,140,108)
	var slide:=int(t*14)%48
	_envelope(p,65+slide,128)


static func _hermes(p,view:Dictionary,t:float,pulse:float) -> void:
	_sky(p,1,t)
	# The station is a working train, open to the air. A low viaduct and rail horizon set the scale.
	for i in 13:
		var x:=i*34-10
		p.rect(x,90+i%3,6,29,SLATE)
	p.rect(0,87,400,4,FOG)
	p.rect(0,91,400,2,BLUE)
	# The adjacent tracks still have overhead masts and a bank of signal levers.
	for mast in [17,341]:
		p.rect(mast,34,3,91,BLUE)
		p.line(mast-10,49,mast+21,48,BLUE,2)
		p.line(mast+1,60,mast+15,49,SLATE)
	p.line(18,36,80,43,BLUE)
	p.line(80,43,149,39,BLUE)
	p.line(228,39,280,44,BLUE)
	p.line(280,44,341,37,BLUE)
	p.rect(0,128,400,102,Color("#81867c"))
	_face(p,[0,187,400,152,400,181,0,218],STONE)
	_face(p,[0,213,400,180,400,186,0,219],WOOD)
	for i in 16:
		var xx:=i*30-20
		p.line(xx,216-i*2,xx+8,223-i*2,WOOD,3)
	p.line(0,217,400,183,INK,2)
	p.line(0,225,400,192,SLATE,2)
	# Three wheels, brake rods and the long switchboard chassis, without a roof or side wall.
	for x in [87,155,228,285]:
		_wheel(p,x,155,8,STONE)
	p.line(84,159,284,159,BLUE,2)
	_platform(p,61,140,244,18,11,WOOD,DEEP)
	p.rect(71,142,225,2,BRICK)
	for i in 11: p.rect(75+i*20,146,2,2,STONE)
	# Painted copper pneumatic pipes visibly join the model perch, compute bay and street service.
	_tube(p,[82,137,80,125,104,125,111,117,130,117],4,GOLD)
	_tube(p,[161,125,184,125,191,131,240,131,249,116,270,116],5,WOOD)
	_relay_swallow(p,t,bool(view.get("product_learned",false)))
	# A toothed roller pays paper off the press to the street till one packet at a time.
	_wheel(p,223,117,7,GOLD)
	_face(p,[220,120,227,121,231,137,224,138],PAPER)
	_face(p,[224,138,231,137,218,156,212,156],GOLD)
	p.rect(221,126+int(t*3)%6,4,1,WOOD)
	# The three visible sockets on the wheeled cooling bank remain visible before expansion.
	_case(p,249,76,36,38,6,DEEP,FOG,BLUE)
	p.rect(251,78,32,33,SLATE)
	p.dot(266,93,13,INK)
	p.dot(266,93,11,TEAL)
	for blade in 4:
		var a:=t*1.8+blade*PI/2
		p.line(266+cos(a)*3,93+sin(a)*3,266+cos(a+.35)*9,93+sin(a+.35)*9,DEEP,4)
	p.dot(266,93,3,STONE)
	for foot in [251,279]: p.rect(foot,115,3,14,DEEP)
	_tube(p,[250,85,237,85,232,90,227,90],3,TEAL)
	_platform(p,256,127,73,10,4,GREY,BLUE)
	var racks:=mini(4,1+int(view.get("racks",0)))
	for i in 4:
		var xx:=257+i*17
		if i<racks:
			_rack(p,xx,94+i%2*4,14,31-i%2*4,t+i)
			p.dot(xx+7,98+i%2*4,4,DEEP)
			p.line(xx+5,98+i%2*4,xx+9,98+i%2*4,MINT)
		else:
			p.rect(xx,126,14,1,TEAL)
			p.rect(xx,123,2,4,TEAL)
	_contacts(p,258,127,8,8,0,view)
	# Brass headset stands and disused lines stay attached during an egg-policy strike.
	_platform(p,47,166,100,8,6,STONE,WOOD)
	var out:=int(view.get("policy",{}).get("out",0))
	var seats:=float(view.get("humans",0))+out
	# These five exchange counters sample the neighbourhood served by the train, not the entire market.
	var local_reach:=maxf(1,float(view.get("model",{}).get("human_limit",1)) / 8.0)
	var local_seats:=ceili(5*sqrt(clampf(seats/local_reach,0,1)))
	var held:=ceili(local_seats*out/seats) if seats>0 else 0
	var users:=local_seats-held
	for i in 5:
		var hx:=50+i*19
		p.rect(hx+4,143,4,17,BLUE)
		p.rect(hx,142,9,3,INK)
		p.rect(hx,144,3,3,TEAL if i<users else SLATE)
		p.rect(hx+7,144,3,3,TEAL if i<users else SLATE)
		p.rect(hx+4,154,4,2,MINT if i<users else BLUE)
	_paid(p,53,173,5,19,view,t,false,users)
	_queue(p,29,192,view)
	if _bought(view,"egg"):
		var active:bool=not view.get("policy",{}).is_empty()
		p.rect(60,126,12,13,DEEP)
		p.dot(66,130,4,STONE)
		p.rect(62,134,9,2,BRICK if active else GOLD)
		for i in held: p.rect(50+(users+i)*19,150,10,2,BRICK)
	_ticker(p,202,159,32,t,float(view.get("revenue",0)))
	_ledger(p,235,159,float(view.get("cash",0)))
	_receipt(p,215,165,t)
	_platform(p,306,171,70,12,6,GREY,BLUE)
	_tube(p,[312,127,321,131,321,141,327,146],3,TEAL)
	_person(p,365,172,PLUM,1,t)
	_test_bench(p,336,155,1,view,t)
	# Sealed mail trunks, folded map and the latching lip of the nearest platform.
	_case(p,272,197,25,12,6,WOOD,STONE,RUST)
	p.rect(278,196,2,13,DEEP)
	p.rect(291,196,2,13,DEEP)
	p.rect(281,201,6,3,PAPER)
	_envelope(p,270,194)
	p.line(0,211,123,201,STONE,2)
	# Isolated signal gantry frames the open truck, not the model itself.
	p.rect(362,65,3,65,DEEP)
	p.rect(355,64,17,4,BLUE)
	p.rect(359,68,5,4,GOLD)
	p.line(362,66,390,70,INK)
	p.line(390,70,400,68,INK)
	if pulse>.12 and view.get("pulse_kind","")=="rack": p.rect(255,125,69,1,Color(MINT,pulse))


static func _iris(p,x:int,y:int,r:int,t:float) -> void:
	p.dot(x,y,r+2,INK)
	p.dot(x,y,r,WOOD)
	p.dot(x-1,y-1,r-1,STONE)
	p.dot(x,y,r-3,DEEP)
	p.dot(x-1,y-1,r-5,TEAL)
	var shift:=roundi(sin(t*.8+x)*r*.13)
	p.dot(x+shift,y,maxi(2,r/3),INK)
	p.rect(x-r/3,y-r/3,maxi(2,r/4),maxi(1,r/6),PAPER)
	p.rect(x+r-4,y+3,3,1,GOLD)


static func _portrait_plate(p,x:int,y:int) -> void:
	p.rect(x,y,17,14,WOOD)
	p.rect(x+1,y+1,15,12,PAPER)
	p.rect(x+3,y+3,10,8,SLATE)
	p.dot(x+9,y+5,2,STONE)
	_face(p,[x+3,y+10,x+7,y+6,x+10,y+9,x+13,y+7,x+13,y+11,x+3,y+11],TEAL)


static func _three_eyes(p,view:Dictionary,t:float) -> void:
	# Three different lenses share one focusing carriage. The tiny side lenses can aim independently.
	_tube(p,[119,121,119,112,145,98],5,SLATE)
	_tube(p,[176,122,184,113,173,99],6,BLUE)
	for x in [118,185]: p.dot(x,116,4,GREY)
	_face(p,[128,89,134,73,151,68,177,73,184,90,172,106,154,112,138,103],INK)
	_face(p,[131,88,138,76,152,72,175,76,180,89,169,103,154,106,141,100],TEAL)
	_face(p,[134,85,144,75,158,74,167,77,151,81,142,87],MINT)
	_face(p,[151,102,167,94,179,86,176,97,161,106,151,108],BLUE)
	_tube(p,[145,79,125,65,111,65,99,58],5,WOOD)
	_tube(p,[169,76,178,59,196,50,207,49],5,WOOD)
	for joint in [Vector2(123,65),Vector2(180,58),Vector2(198,50)]:
		p.dot(joint.x,joint.y,5,INK)
		p.dot(joint.x,joint.y,3,GOLD)
	_iris(p,97,54,13,t+.5)
	_iris(p,211,44,11,t+1)
	_iris(p,155,77,22,t)
	_face(p,[133,66,138,56,152,51,163,52,173,57,180,65,166,61,152,60,140,64],INK)
	_face(p,[135,63,141,56,153,53,164,55,175,62,160,58,150,58,141,60],GOLD)
	# Page-turning caliper, registration pin and the two pieces this job compares.
	_tube(p,[154,104,158,113,150,120],3,WOOD)
	p.line(149,119,145,124,INK,2)
	p.line(151,120,151,126,INK,2)
	_portrait_plate(p,110,112)
	p.rect(168,112,20,13,STONE)
	for i in 4: p.rect(170,114+i*2,14-i*2,1,WOOD)
	if view.get("product_learned",false):
		p.rect(153,117,12,7,PAPER)
		p.rect(155,119,3,3,TEAL)
		p.rect(160,119,4,1,WOOD)
		p.rect(160,121,3,1,WOOD)


static func _argus(p,view:Dictionary,t:float,pulse:float) -> void:
	_sky(p,2,t)
	# Rotunda floor opens toward camera. Staggered semicircular benches disclose its section.
	p.rect(0,101,400,129,Color("#829389"))
	_face(p,[0,144,39,121,122,100,204,94,309,98,399,121,399,193,334,215,184,221,77,209,0,181],Color("#a6a08a"))
	_face(p,[0,158,46,133,127,113,198,107,266,110,352,135,400,161,400,175,349,146,266,124,198,120,128,125,50,145,0,172],STONE)
	_face(p,[0,173,50,145,128,125,198,120,266,124,349,146,400,175,400,180,348,150,265,128,199,124,128,129,52,149,0,177],WOOD)
	for i in 16:
		var xx:=i*26-12
		p.line(xx,217-i%3*4,xx+8,211-i%3*4,GREY)
	# Nearby streets stop at the curb. Tiny cyclists and an elevated tram supply the city-block measure.
	p.line(0,111,111,88,BLUE,3)
	p.line(0,107,111,84,STONE)
	for i in 5: p.rect(9+i*19,106-i*4,2,6,SLATE)
	_case(p,24,93,25,9,4,BRICK,STONE,WOOD)
	for i in 4: p.rect(26+i*5,95,3,3,PAPER)
	p.rect(34,87,5,2,BLUE)
	# Archive shelving is open end-on. Light, dark and red spines make the workings visible from the street.
	for i in 3:
		var xx:=13+i*15
		_case(p,xx,101+i*2,13,29,5,WOOD,STONE,RUST)
		p.rect(xx+1,103+i*2,11,24,INK)
		for row in 2:
			for book in 4:
				var h:=5+(row+i+book*2)%3
				p.rect(xx+2+book*2,112+i*2+row*11-h,2,h,[STONE,SLATE,BRICK,FOG][(row+book+i)%4])
			p.rect(xx,112+i*2+row*11,13,2,WOOD)
	# The model's working surface is an enormous open book. Both page blocks have a thickness and a single spine.
	_face(p,[43,136,63,103,93,94,121,94,152,103,177,93,203,86,253,86,247,125,215,137,171,148,150,156,112,145,64,150],INK)
	_face(p,[46,135,66,104,96,96,121,97,152,106,176,96,204,89,249,89,243,124,213,135,169,147,150,152,113,142,62,147],WOOD)
	_face(p,[49,132,68,104,95,98,119,99,148,107,148,145,111,136,66,142],STONE)
	_face(p,[152,107,178,98,204,91,247,91,239,121,211,133,174,141,152,148],PAPER)
	_face(p,[50,132,68,104,95,98,116,99,97,101,78,107,61,128],PAPER)
	p.line(148,109,149,145,WOOD,2)
	for ruled in 4:
		p.line(66+ruled,130-ruled*3,93+ruled,125-ruled*3,GREY)
		p.line(192,121+ruled*3,224-ruled,109+ruled*3,GREY)
	for j in 3:
		p.line(65,142+j,110,138+j,Color("#d0b48c"))
		p.line(171,144+j,212,135+j,Color("#c39d72"))
	# A registration beam lands on the image during lookup; the second one stays online after research.
	var beam:=Color("#edd49a66")
	_face(p,[94,63,100,64,125,115,113,124],beam)
	if view.get("product_learned",false):
		_face(p,[207,51,214,53,184,123,174,123],beam)
	_three_eyes(p,view,t)
	# Racks are detachable dark slide carriers with mint indexing heads. Empty slots show their brass runners.
	_case(p,264,78,45,20,6,BLUE,FOG,DEEP)
	p.rect(267,80,39,15,INK)
	for tray in 5:
		var xx:=269+tray*7
		p.rect(xx,84,6,10,STONE)
		p.rect(xx+2,82-tray%2,3,2+tray%2,GOLD if tray==2 else TEAL)
		p.rect(xx+1,87,4,1,WOOD)
	p.rect(265,98,3,30,BLUE)
	p.rect(306,98,3,28,BLUE)
	# Exposed overhead document rail feeds the light table from the indexed trays.
	p.rect(244,71,100,3,SLATE)
	p.rect(243,74,102,1,INK)
	p.rect(340,74,3,36,BLUE)
	p.line(322,74,340,88,BLUE,2)
	var clip_x:=273+int(t*6)%53
	p.rect(clip_x,71,8,5,INK)
	p.rect(clip_x+3,76,1,10,WOOD)
	p.rect(clip_x+1,86,6,6,PAPER)
	p.rect(clip_x+2,88,4,1,WOOD)
	_platform(p,253,129,74,13,7,STONE,BLUE)
	for i in 5:
		var xx:=255+i*14
		p.rect(xx,128,12,1,TEAL)
		if i<mini(5,2+int(view.get("racks",0))):
			_case(p,xx,101+i%2*4,10,26-i%2*4,5,SLATE,FOG,DEEP)
			for bank in 4:
				p.rect(xx+1,105+i%2*4+bank*4,8,2,INK)
				p.rect(xx+2,105+i%2*4+bank*4,3,1,MINT)
			p.rect(xx+1,101+i%2*4,4,1,GOLD)
	_contacts(p,255,130,9,8,0,view)
	# Open front desks show subscribers receiving an extract. A signed "preferred copy" is a lasting purchase.
	_platform(p,52,161,99,9,5,STONE,WOOD)
	for i in 5:
		var xx:=52+i*19
		p.rect(xx+1,154,10,4,PAPER)
		p.line(xx+4,155,xx+9,155,WOOD)
		p.rect(xx+12,151,2,10,DEEP)
	_paid(p,57,173,5,19,view,t)
	_queue(p,33,191,view,true)
	_ticker(p,203,163,31,t,float(view.get("revenue",0)))
	_ledger(p,235,162,float(view.get("cash",0)))
	_receipt(p,212,169,t)
	if _bought(view,"strike"):
		p.rect(208,114,14,8,GOLD)
		p.rect(210,116,9,3,RUST)
		p.rect(219,170,5,2,GOLD)
	_platform(p,306,175,67,10,5,GREY,WOOD)
	_person(p,366,176,PLUM,1,t)
	_test_bench(p,333,159,2,view,t)
	# Foreground book trolley, handrail and inlaid compass wedges.
	_case(p,85,195,20,6,5,WOOD,STONE,DEEP)
	for i in 4: p.rect(88+i*4,190+i%3,3,5,[BRICK,STONE,TEAL,PLUM][i])
	p.dot(89,202,2,INK)
	p.dot(100,202,2,INK)
	p.line(304,205,368,187,DEEP,2)
	for i in 5: p.rect(306+i*15,205-i*4,2,7,DEEP)
	# Curved lower stair along the open rotunda; one next-to-camera reader settles with a thick volume.
	for i in 3:
		p.line(128,212+i*3,197,201+i*3,[GREY,STONE,WOOD][i],2)
		p.line(197,201+i*3,244,204+i*3,[GREY,STONE,WOOD][i],2)
	_person(p,261,204,TEAL,1,t,true)
	if pulse>.1 and view.get("pulse_kind","")=="rack": p.rect(254,128,71,2,Color(MINT,pulse))


static func _trial_city(p,x:int,y:int,confirmed:bool) -> void:
	var towers:=TEAL if confirmed else WOOD
	var light:=MINT if confirmed else GOLD
	p.rect(x-12,y,24,3,INK)
	p.rect(x-10,y-1,20,2,light)
	p.rect(x-8,y-5,4,4,towers)
	p.rect(x-3,y-12,4,11,towers)
	p.rect(x-2,y-14,2,2,light)
	p.rect(x+2,y-8,6,7,towers)
	p.rect(x+5,y-11,2,3,towers)
	p.rect(x-2,y-9,1,1,light)
	p.rect(x+3,y-6,1,1,light)


static func _furnace_oracle(p,view:Dictionary,t:float) -> void:
	# Fire forms the thinking profile itself. Open black ribs hold the flame above the kiln.
	_shadow(p,102,146,100,19)
	_platform(p,108,139,81,15,11,GREY,WOOD)
	_case(p,132,119,39,18,11,WOOD,STONE,INK)
	p.rect(136,122,26,10,INK)
	for i in 5: p.rect(138+i*5,125,3,5,GOLD if i%3 else BRICK)
	_face(p,[133,116,124,94,125,80,136,73,163,70,181,78,186,94,172,114,170,120,139,123],INK)
	_face(p,[135,114,128,94,130,82,139,76,163,74,178,80,180,94,168,112,167,117,141,119],WOOD)
	_face(p,[139,108,135,98,132,83,140,89,144,77,150,88,155,77,160,83,169,75,165,92,176,85,166,106,155,115],GOLD)
	_face(p,[142,103,142,93,147,98,151,87,154,97,163,86,159,102,152,110],LIT)
	for i in 3:
		p.line(130+i,88+i*9,154,94+i*7,INK,3)
		p.line(154,94+i*7,176-i*3,83+i*9,DEEP,3)
	p.rect(145,71,18,8,SLATE)
	# Lightning-rod plume, aquiline nose, lower lip, inset eye; the map sits within its sightline.
	_face(p,[139,70,134,61,135,49,128,34,137,38,137,19,148,28,149,8,156,21,167,12,165,27,176,17,173,33,185,31,181,41,182,49,191,56,182,58,183,62,177,63,176,69,166,73,150,71],INK)
	_face(p,[141,67,138,59,139,48,132,37,141,42,140,26,149,35,151,15,156,29,163,19,160,35,172,23,168,39,180,35,176,45,177,50,185,55,177,56,178,60,173,61,171,67,162,70,151,67],GOLD)
	_face(p,[144,57,144,46,149,49,146,35,153,42,155,25,160,37,165,31,161,46,174,40,170,48,158,51,152,58],LIT)
	_face(p,[142,58,149,57,156,55,158,62,168,67,162,70,150,68],BRICK)
	p.line(165,48,178,46,WOOD,2)
	p.rect(170,49,6,2,DEEP)
	p.rect(173,49,2,1,LIT)
	p.line(175,60,181,59,RUST)
	# Riveted balance arms carry two city blocks. One can be tested, then registered in the permanent frame.
	_tube(p,[131,83,116,96,100,99,92,87],7,RUST)
	_tube(p,[175,84,190,97,204,96,221,76],8,STONE)
	for joint in [Vector2(129,84),Vector2(113,97),Vector2(179,85),Vector2(199,96)]:
		p.dot(joint.x,joint.y,5,INK)
		p.dot(joint.x,joint.y,3,GOLD)
		p.rect(joint.x-1,joint.y,3,1,WOOD)
	_face(p,[79,84,85,85,97,83,104,78,110,79,103,88,93,92,84,91],INK)
	_face(p,[78,82,86,83,99,80,104,76,108,77,101,85,91,88,84,87],GOLD)
	_face(p,[208,76,214,77,228,74,239,64,243,65,237,75,227,83,214,83],INK)
	_face(p,[208,74,214,75,227,71,237,63,239,64,233,73,226,78,215,80],STONE)
	_trial_city(p,92,81,false)
	_trial_city(p,221,71,bool(view.get("product_learned",false)))
	if view.get("product_learned",false):
		# The bronze gauge keeps a registered copy after the work has ended.
		p.rect(216,52,1,17,MINT)
		p.rect(216,52,11,1,MINT)
	for ember in 5:
		var rise:=int(t*7+ember*6)%33
		var xx:=143+ember*5+roundi(sin(t+ember)*2)
		if rise<28: p.rect(xx,36-rise,1,2,LIT)


static func _prometheus(p,view:Dictionary,t:float,pulse:float) -> void:
	_sky(p,3,t)
	_face(p,[0,100,45,80,64,84,106,65,148,88,191,72,234,85,283,58,309,76,347,65,399,89,399,142,0,142],FOG)
	_face(p,[0,114,57,95,108,108,160,93,208,104,256,85,288,94,337,82,399,96,399,132,0,142],SLATE)
	p.rect(0,133,400,97,Color("#617d80"))
	_face(p,[0,142,67,121,151,118,213,105,316,106,400,93,400,150,320,174,211,167,102,178,0,173],Color("#b2a38b"))
	_face(p,[0,171,98,176,211,165,322,172,400,148,400,157,321,179,211,172,98,183,0,177],RUST)
	# Topographic contour paths and twelve distinct housing blocks recede into the test district.
	for i in 19:
		var xx:=i*22-12
		if xx>95 and xx<236: continue
		var yy:=122+i*7%9
		var h:=7+i*11%8
		_case(p,xx,yy-h,11+i%3,h,5,SLATE,STONE,BLUE)
		for row in 2:
			p.rect(xx+2,yy-h+2+row*4,2,1,GOLD if i%3 else FOG)
	_face(p,[0,206,74,194,134,201,205,185,270,194,341,183,400,169,400,230,0,230],Color("#596e66"))
	for i in 40:
		var xx:=i*47%400
		p.rect(xx,180+i*7%14,4+i%5,1,FOG)
	# Cold water from the race is pumped through two large open exchangers before entering the kiln bed.
	for i in 2:
		var xx:=272+i*27
		p.rect(xx-4,86,12,31,DEEP)
		_case(p,xx-7,83,27,17,5,SLATE,FOG,BLUE)
		for fin in 7: p.rect(xx-5+fin*3,85,2,13,TEAL)
		p.rect(xx-3,99,20,3,INK)
		_tube(p,[xx+13,103,xx+13,110,xx+17,113],3,TEAL)
	# Compute is an uncovered bank of exchanger fins and card drums, backlit by the canal.
	_platform(p,256,134,75,12,6,GREY,BLUE)
	var installed:=mini(6,2+int(view.get("racks",0)))
	for i in 6:
		var xx:=258+i*12
		p.rect(xx,132,9,2,TEAL)
		if i<installed:
			_case(p,xx,113,8,19,6,DEEP,FOG,BLUE)
			for fin in 4: p.rect(xx+1,116+fin*4,6,1,TEAL)
			p.rect(xx+2,115,2,2,MINT)
			_face(p,[xx+8,114,xx+14,110,xx+14,117,xx+8,122],SLATE)
	_contacts(p,259,135,9,8,0,view)
	_tube(p,[256,140,245,143,240,145,196,145,186,140],3,WOOD)
	_tube(p,[310,135,310,141,319,145,321,151],3,TEAL)
	# A cableway brings the verified cast back across the working shore.
	p.line(206,125,334,109,DEEP,2)
	p.rect(329,100,3,20,SLATE)
	p.line(330,108,336,114,SLATE,2)
	var cart:=int(t*7)%106
	var cy:=123-int(cart*.124)
	p.rect(212+cart,cy,5,2,INK)
	p.rect(214+cart,cy+2,1,5,WOOD)
	p.rect(211+cart,cy+7,8,4,STONE)
	p.rect(212+cart,cy+8,4,1,BRICK)
	_furnace_oracle(p,view,t)
	# City-sized open kiln tracks bring test blocks into the operator's palms.
	p.line(6,145,83,132,DEEP,3)
	p.line(6,139,83,126,WOOD,2)
	for rail in 7:
		p.line(12+rail*10,138-rail*1.6,14+rail*10,143-rail*1.6,STONE,2)
	_case(p,37,132,17,6,5,GREY,STONE,INK)
	_trial_city(p,46,131,false)
	# Audience tiers serve the real subscribers; a second lane outside the arena measures waiting only.
	for row in 3:
		var y:=155+row*7
		p.rect(48-row*3,y,68+row*6,3,[GREY,STONE,WOOD][row])
		p.rect(48-row*3,y+2,68+row*6,1,SLATE)
	var occupants:=_paid_groups(view,12)
	for i in occupants:
		var x:=52+(i%6)*10+(i/6)*2
		var y:=155+(i/6)*10
		_tiny_person(p,x,y,i)
		p.rect(x+2,y-4,2,2,MINT)
	_queue(p,40,183,view,true)
	_ticker(p,197,159,32,t,float(view.get("revenue",0)))
	_ledger(p,230,159,float(view.get("cash",0)))
	_receipt(p,208,165,t)
	if _bought(view,"meter"):
		# The insurer's standing stamp and the fee slip persist through subsequent idle frames.
		_case(p,186,149,9,10,3,BRICK,PAPER,WOOD)
		p.rect(189,146,3,4,WOOD)
		p.rect(187,144,7,3,GOLD)
		p.rect(212,173,3,2,BRICK)
	_platform(p,309,178,67,10,4,GREY,BLUE)
	_tiny_person(p,358,170,2)
	_tiny_person(p,362,170,0)
	_test_bench(p,333,161,3,view,t)
	# A small tram viaduct crosses the water. It establishes the gulf between a city resident and the oracle.
	for i in 5: p.rect(290+i*13,177+i*3,3,13,DEEP)
	p.line(290,173,353,189,INK,3)
	p.line(290,168,353,184,STONE)
	for i in 6:
		p.line(290+i*10,168+i*2.5,295+i*10,175+i*2.5,BLUE)
		p.line(295+i*10,175+i*2.5,300+i*10,171+i*2.5,BLUE)
	for i in 8:
		var x:=i*54-21
		var y:=208+i*9%12
		_case(p,x,y,15,9,4,SLATE,GREY,BLUE)
		_face(p,[x-2,y,x+4,y-6,x+17,y-8,x+20,y-3,x+15,y],DEEP)
		p.rect(x+4,y+3,2,2,GOLD)
	if pulse>.12 and view.get("pulse_kind","")=="rack": p.rect(256,133,72,2,Color(MINT,pulse))
