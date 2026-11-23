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
	# Exposed research station: patch-cord tester, paired light table, or specimen load-test frame.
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
			# One isolated specimen under load; a second machine cannot run on this socket.
			_case(p,x-11,y-3,22,5,5,PLUM,STONE,DEEP)
			for offset in [-9,8]:
				p.rect(x+offset,y-19,3,16,DEEP)
				p.rect(x+offset,y-19,1,15,SLATE)
			p.rect(x-11,y-21,24,4,PLUM)
			p.rect(x-1,y-18,3,4+int((sin(t*3)+1)*3) if running else 4,SLATE)
			p.rect(x-6,y-4,12,3,VIOLET if running else GREY)
			if running: p.rect(x-4,y-7,7,4,VIOLET)
			if learned: p.rect(x+6,y-2,4,2,MINT)
	if running: p.rect(x+10,y+5,5,2,VIOLET if int(t*4)%3 else LIT)
	if learned: p.rect(x-14,y+5,5,2,VIOLET)
	var complete:=_completed_research(view)
	if complete>0:
		for i in mini(4,complete):
			var sx:=x+17+i*2
			p.rect(sx,y-7-i,4,8+i,PAPER)
			p.rect(sx+1,y-5-i,2,2,VIOLET)
		p.rect(x+15,y+1,14,2,GOLD)


static func _cash_counter(p,x:int,y:int,w:int,view:Dictionary,t:float) -> void:
	_platform(p,x-12,y,w,8,7,WOOD,INK)
	_ticker(p,x-11,y-3,w-2,t,float(view.get("revenue",0)))
	_ledger(p,x+w-23,y-13,float(view.get("cash",0)))
	_case(p,x-7,y-14,13,10,4,BLUE,STONE,DEEP)
	p.rect(x-5,y-12,9,4,INK)
	p.rect(x-4,y-11,6,1,LIT)
	_receipt(p,x-3,y-5,t)


static func _patch_panel(p,x:int,y:int,bank:int,learned:bool,t:float) -> void:
	_case(p,x,y,39,54,5,RUST,STONE,DEEP)
	p.rect(x+2,y+2,35,48,WOOD)
	p.rect(x+3,y+3,33,7,INK)
	for row in 4:
		for col in 6:
			var xx:=x+5+col*5
			var yy:=y+14+row*7
			p.rect(xx-1,yy-1,4,4,STONE)
			p.rect(xx,yy,2,2,INK)
	for i in 6:
		p.rect(x+5+i*5,y+5,3,2,LIT if (i+int(t*3)+bank)%6<2 else BRICK)
	for i in (3 if learned else 1):
		var xa:=x+5+((bank+i*2)%6)*5
		var xb:=x+5+((bank+i*2+3)%6)*5
		var ya:=y+14+i*7
		var yb:=y+28+(i%2)*7
		var sag:=y+42+i*2
		var c:Color=[GOLD,TEAL,BRICK][i]
		_tube(p,[xa,ya,xa+1,sag-5,xa+5,sag,xb-3,sag,xb,sag-3,xb,yb],1,c)
		p.rect(xa-1,ya-1,4,3,c)
		p.rect(xb-1,yb-1,4,3,c)
	p.rect(x-1,y+47,41,4,STONE)
	p.rect(x+2,y+51,36,2,INK)


static func _switch_operator(p,x:int,y:int,coat:Color,t:float) -> void:
	# Seen from behind; one hand on a patch plug, the other cupping her receiver.
	p.rect(x-6,y+6,13,3,INK)
	p.rect(x-5,y+8,2,6,DEEP)
	p.rect(x+4,y+7,2,6,DEEP)
	p.rect(x-5,y+1,10,5,BLUE)
	_face(p,[x-6,y,x-5,y-8,x-3,y-11,x+3,y-11,x+6,y-8,x+6,y+2,x-5,y+2],coat)
	p.rect(x-3,y-18,7,7,INK)
	p.rect(x-2,y-17,5,4,WOOD)
	p.rect(x-3,y-19,6,2,STONE)
	p.rect(x-4,y-16,2,4,SLATE)
	p.rect(x+3,y-16,2,4,SLATE)
	var lift:=int(sin(t*1.8+x)>.6)
	p.line(x+5,y-7,x+10,y-10-lift,coat,3)
	p.line(x+10,y-10-lift,x+12,y-17-lift,STONE,2)
	p.line(x-5,y-6,x-8,y-8,coat,3)
	p.line(x-8,y-8,x-4,y-14,STONE,2)



