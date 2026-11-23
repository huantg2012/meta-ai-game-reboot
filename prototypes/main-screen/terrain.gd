extends "res://pixel_scene.gd"
## Each scene changes what is visible from the persistent terminal signal.

const VOID := Color("#10142a")
const NIGHT := Color("#121935")
const STONE := Color("#364569")
const BLUE := Color("#7aa3d5")
const NAVY := Color("#222d4b")
const DUSK := Color("#4f4164")
const RUST := Color("#eb9965")
const LAND := Color("#476d8b")


func paint() -> void:
	for band in range(68):
		var tint := DUSK.lerp(Color("#17506a"), float(rank) / 9)
		rect(0, 59 + band * 4, 640, 4, VOID.lerp(tint, pow(sin(band / 68.0 * PI), 2) * 0.77))
	for i in range(110):
		var p := Vector2(seeded(i, 7) * 640, 62 + seeded(i, 23) * 251)
		dot(p, ink(BLUE, 0.17 + seeded(i, 87) * 0.2), 1 + int(i % 17 == 0))
	if rank <= 1:
		_interior()
	elif rank <= 5:
		_landscape()
	elif rank == 6:
		_jurisdiction()
	elif rank == 7:
		_observations()
	elif rank == 8:
		_planet(Vector2(328, 213), 111)
	else:
		_focus()
	draw_service_lights(Vector2(269,315),Vector2(9,0),CYAN)
	if effect != -1 and pulse() > 0.0:
		var p := Vector2(328, 218)
		var color := signal_color()
		if effect == 0:
			path([Vector2(70, 285), Vector2(197, 285), Vector2(245, 260), p], ink(color, pulse()), 3)
			light(Vector2(70, 285), color, 4)
		elif effect == 1:
			for i in range(7):
				var route: Array[Vector2] = [Vector2(60 + i * 83, 308), Vector2(192 + i * 39, 264), p]
				travel(route, 2, ink(color, pulse()), 0.86)
		elif effect == 2:
			travel([p, Vector2(400, 213), Vector2(485, 243), Vector2(596, 243)], 7, color, 0.62)
		elif effect == 3:
			ellipse(p, 28 + age * 182, 15 + age * 76, -0.16, ink(color, pulse()), 2)
			ellipse(p, 16 + age * 144, 10 + age * 53, -0.16, ink(CYAN, pulse() * 0.7), 1)


func _interior() -> void:
	var hall := rank == 1
	rect(78, 108, 476, 174, NAVY)
	rect(81, 109, 470, 142, Color("#212744"))
	rect(81, 109, 470, 5, BLUE.darkened(0.55))
	for index in range(10):
		rect(105+index*47, 115, 1, 164, STONE)
		rect(107+index*47, 128, 3, 21, DUSK)
	for i in range(4):
		var y := 133 + i * 27.0
		rect(91, y, 455, 1, ink(BLUE, 0.13))
	shape([Vector2(78, 251), Vector2(550, 251), Vector2(634, 327), Vector2(7, 327)], NIGHT)
	for i in range(7):
		line(Vector2(312 + (i - 3) * 56, 252), Vector2(310 + (i - 3) * 91, 327), STONE)
	for i in range(5):
		rect(40 - i * 7, 255 + i * i * 3, 553 + i * 14, 1, STONE)
	if hall:
		for i in range(6):
			_terminal(Vector2(115 + i * 80, 236 + abs(i - 2) * 11), 0.62, i)
		var a: Array[Vector2] = [Vector2(116, 222), Vector2(224, 165), Vector2(380, 165), Vector2(484, 224)]
		path(a, ink(CYAN, 0.52))
		travel(a, 4, CYAN, 0.32)
		a.reverse()
		travel(a, 3, AMBER, 0.33)
	else:
		_terminal(Vector2(311, 262), 1.85, 0)
		rect(84,208,28,73,Color("#1b2439"))
		rect(86,209,24,63,STONE.darkened(0.18))
		rect(101,211,5,59,NAVY)
		for i in range(7):
			rect(91,215+i*7,13,2,ink(BLUE,0.25))
			if i < int(relative("capacity") * 15):
				light(Vector2(94,215+i*7),CYAN,2)
		for i in range(7):
			rect(456+i*12,131,8,79,ink(RUST,0.055+seeded(i,32)*0.055))
		var single: Array[Vector2] = [Vector2(128, 294), Vector2(219, 293), Vector2(248, 256), Vector2(311, 240)]
		path(single, ink(AMBER, 0.5), 2)
		travel(single, 3, CYAN)
		rect(223, 149, 157, 21, Color("#121931"))
		for i in range(1 + roundi(volume("humans", 2.5) * 9)):
			rect(235 + i * 12, 158, 8, 3, ink(CYAN, 0.27 + (i % 3) * 0.2))
		rect(359, 157, 6, 5, ink(AMBER, 0.6 + sin(clock * 5) * 0.3))


func _terminal(p: Vector2, s: float, offset: int) -> void:
	rect(p.x - 39*s, p.y, 88*s, 4*s, STONE)
	rect(p.x - 35*s, p.y + 3*s, 3*s, 17*s, NAVY)
	rect(p.x + 42*s, p.y + 3*s, 4*s, 17*s, NAVY)
	rect(p.x + 10*s, p.y - 31*s, 28*s, 22*s, BLUE.darkened(0.42))
	rect(p.x + 12*s, p.y - 29*s, 23*s, 17*s, NIGHT)
	rect(p.x + 15*s, p.y - 23*s, (11+sin(clock * 5 + offset)*4)*s, 2*s, CYAN)
	rect(p.x + 20*s, p.y - 9*s, 7*s, 9*s, STONE)
	rect(p.x - 23*s, p.y - 27*s, 8*s, 11*s, AMBER.darkened(0.22))
	rect(p.x - 26*s, p.y - 16*s, 12*s, 22*s, Color("#9a5a70"))
	rect(p.x - 21*s, p.y + 6*s, 16*s, 3*s, Color("#573a56"))


func _landscape() -> void:
	if rank == 2:
		_disk(Vector2(479, 129), 41, Color("#eb9188"))
	if rank == 3:
		_disk(Vector2(478, 128), 43, Color("#ff9c73"))
	for band in range(4):
		var surface: Array[Vector2] = [Vector2(0, 329)]
		for i in range(33):
			var h := 173 + band * 29 + (seeded(i, band+3) - 0.5) * (39 - band*3)
			surface.append(Vector2(i * 20, h))
		surface.append(Vector2(640, 329))
		shape(surface, [DUSK.darkened(0.48), NAVY, NIGHT.lightened(0.05), NIGHT.darkened(0.25)][band])
	var building_count: int = [0, 0, 11, 20, 28, 39][rank]
	for i in range(building_count):
		var x := 25 + i * 589.0 / building_count
		var floor_y := 275 + seeded(i, 2) * 28
		var h := 16 + seeded(i, 40) * (rank * 9)
		var w := 11 + seeded(i, 30) * (35 if rank == 2 else 15)
		_building(x, floor_y, w, h, i)
	if rank == 2:
		for i in range(5):
			var drop: Array[Vector2] = [Vector2(65 + i * 105, 193), Vector2(140 + i * 76, 238), Vector2(319, 288)]
			path(drop, ink(CYAN if i % 2 == 0 else AMBER, 0.58))
			travel(drop, 3, CYAN if i % 2 == 0 else AMBER)
	if rank == 3:
		for branch in range(4):
			var bends: Array[Vector2] = [Vector2(139, 286), Vector2(232, 246), Vector2(369, 231 - branch * 33), Vector2(552, 171 - branch * 16)]
			path(bends, ink(AMBER, 0.7 if branch == 1 else 0.22), 2)
			if branch == 1:
				travel(bends, 6, AMBER)
	if rank >= 4:
		for i in range(3 if rank==4 else 7):
			var center := Vector2(51 + i * (232.0 if rank==4 else 89),273 - seeded(i,13)*19)
			_building(center.x,center.y,27+seeded(i,31)*20,45+seeded(i,14)*58,i+70)
			rect(center.x+11,center.y-59,3,38,ink(AMBER,0.58))
			line(center-Vector2(25,5),center+Vector2(60,6),ink(AMBER,0.38),2)
		for layer in range(1 + maxi(1, agents())):
			var y := 301 - layer * (28.0 if rank==4 else 34.0)
			var route: Array[Vector2] = [Vector2(30, y+11), Vector2(111, y+11), Vector2(191, y-9), Vector2(445, y-9), Vector2(526, y+11), Vector2(615, y+11)]
			var col := CYAN if layer == 0 else LILAC
			var active := layer <= agents()
			path(route, ink(col, 0.68 if active else 0.17), 2)
			if active:
				travel(route, 7 + floori(volume("revenue") * 5), col, 0.26 + layer * 0.07)
		if rank == 4:
			light(Vector2(274, 263), AMBER, 6)
		else:
			line(Vector2(194, 232), Vector2(194, 294), ink(LILAC, 0.58), 3)
			line(Vector2(446, 232), Vector2(446, 294), ink(LILAC, 0.58), 3)
			for i in range(6):
				var p := Vector2(94+i*90,204+((i+1)%2)*19)
				var bridge: Array[Vector2] = [p+Vector2(-24,52),p+Vector2(-24,13),p,p+Vector2(42,0),p+Vector2(55,19),p+Vector2(55,51)]
				path(bridge,ink(LILAC,0.45),3)
				if (i < 3 and agents() >= 1) or agents() >= 2:
					travel(bridge,3,LILAC,0.23+i*0.018)
	light(Vector2(320, 287), AMBER, 4)