static func _photo(p,x:int,y:int,w:int,h:int,mono:Color) -> void:
	p.rect(x-1,y,w+2,h+2,DEEP)
	p.rect(x,y,w,h,PAPER)
	p.rect(x+1,y+1,w-2,h-3,mono)
	p.rect(x+w/2-1,y+2,3,3,STONE)
	_face(p,[x+2,y+h-3,x+w/2-1,y+6,x+w/2+2,y+6,x+w-2,y+h-3],BLUE)


static func _letterpress(p,x:int,y:int,t:float) -> void:
	# Low iron platen, paper loop, spoked flywheel, short line of freshly set metal type.
	_platform(p,x,y,49,8,5,STONE,DEEP)
	for xx in [x+3,x+42]: p.rect(xx,y+4,3,6,DEEP)
	_case(p,x+7,y-12,23,12,6,BLUE,FOG,INK)
	_face(p,[x+12,y-12,x+13,y-27,x+20,y-30,x+27,y-27,x+29,y-19,x+25,y-16,x+22,y-24,x+19,y-24,x+17,y-12],DEEP)
	p.rect(x+10,y-16,20,2,STONE)
	p.rect(x+26,y-10,20,2,PAPER)
	p.rect(x+30,y-12,9,2,SLATE)
	_wheel(p,x+8,y-8,8,WOOD)
	var a:=t*2.0
	p.line(x+8,y-8,x+8+cos(a)*6,y-8+sin(a)*6,GOLD)
	p.rect(x+34,y-8,12,4,RUST)
	for j in 4: p.rect(x+35+j*3,y-7,2,1,STONE)


static func _plate_result(p,x:int,y:int,registered:bool) -> void:
	# The physical output proof carries text alongside the image only after matching is learned.
	_case(p,x-2,y+7,26,2,4,RUST,STONE,DEEP)
	_photo(p,x,y-5,12,12,SLATE)
	p.rect(x+12,y-5,10,12,PAPER if registered else GREY)
	if registered:
		for i in 3: p.rect(x+13,y-3+i*3,7-i,1,INK)
		p.rect(x+19,y+4,2,2,TEAL)


const Plinth = preload("res://preview/studio_plinth.gd")


static func _base(p, a:Vector2,b:Vector2,c:Vector2,d:Vector2,depth:int,floor_color:Color) -> void:
	Plinth.paint(p,PackedVector2Array([a,b,c,d]),depth,floor_color)


static func _hermes(p,view:Dictionary,t:float,_pulse:float) -> void:
	_base(p,Vector2(99,77),Vector2(367,67),Vector2(311,185),Vector2(35,198),8,Color("#ab9981"))
	# Oak switchboard modules, hinged desks and chairs share a cable raceway in the raised floor.
	_platform(p,71,133,145,18,8,WOOD,DEEP)
	_tube(p,[81,134,191,134,203,127,234,127,245,114,264,114],4,TEAL)
	var learned:=bool(view.get("product_learned",false))
	for i in 3:
		var x:=80+i*46
		var y:=67-i*3
		_patch_panel(p,x,y,i,learned,t)
		_switch_operator(p,x+10,y+55,[TEAL,PLUM,BRICK][i],t)
		# Number plate and line feed attach to the top of each cabinet.
		p.rect(x+8,y-6,20,4,WOOD)
		p.rect(x+10,y-5,16,2,STONE)
		p.rect(x+13+i*2,y-5,4,1,INK)
	_tube(p,[122,65,123,56,172,54,177,57,213,57,220,64,220,92,247,92],2,WOOD)
	# Real field cable reels, and a distribution frame with a physical slot for each added rack.
	for i in 2:
		var rx:=211+i*14
		var ry:=115-i*7
		p.rect(rx-5,ry+5,13,4,INK)
		_wheel(p,rx,ry,8,WOOD)
		p.line(rx-4,ry-3,rx+4,ry+3,GOLD)
	_platform(p,244,120,78,10,6,GREY,BLUE)
	var racks:=mini(4,1+int(view.get("racks",0)))
	for i in 4:
		var x:=248+i*18
		if i<racks:
			_rack(p,x,85,15,32,t+i)
		else:
			_face(p,[x,117,x+4,115,x+18,115,x+14,117],DEEP)
			p.rect(x+1,113,2,4,TEAL)
	_contacts(p,246,122,8,9,0,view)
	# Service side of the counter. Empty handsets and the red seal stay attached to held seats.
	_platform(p,68,169,99,8,5,STONE,WOOD)
	var out:=int(view.get("policy",{}).get("out",0))
	var seats:=float(view.get("humans",0))+out
	var local_reach:=maxf(1,float(view.get("model",{}).get("human_limit",1))/8.0)
	var total:=ceili(5*sqrt(clampf(seats/local_reach,0,1)))
	var held:=ceili(total*out/seats) if seats>0 else 0
	var users:=total-held
	for i in 5:
		var x:=71+i*19
		p.rect(x+4,148,3,18,BLUE)
		p.rect(x,147,10,3,INK)
		p.rect(x,149,3,3,TEAL if i<users else SLATE)
		p.rect(x+7,149,3,3,TEAL if i<users else SLATE)
		p.rect(x+4,159,4,2,MINT if i<users else BLUE)
	_paid(p,76,176,5,19,view,t,false,users)
	if _bought(view,"egg"):
		_case(p,174,149,14,16,3,BLUE,STONE,DEEP)
		p.rect(176,151,10,8,PAPER)
		p.rect(178,153,6,1,BRICK)
		p.rect(178,156,3,1,WOOD)
		p.rect(177,162,8,2,BRICK if out>0 else GOLD)
		for i in held: p.rect(71+(users+i)*19,155,10,3,BRICK)
	_queue(p,59,188,view,true)
	_cash_counter(p,216,159,36,view,t)
	_person(p,239,153,TEAL,1,t)
	_test_bench(p,316,152,1,view,t)
	# Desk cloth, spare headphones and the cable that the on-duty technician traces.
	_case(p,266,151,14,6,4,RUST,STONE,BLUE)
	p.line(268,150,272,147,INK,2)
	p.line(272,147,276,150,INK,2)
	p.rect(267,150,3,3,BLUE)
	p.rect(275,150,3,3,BLUE)
	_tube(p,[305,157,296,163,275,163,267,154],1,WOOD)