func _disk(p: Vector2, radius: int, color: Color) -> void:
	for y in range(-radius, radius, 2):
		var x := roundf(sqrt(radius * radius - y * y))
		if y < radius * 0.3 or y % 6 == 0:
			rect(p.x - x, p.y + y, x * 2, 2, color.darkened(0.22 + y / 180.0))


func _building(x: float, y: float, w: float, h: float, index: int) -> void:
	rect(x + w, y-h+4, w*0.24, h-4, NAVY)
	rect(x, y-h, w, h, STONE if index % 3 == 0 else NAVY.lightened(0.13))
	rect(x, y-h, w, 2, BLUE.darkened(0.28))
	for row in range(floori(h / 6)):
		for col in range(maxi(1, floori(w / 7))):
			var key := row * 11 + col
			var threshold := 0.15 + volume("humans") * 0.74
			if seeded(key, index) < threshold:
				rect(x + 2 + col * 7, y - h + 4 + row * 6, 3, 2, ink(RUST if index % 4 == 0 else BLUE, 0.49))


func _jurisdiction() -> void:
	_disk(Vector2(430,147),73,Color("#6db8b6"))
	for row in range(4):
		var y := 152+row*46.0
		var x := 121-row*24.0
		var top: Array[Vector2] = [Vector2(x,y),Vector2(x+392,y-16),Vector2(x+442,y+14),Vector2(x+49,y+31)]
		shape([top[3],top[2],top[2]+Vector2(0,9),top[3]+Vector2(0,9)],NAVY)
		shape(top,NAVY.lerp(LAND,0.21+row*0.1))
		path([top[0],top[1],top[2],top[3],top[0]],ink(CYAN,0.5),2)
		for column in range(9):
			var block := top[0].lerp(top[1],(column+0.5)*0.11)+Vector2(11,17)
			_building(block.x,block.y,15+seeded(column,row)*18,10+seeded(column,row+4)*25,column+row*9)
		travel([top[0],top[3],top[2]],10,CYAN,0.23+row*0.07)
	for index in range(3):
		var center := Vector2(176+index*151,238+index*14.0)
		var gate: Array[Vector2] = [center+Vector2(-35,47),center+Vector2(-35,-47),center+Vector2(-20,-61),center+Vector2(20,-61),
			center+Vector2(36,-45),center+Vector2(36,40)]
		path(gate,STONE.darkened(0.24),12)
		path(gate,BLUE,2)
		light(center+Vector2(0,-59),AMBER,4)


func _observations() -> void:
	var center := Vector2(270,155)
	_planet(center,61)
	for depth in range(5):
		var p := center+Vector2(21*depth,39+depth*32)
		_slice(p,121-depth*13,21-depth*2,depth)
		var connector: Array[Vector2] = [p+Vector2(117-depth*12,6),Vector2(455+depth*13,p.y+10),Vector2(455+depth*13,113+depth*8)]
		path(connector,ink(CYAN,0.48))
		travel(connector,3,CYAN,0.28)
		rect(449+depth*13,111+depth*8,9,4,ink(AMBER,0.78))


func _slice(p: Vector2, rx: float, ry: float, seed: int) -> void:
	ellipse(p+Vector2(0,5),rx,ry,0,ink(NAVY.darkened(0.43),0.94),8)
	for y in range(-int(ry),int(ry)+1,2):
		var span := rx * sqrt(maxf(0,1-pow(y/ry,2)))
		for x in range(-int(span),int(span),3):
			var relief := sin((x+seed*22)*0.043)+sin((y+x*0.22)*0.44)+sin((x-y)*0.21)*0.28
			var col := LAND.lerp(BLUE,clampf(relief*0.25,0,0.64)) if relief>0.43 else NAVY
			dot(p+Vector2(x,y),col.darkened(0.06+seed*0.045),3)
	ellipse(p,rx,ry,0,ink(CYAN,0.62),1)
	for i in range(5):
		light(p+Vector2((seeded(i,seed)-0.5)*rx*1.45,(seeded(i+4,seed)-0.5)*ry),AMBER,2)