static func _girder(p,x:int,y:int,w:int,h:int) -> void:
	p.rect(x,y,w,2,INK)
	p.rect(x,y+h,w,3,DEEP)
	for i in range(0,w-8,14):
		p.line(x+i,y+1,x+i+7,y+h,SLATE,2)
		p.line(x+i+7,y+h,x+i+14,y+1,FOG,2)


static func _paper_roll(p,x:int,y:int,r:int,width:int) -> void:
	_face(p,[x,y-r,x+width,y-r-width/3,x+width,y+r-width/3,x,y+r],STONE)
	p.line(x,y-r,x+width,y-r-width/3,PAPER,2)
	p.dot(x,y,r,WOOD)
	p.dot(x,y,r-1,PAPER)
	p.dot(x,y,maxi(2,r-3),STONE)
	p.dot(x,y,maxi(1,r-5),PAPER)
	p.dot(x,y,2,INK)


static func _argus(p,view:Dictionary,t:float,_pulse:float) -> void:
	_base(p,Vector2(105,79),Vector2(368,65),Vector2(313,185),Vector2(33,203),12,Color("#9d9583"))
	# Deep cast-iron machinery chassis. Live compute is bolted directly into its accessible face.
	_platform(p,69,160,175,34,21,FOG,BLUE)
	for x in [73,128,193,233]:
		p.rect(x,180,5,6,DEEP)
		p.rect(x-2,184,10,2,INK)
	var installed:=clampi(2+int(view.get("racks",0))*2,2,8)
	for i in 8:
		var x:=75+i*20
		if i<installed:
			_case(p,x,162,17,15,2,INK,FOG,DEEP)
			for j in 2:
				p.rect(x+2,164+j*6,13,4,BLUE)
				p.rect(x+3,165+j*6,6,1,SLATE)
				p.rect(x+11,165+j*6,2,2,MINT if (i+j+int(t))%5 else TEAL)
		else:
			p.rect(x,163,16,13,DEEP)
			p.rect(x,175,17,1,FOG)
			p.rect(x+2,166,2,7,SLATE)
	_contacts(p,77,180,9,17,0,view)
	# Upper deck hung on a triangulated gantry; lower letterpress feeds beneath it.
	for xx in [101,172,247,307]:
		p.rect(xx,82,4,58,DEEP)
		p.rect(xx,83,1,56,FOG)
		p.line(xx+1,111,xx+11,102,SLATE,2)
	_girder(p,100,94,212,9)
	_platform(p,96,91,213,12,4,STONE,BLUE)
	for xx in [103,238]:
		p.rect(xx,46,3,43,BLUE)
		p.line(xx+1,56,xx+11,47,SLATE,2)
	p.rect(103,46,139,3,DEEP)
	# Upper process runs the length of the machine. Sprockets advance hanging emulsion carriers.
	# A light-tight wet processor encloses the supply spool. The developed strip exits to air.
	_case(p,97,53,19,29,6,RUST,BRICK,DEEP)
	p.rect(98,55,16,21,WOOD)
	p.rect(99,78,12,3,DEEP)
	_case(p,216,51,18,16,5,WOOD,STONE,DEEP)
	_wheel(p,115,60,10,BRICK)
	_wheel(p,226,59,8,BRICK)
	p.line(116,50,229,50,SLATE,2)
	p.line(115,69,226,66,WOOD,2)
	for i in 8:
		var x:=120+i*13
		p.rect(x+3,68-i/4,2,4,BLUE)
		var y:=71-i/4
		_photo(p,x,y,9,12,PLUM if i%2 else SLATE)
		if i%3==1:
			p.rect(x+1,y+2,7,7,SLATE)
			_face(p,[x+1,y+9,x+3,y+4,x+5,y+7,x+7,y+5,x+8,y+9],PAPER)
		elif i%3==2:
			p.rect(x+1,y+2,7,7,TEAL)
			p.rect(x+2,y+5,2,4,STONE)
			p.rect(x+5,y+3,2,6,STONE)
	_case(p,101,79,12,10,3,RUST,STONE,BLUE)
	p.rect(103,81,7,4,BRICK)
	p.rect(104,82,4,1,LIT)
	# Upper route turns down a pair of rollers to meet the type line at the registration bed.
	_tube(p,[228,63,242,65,251,75,251,96,232,112,210,119],3,RUST)
	for j in 3:
		var q:=fposmod(t*.35+j*.33,1.)
		var a:=Vector2(248,88).lerp(Vector2(216,117),q)
		p.rect(a.x,a.y,6,4,PAPER)
		p.rect(a.x+1,a.y+1,3,2,SLATE)
	# A specialist at the only violet station can inspect paused or running work from the upper deck.
	_test_bench(p,292,92,2,view,t)
	# Access stairs end on the lower deck, separated from either sheet route.
	for j in 7:
		p.rect(272+j*5,107+j*3,7,2,FOG)
	p.line(270,107,301,128,BLUE,2)
	p.line(270,97,302,118,BLUE)
	for j in 4: p.rect(270+j*10,97+j*7,1,10,BLUE)
	# On the near floor a stock roll unwinds into jaws, then warm freshly inked lead into the proof table.
	_case(p,70,150,17,5,4,WOOD,STONE,BLUE)
	_face(p,[70,150,74,133,78,131,82,135,86,150,82,150,77,138,74,150],BLUE)
	_paper_roll(p,75,131,11,15)
	_face(p,[73,142,88,140,102,131,107,133,86,145,74,146],PAPER)
	_letterpress(p,98,143,t)
	# Ink reservoirs and the heavier rubber impression roller sit on the working bed.
	_case(p,104,119,17,6,4,PLUM,SLATE,DEEP)
	for j in 3:
		p.rect(106+j*5,116,3,4,DEEP)
		p.rect(106+j*5,116,3,1,[BRICK,TEAL,PLUM][j])
	p.line(128,131,139,125,BLUE,5)
	p.dot(129,131,3,INK)
	p.dot(129,131,1,STONE)
	for j in 2:
		_case(p,149+j*20,130-j,16,6,5,DEEP,STONE,BLUE)
		for k in 4: p.rect(151+j*20+k*3,127-j,2,3,INK)
	p.line(143,135,179,128,WOOD,3)
	p.line(145,133,183,126,PAPER,2)
	_platform(p,184,132,48,8,5,STONE,WOOD)
	_person(p,173,149,BRICK,0,t)
	_person(p,223,120,TEAL,0,t)
	var learned:=bool(view.get("product_learned",false))
	_plate_result(p,193,124,learned)
	p.line(175,140,187,130,WOOD,2)
	p.rect(184,128,9,4,PAPER)
	p.line(221,111,214,119,TEAL,2)
	if learned:
		_case(p,216,130,12,7,3,TEAL,PAPER,WOOD)
		for j in 2: p.rect(217,132+j*2,9,1,STONE)
	# Buyers along the physical loading balcony collect finished quires from the line.
	_platform(p,258,155,55,9,5,STONE,WOOD)
	_paid(p,260,152,8,7,view,t,true)
	_queue(p,258,177,view,true)
	_cash_counter(p,237,156,28,view,t)
	if _bought(view,"strike"):
		_case(p,253,145,12,9,3,TEAL,STONE,DEEP)
		p.line(259,145,266,137,INK,2)
		p.rect(264,137,6,3,GOLD)
		for j in 3:
			p.rect(241+j*4,162-j*3,7,3,PAPER)
			p.rect(245+j*4,163-j*3,2,1,GOLD)


static func _sample_carrier(p,x:int,y:int,shape:int,color:Color) -> void:
	# Here the pieces are working samples: three familiar material tests on a calibrated fixture.
	_case(p,x-5,y-1,12,3,3,SLATE,STONE,DEEP)
	match shape%3:
		0: # Span. Two abutments with clear space beneath.
			p.rect(x-2,y-5,2,4,color)
			p.rect(x+4,y-5,2,4,color)
			p.rect(x-3,y-7,10,3,color)
		1: # Stepped counterweight.
			p.rect(x-3,y-4,8,3,color)
			p.rect(x,y-7,5,3,color)
			p.rect(x+2,y-9,3,2,color)
		2: # Split column leaves one reading on each foot.
			p.rect(x-3,y-6,3,5,color)
			p.rect(x+3,y-9,3,8,color)


static func _prediction_line(p,x:int,y:int,w:int,alt:bool,learned:bool,t:float) -> void:
	var mark:=TEAL if alt else BRICK
	# Long removable bed with spoked drive, rollers, indexed carrier dogs and its own readout.
	_platform(p,x,y,w,14,10,SLATE,BLUE)
	_face(p,[x+4,y-1,x+16,y-8,x+w+9,y-8,x+w-3,y-1],DEEP)
	p.line(x+5,y-1,x+w-5,y-1,STONE,2)
	p.line(x+16,y-8,x+w+8,y-8,FOG,2)
	for i in range(9,w-4,7): p.line(x+i,y-2,x+i+8,y-7,SLATE)
	p.rect(x+3,y+3,w-7,2,mark)
	for i in 4:
		var xx:=x+10+i*int((w-25)/3)
		_wheel(p,xx,y+9,4,FOG)
	for j in 3:
		var xx:=x+12+int(fposmod(t*4+j*39+(17 if alt else 0),w-19))
		_sample_carrier(p,xx,y-5,j+(1 if alt and learned else 0),mark)
	# Two small presses in each branch exercise the sample under different constraints.
	for j in 2:
		var gx:=x+24+j*46
		var h:=28 if (alt or j==0) else 19
		# Rear upright with threaded braces, front post bolted into the base.
		_case(p,gx+12,y-h-5,5,h,4,SLATE,FOG,BLUE)
		_case(p,gx,y-h+1,5,h,3,BLUE,FOG,DEEP)
		p.rect(gx-2,y-2,10,3,DEEP)
		var span:=19 if alt else 16
		_case(p,gx-2,y-h-1,span,7,10,mark,STONE,DEEP)
		p.rect(gx,y-h,span-5,2,mark.lightened(.3))
		if alt:
			# Hydraulic jacking station: threaded ram, shoe and local pressure wheel.
			p.rect(gx+8,y-h+6,5,7,DEEP)
			p.rect(gx+9,y-h+7,2,8+int((sin(t*2+j)+1)*2),STONE)
			var foot:=y-h+16+int((sin(t*2+j)+1)*2)
			p.rect(gx+6,foot,10,3,TEAL)
			p.dot(gx+2,y-h+10,4,INK)
			p.dot(gx+2,y-h+10,2,FOG)
		else:
			# Reference station carries a lateral feeler and a hanging counterweight.
			p.rect(gx+9,y-h+6,2,7,WOOD)
			_case(p,gx+6,y-h+13,7,5,2,WOOD,STONE,DEEP)
			p.line(gx+3,y-10,gx+12,y-7,SLATE,2)
	var end:=x+w-10
	_case(p,end,y-21,18,19,5,DEEP,STONE,BLUE)
	p.rect(end+2,y-19,14,11,PAPER)
	p.rect(end+3,y-17,2,2,FOG)
	p.rect(end+12,y-17,2,2,BRICK)
	p.line(end+8,y-10,end+(12 if alt and learned else 5),y-16,WOOD,2)
	p.rect(end+2,y-6,12,2,mark)