func _planet(center: Vector2, radius: float) -> void:
	ellipse(center, radius * 2.17, radius * 0.39, -0.21, ink(BLUE, 0.44), 2)
	ellipse(center, radius * 1.86, radius * 0.62, 0.27, ink(CYAN, 0.48), 1)
	circle(center, radius+6, ink(BLUE, 0.43))
	circle(center, radius+2, Color("#546ca0"))
	for local_y in range(-int(radius), int(radius), 2):
		var span := sqrt(radius*radius - local_y*local_y)
		for local_x in range(-floori(span), floori(span), 2):
			var relief := sin(local_x*0.051+local_y*0.018) + sin(local_y*0.055-local_x*0.03) + sin(local_x*0.1+local_y*0.1)*0.28
			var albedo := LAND if relief > 0.41 else Color("#172f55")
			var illumination := clampf(0.78 - local_y / (radius*3.4) - local_x / (radius*3.8), 0.19, 1)
			dot(center+Vector2(local_x, local_y), albedo.darkened(1 - illumination), 2)
	for i in range(30):
		var p := Vector2((seeded(i, 2)-0.5)*radius*1.7,(seeded(i, 18)-0.5)*radius*1.6)
		if p.length() < radius * 0.92 and i < 9 + volume("humans")*24:
			light(center+p, AMBER if i % 3 else CYAN, 2)
	ellipse(center, radius * 2.17, radius * 0.39, -0.21, ink(CYAN, 0.8), 2, PI)
	light(center + Vector2(-radius*0.33, radius*0.28), AMBER, 4)


func _focus() -> void:
	var anchor := Vector2(400,187)
	var world := Vector2(250,206)
	for band in range(9):
		var y := 76+band*28.0
		var far := Vector2(18,y)
		var near := Vector2(600,y)
		var tint := CYAN.lerp(LILAC,band/8.0)
		shape([far,Vector2(143,y+10),anchor,Vector2(143,y+16)],ink(tint,0.07))
		shape([anchor,Vector2(512,y+16),near,Vector2(512,y+23)],ink(tint,0.07))
		path([far,Vector2(143,y+10),anchor,Vector2(512,y+16),near],ink(tint,0.25))
	circle(world,116,ink(BLUE,0.18))
	circle(world,113,ink(CYAN,0.41),false,2)
	for layer in range(7):
		var offset := -92+layer*30.5
		var radius := sqrt(116*116-offset*offset)
		var slide := 22*sin(layer*0.89+0.59)
		var p := world+Vector2(slide,offset)
		_slice(p,radius,radius*0.18+4,layer)
		var seam: Array[Vector2] = [p+Vector2(radius*0.74,4),Vector2(351,p.y+12),anchor]
		path(seam,ink(AMBER,0.56))
		travel(seam,2,AMBER,0.27+layer*0.04)
	for i in range(6):
		var far := Vector2(465+(i%2)*65,100+floori(i/2.0)*69+(i%2)*41)
		var frame := Color("#182a48")
		rect(far.x-23,far.y-13,47,27,frame)
		if i < 3:
			_building(far.x-18,far.y+10,8,11+i*2,i)
			_building(far.x-6,far.y+10,8,7+i*3,i+3)
			_building(far.x+6,far.y+10,9,12+i*2,i+9)
		elif i==3:
			rect(far.x-12,far.y-6,24,11,STONE)
			rect(far.x-8,far.y-3,16,5,NIGHT)
			rect(far.x-5,far.y-1,9,1,CYAN)
		else:
			ellipse(far,17,8,-0.2,ink(BLUE,0.69),1)
			light(far,CYAN,2)
		line(far-Vector2(23,13),far+Vector2(24,-13),ink(CYAN,0.49))
		path([anchor,Vector2(444,far.y+6),far-Vector2(24,0)],ink(CYAN,0.44))
	for radius in [19,13,9]:
		circle(anchor,radius,ink(CYAN,0.16+0.09*(19-radius)),false,1)
	light(anchor-Vector2(2,2),PAPER,6)