static func _prometheus(p,view:Dictionary,t:float,_pulse:float) -> void:
	_base(p,Vector2(105,74),Vector2(369,63),Vector2(313,187),Vector2(30,202),14,Color("#a49f8a"))
	# Rigid load frame joins two full-length dry test lanes, set at different depths.
	_platform(p,73,141,164,43,13,GREY,BLUE)
	for x in [76,122,167,216]:
		p.rect(x,153,8,8,DEEP)
		p.rect(x-2,159,13,3,INK)
	# A common lift supplies identical indexed material specimens to the two production runs.
	_case(p,87,74,23,37,9,BLUE,STONE,DEEP)
	p.rect(88,75,21,26,INK)
	for j in 4: _sample_carrier(p,97,79+j*6,j,STONE)
	p.rect(86,108,27,3,GOLD)
	p.rect(89,71,3,32,SLATE)
	p.rect(107,67,3,35,SLATE)
	p.line(89,71,108,67,STONE,2)
	_tube(p,[106,98,117,93,125,81,143,81],3,SLATE)
	_tube(p,[99,104,98,117,89,125,98,129],3,SLATE)
	# Upper line transcribes the reference case. Lower line tests a change on the same fixture.
	var learned:=bool(view.get("product_learned",false))
	_prediction_line(p,128,88,128,false,false,t)
	_prediction_line(p,89,135,137,true,learned,t)
	# Tension rods, one physical selector and a crossfeed gantry allow a reference to re-enter the line.
	_girder(p,138,105,102,5)
	_case(p,105,113,15,8,5,WOOD,STONE,DEEP)
	p.line(113,114,119 if learned else 108,104,GOLD,3)
	p.dot(119 if learned else 108,104,2,INK)
	if learned:
		_tube(p,[229,124,243,115,243,104,247,101],2,TEAL)
		for j in 2:
			_case(p,226+j*8,143,6,5,2,STONE,PAPER,BLUE)
			p.rect(227+j*8,144,4,1,TEAL)
	# The cool-side hardware uses full-height cartridges and a segmented service elbow.
	_tube(p,[248,88,258,88,267,97,286,97],4,TEAL)
	_platform(p,276,128,59,9,6,GREY,BLUE)
	var racks:=clampi(1+int(view.get("racks",0)),1,3)
	for i in 3:
		var x:=277+i*18
		if i<racks:
			_rack(p,x,87,16,38,t+i)
			_case(p,x,84,16,4,5,TEAL,MINT,BLUE)
			for k in 3: p.line(x+1+k*4,83,x+4+k*4,81,SLATE)
		else:
			p.rect(x,125,15,2,TEAL)
			p.rect(x+1,122,2,4,BLUE)
	_contacts(p,276,130,8,7,0,view)
	# A single research branch has a removable specimen socket outside either production lane.
	_tube(p,[229,146,251,146,258,152,275,152],2,SLATE)
	_test_bench(p,290,158,3,view,t)
	# A commissioning technician wheels a reference crate to the paid counter.
	_person(p,175,157,TEAL,1,t)
	_case(p,181,150,12,8,5,WOOD,STONE,RUST)
	p.rect(184,151,3,6,PAPER)
	p.rect(180,158,15,2,DEEP)
	p.dot(182,161,2,INK)
	p.dot(193,161,2,INK)
	# Customers occupy a two-level observation deck. Each counter has both output case slips in reach.
	for row in 2:
		var x:=69-row*10
		var y:=169+row*10
		_platform(p,x,y,95,8,4,STONE,WOOD)
		var filled:=_paid_groups(view,10)
		for i in 10:
			var xx:=x+4+i*9
			p.rect(xx,y-4,6,2,BLUE)
			if i<filled:
				_tiny_person(p,xx,y-1,i+row)
				p.rect(xx+3,y-6,3,2,MINT if i%2 else PAPER)
	_queue(p,49,191,view,true)
	_cash_counter(p,207,173,30,view,t)
	if _bought(view,"meter"):
		# Contract metering: the two physical outputs share a rated billing gauge and a punch.
		_case(p,240,145,14,18,4,TEAL,STONE,BLUE)
		p.dot(247,151,5,INK)
		p.dot(247,151,4,PAPER)
		p.line(247,151,249,148,WOOD)
		p.rect(243,158,9,3,GOLD)
		_tube(p,[242,160,235,161,229,168,220,168],2,WOOD)
		p.rect(210,169,6,2,GOLD)
