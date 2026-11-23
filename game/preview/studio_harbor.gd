extends RefCounted
## Native 400 × 230 waterfront stage. All gestures use the economic snapshot.

const INK := Color("#142330")
const DEEP := Color("#243947")
const SLATE := Color("#47657a")
const SEA := Color("#385f70")
const TIDE := Color("#649094")
const FOAM := Color("#a6beb0")
const OXIDE := Color("#874f43")
const CLAY := Color("#b97559")
const PAINT := Color("#dba775")
const WHEAT := Color("#e6be81")
const IRON := Color("#53565c")
const GOLD := Color("#ffcf73")
const MINT := Color("#7dd8c2")
const VIOLET := Color("#b39bc8")
const PLUM := Color("#705b7d")


static func paint(p, level: int, view: Dictionary, t: float, pulse: float) -> void:
	var sky := Color("#9b9291") if level == 4 else Color("#a08182")
	if level == 6:
		sky = Color("#859b97")
	_horizon(p, sky, level, t)
	match level:
		4: _docks(p, view, t, pulse)
		5: _bay(p, view, t, pulse)
		6: _estuary(p, view, t, pulse)


static func _shape(p, x: float, y: float, coords: Array, color: Color) -> void:
	var points: Array = []
	for i in range(0, coords.size(), 2):
		points.append(Vector2(roundf(x + coords[i]), roundf(y + coords[i + 1])))
	p.poly(points, color)


static func _horizon(p, sky: Color, level: int, t: float) -> void:
	var low := Color("#e4bc91") if level != 6 else Color("#d7c9a6")
	for band in range(8):
		p.rect(0, band * 11, 400, 11, sky.lerp(low, band / 7.0))
	var sun_x: int = [290, 306, 74][level - 4]
	var sun_y := 45 if level == 4 else 49
	p.dot(sun_x, sun_y, 20 if level == 5 else 15, Color("#f1d3a1"))
	for cloud in [[18, 22, 22], [43, 20, 35], [142, 33, 31], [262, 19, 37], [329, 29, 43]]:
		var cx: int = cloud[0] + int(t * 0.4) % 6
		p.rect(cx, cloud[1], cloud[2], 1, sky.lerp(low, 0.82))
		p.rect(cx + 5, cloud[1] - 2, int(cloud[2] * 0.43), 2, sky.lerp(low, 0.60))
	_shape(p, 0, 0, [0,75, 0,67, 27,61, 46,63, 74,54, 100,63, 126,60, 144,65, 180,53, 207,62, 230,56, 263,63, 298,55, 332,62, 366,52, 400,61, 400,83], sky.lerp(SLATE, 0.28))
	_shape(p, 0, 0, [0,80, 0,70, 29,69, 64,73, 93,63, 118,69, 147,65, 168,71, 207,66, 241,72, 274,63, 313,69, 344,62, 369,67, 400,64, 400,82], sky.lerp(SLATE, 0.61))
	for group in [[9, 67, 5], [54, 72, 4], [115, 69, 4], [223, 67, 6], [304, 69, 3], [354, 66, 6]]:
		for i in range(group[2]):
			var h: int = 2 + (i * 3 + group[0]) % 6
			p.rect(group[0] + i * 4, group[1] - h, 3 if i % 2 == 1 else 2, h, sky.lerp(SLATE, 0.8))
	p.rect(0, 75, 400, 155, SEA)
	# Broken horizontal reflections widen toward the viewer.
	for j in range(16):
		var span := 6 + int(j * 1.4)
		var shine := TIDE.lerp(low, 0.4 if j < 9 else 0.21)
		var rx := sun_x - span / 2 + roundi(sin(j * 2.9 + t * 0.5) * (2 + j/3))
		p.rect(rx, 77+j*4, span, 1, shine)
	for i in range(34):
		var wx := (i * 47 + (i % 4) * 14) % 394
		var wy := 80 + (i * 13) % 139
		var offset := roundi(sin(t * 1.15 + i) * 2)
		p.rect(wx + offset, wy, 4 + i % 12, 1, TIDE)
		if i % 3 == 0:
			p.rect(wx + 3 + offset, wy + 2, 3, 1, TIDE)


## Front and right faces share a single roof and footing, so one module reads as a solid.
static func _block(p, x: int, y: int, w: int, d: int, h: int, face: Color, roof: Color, side: Color) -> void:
	p.rect(x, y - h, w, h, face)
	_shape(p, x, y-h, [0,0, d,-d, w+d,-d, w,0], roof)
	_shape(p, x+w, y-h, [0,0, d,-d, d,h-d, 0,h], side)


static func _quay(p, outline: Array, thickness: int, top: Color) -> void:
	_shape(p, 0, thickness + 2, outline, DEEP)
	_shape(p, 0, thickness, outline, IRON)
	_shape(p, 0, 2, outline, SLATE.lerp(TIDE, 0.45))
	_shape(p, 0, 0, outline, top)


static func _worker(p, x: int, y: int, coat: Color, robot: bool = false) -> void:
	p.rect(x, y - 5, 3, 2, PLUM if robot else PAINT)
	p.rect(x - 1, y - 3, 4, 3, coat)
	p.rect(x, y, 1, 2, INK)
	p.rect(x+2, y, 1, 2, INK)
	if robot:
		p.rect(x + 1, y - 5, 2, 1, MINT)


static func _street(p, x: int, y: int, n: int, tiny: bool, paid: int) -> void:
	for i in range(n):
		var px := x + i * (6 if tiny else 10)
		var py := y + (i % 3) * 2
		var w := 4 if tiny else 7
		var h := 4 + (i * 3) % (4 if tiny else 8)
		_block(p, px, py, w, 2 if tiny else 3, h, IRON if i % 2 == 0 else OXIDE, PAINT if i%3==0 else SLATE, DEEP)
		if i < paid:
			p.rect(px + 1, py - h + 1, 1 if tiny else 2, 1, WHEAT)
		if not tiny and i % 3 == 1:
			p.rect(px + w - 1, py-h-4, 1, 3, DEEP)


static func _compute(p, x: int, y: int, view: Dictionary, t: float, pulse: float, tiny: bool = false) -> void:
	var width := 7 if tiny else 12
	var height := 5 if tiny else 9
	var pitch := width + 2
	var expanded := mini(3, int(view.get("racks", 0)))
	var n := 2 + expanded
	var free_fraction := float(view.get("free", 0.0)) / maxf(1.0, float(view.get("capacity", 1.0)))
	for i in range(5):
		var px := x + i * pitch
		_block(p, px, y, width, 3, 2, IRON, SLATE, DEEP)
		if i >= n:
			p.rect(px + 2, y - 3, width - 3, 1, TIDE)
			continue
		_block(p, px, y - 2, width, 3, height, DEEP, TIDE, INK)
		for slit in range(2):
			p.rect(px + 2, y - height + slit * 3, width - 3, 1, MINT if free_fraction > 0.01 or slit == 0 else TIDE)
		if i == n-1 and view.get("pulse_kind", "") == "rack" and pulse > 0:
			p.rect(px, y - height - 5, width, 1, GOLD)
		if int(t*2) % n == i:
			p.rect(px + 1, y - 3, 1, 1, WHEAT)


static func _lab(p, x: int, y: int, view: Dictionary, t: float, compact: bool = false) -> void:
	var w := 14 if compact else 21
	var running := bool(view.get("running", false))
	_block(p, x, y, w, 4, 5, PLUM, VIOLET, DEEP)
	p.rect(x + 2, y - 13, 2, 8, IRON)
	p.rect(x + w - 3, y - 13, 2, 8, IRON)
	var close := 0 if running else 3
	p.line(x + 2, y-13, x + 6 - close, y-18 + close, VIOLET, 2)
	p.line(x + w-2, y-13, x + w - 6 + close, y-18 + close, VIOLET, 2)
	if running:
		p.rect(x+w/2-2, y-15, 4, 7, VIOLET)
		p.rect(x+1+(int(t*5) % (w-3)), y-3, 2, 1, GOLD)
	else:
		p.rect(x + w/2-1, y-8, 3, 2, SLATE)


static func _clearing(p, x: int, y: int, view: Dictionary, t: float) -> void:
	_block(p, x, y, 23, 5, 12, OXIDE, PAINT, DEEP)
	p.rect(x+3, y-10, 16, 6, INK)
	p.rect(x+4, y-9, 14, 2, WHEAT)
	p.rect(x+3, y-4, 17, 1, CLAY)
	var full := clampi(roundi(log(1.0+float(view.get("cash", 0.0))) / 7.0), 1, 6)
	for i in range(full):
		p.rect(x+3 + i*2, y-4 - (i%3), 2, 1, GOLD)
	if float(view.get("revenue", 0)) > 0:
		var s := int(t * 6.0) % 8
		_shape(p, x+12, y-7, [0,0, 5,0, 5,2+s, 10,2+s, 10,4+s, 3,4+s, 3,2, 0,2], GOLD)


static func _girder(p, a: Vector2, b: Vector2, thickness: float, side: Color, lit: Color) -> void:
	var dir := a.direction_to(b)
	var norm := Vector2(-dir.y, dir.x) * thickness * 0.5
	p.poly([a - norm, b - norm, b + norm, a + norm], side)
	p.line(a.x - norm.x, a.y - norm.y, b.x - norm.x, b.y - norm.y, lit, 2)
	p.line(a.x + norm.x, a.y + norm.y, b.x + norm.x, b.y + norm.y, INK, 1)
	var spans := maxi(2, int(a.distance_to(b) / 9))
	for i in range(spans):
		var from := a.lerp(b, float(i)/spans) + norm * 0.68
		var to := a.lerp(b, float(i+1)/spans) - norm * 0.68
		p.line(from.x, from.y, to.x, to.y, lit, 1)


static func _pivot(p, at: Vector2, radius: int, lit: Color, side: Color) -> void:
	p.dot(at.x, at.y+1, radius+1, INK)
	p.dot(at.x, at.y, radius, lit)
	p.dot(at.x+1, at.y+1, maxi(2, radius-2), side)
	p.rect(at.x, at.y, 2, 1, WHEAT)


static func _hull(p, x: int, y: int, scale_factor: int, accent: Color) -> void:
	var w := 8*scale_factor
	_shape(p, x, y, [0,0, w,0, w-2,3, 3,3], INK)
	p.rect(x+2, y, w-3, 1, accent)
	p.rect(x+w/3, y-3, 4, 3, PAINT)
	p.rect(x+w/3+1, y-3, 2, 1, DEEP)


static func _docks(p, v: Dictionary, t: float, pulse:float) -> void:
	var humans := roundi(log(1.0 + float(v.get("humans",0))) / 2.0)
	_quay(p, [0,81, 103,74, 151,85, 119,92, 8,94, 0,92], 4, SLATE)
	_street(p, 2, 85, 10, true, humans)
	_quay(p, [267,86, 330,75, 400,78, 400,101, 368,103, 307,96], 4, SLATE)
	_street(p, 287, 88, 12, true, humans)
	for i in range(3):
		var x := 301 + i * 26
		p.line(x, 75, x, 57+i*3, SLATE)
		p.line(x-8, 62+i*3, x+10, 57+i*3, SLATE)
	for i in range(14):
		var rx := 92 + i*7
		p.rect(rx, 141 + i % 6 * 4, 5+i%5, 1, TIDE if i%2 else SLATE)
	_hull(p, 218 + int(t*1.1) % 72, 116, 2, WHEAT)
	_hull(p, 44 - int(t*0.4) % 24, 100, 1, MINT)
	_quay(p, [-5,115, 39,102, 139,107, 191,124, 143,142, 13,137, -5,131], 9, SLATE)
	_shed(p, 9, 126, 27, 13, 5)
	_shed(p, 39, 114, 15, 7, 4)
	_quay_stripes(p, 16, 136, 112, 4, 6)
	_vent_tank(p, 21, 113, 13, 13)
	_talos(p,t)
	var counts: Array = v.get("agent_counts", [])
	var paid1 := counts.size() > 0 and float(counts[0]) > 0
	_quay(p, [234,134, 273,119, 376,111, 400,116, 400,155, 335,164, 275,153], 7, SLATE)
	_shed(p, 303, 131, 26, 11, 5)
	_shed(p, 368, 145, 37, 15, 7)
	_cable(p, 310, 119, 374, 126, 3)
	_quay_stripes(p, 287, 152, 56, 10, 5)
	_agent_berth(p,258,143,paid1,t,false)
	_worker(p, 302, 142, SLATE)
	_lab(p, 342, 140, v, t)
	_quay(p, [-7,194, 56,169, 142,165, 221,187, 172,216, 49,230, -7,226], 9, IRON)
	# The live rack modules occupy an actual raised pier, with a service road to its warehouse.
	_block(p, 37, 188, 77, 5, 4, INK, SLATE, DEEP)
	_compute(p, 42, 184, v, t, pulse)
	_shed(p, 67, 202, 36, 15, 7)
	_vent_tank(p, 121, 193, 14, 15)
	_vent_tank(p, 139, 190, 11, 11)
	_quay_stripes(p, 56, 225, 102, -14, 7)
	_cable(p, 47, 201, 125, 179, 6)
	_street(p, 8, 198, 3, false, humans)
	_quay(p, [185,223, 251,188, 319,169, 400,177, 400,230, 185,230], 11, IRON)
	_clearing(p, 279, 198, v, t)
	_shed(p, 355, 192, 36, 13, 6)
	_vent_tank(p, 374, 214, 14, 19)
	_quay_stripes(p, 206, 221, 77, -33, 5)
	var passengers := mini(6, humans)
	for i in range(passengers):
		_worker(p, 221 + i*6, 216-i*3, OXIDE if i%2 else WHEAT)
	# The same striped awning can be found under the window of the startup.
	_block(p, 313, 216, 32, 6, 19, DEEP, WHEAT, INK)
	for i in range(4):
		p.rect(313+i*8, 197, 4, 3, CLAY)
	for i in range(3):
		p.rect(316+i*9, 202, 6, 5, WHEAT if i < humans else SLATE)
	_worker(p, 326, 220, CLAY)
	for i in range(mini(4, int(v.get("pending",0)))):
		_worker(p, 348 + i*7, 213-i, SLATE)
	for i in range(4):
		var bx := 21 + i*40
		p.line(bx, 218-i*4, bx, 221-i*4, INK, 2)


static func _agent_berth(p, x: int, y: int, paid: bool, t: float, second: bool) -> void:
	_block(p, x-7, y+2, 29, 5, 3, DEEP, PAINT, INK)
	_block(p, x-6, y, 7, 3, 9, IRON, SLATE, DEEP)
	var bob := roundi(sin(t*1.7)*2) if paid else 0
	_girder(p, Vector2(x-4,y-8), Vector2(x+1,y-17), 4, IRON, VIOLET if paid else SLATE)
	_girder(p, Vector2(x+1,y-17), Vector2(x+11,y-13+bob), 3, PLUM if paid else IRON, VIOLET if paid else SLATE)
	p.rect(x+10, y-12+bob, 3, 3, INK)
	if paid:
		_worker(p, x+15, y-1, VIOLET if second else TIDE, true)
		p.rect(x+13, y-5+bob, 4, 2, GOLD)
	else:
		p.rect(x+14, y-2, 5, 1, SLATE)


static func _hydra(p,t:float) -> void:
	# Three independently hinged, load-bearing necks share one rotating turntable.
	var roots := [Vector2(109, 96), Vector2(126, 95), Vector2(143, 96)]
	var elbows := [Vector2(89,45), Vector2(149,26), Vector2(169,57)]
	var tips := [Vector2(43,61), Vector2(204,50), Vector2(230,76)]
	for i in range(3):
		var tip: Vector2 = tips[i] + Vector2(0, roundi(sin(t*0.75 + i*1.8)*2))
		var knee: Vector2 = elbows[i]
		_girder(p, roots[i], knee, 9 if i!=1 else 12, OXIDE if i!=0 else IRON, PAINT if i!=0 else TIDE)
		_girder(p, knee, tip, 7 if i!=1 else 10, CLAY if i!=0 else SLATE, WHEAT if i!=0 else TIDE)
		_pivot(p,knee,5 if i!=1 else 7,PAINT if i else TIDE,OXIDE if i else SLATE)
		var reach := -1 if i == 0 else 1
		_shape(p,tip.x,tip.y,[0,-4, reach*7,-4, reach*12,0, reach*8,2, reach*3,2, reach*2,6, -reach*2,4],IRON if i==0 else OXIDE)
		p.rect(tip.x+(3 if i else -7),tip.y-3,4,2,MINT)
		# Head bodies silhouette against the sky, with a glazed cab and an open working jaw.
		_shape(p,tip.x,tip.y,[-reach*5,-6,reach*2,-8,reach*10,-7,reach*14,-3,reach*13,0,reach*4,1,-reach*4,-1],CLAY if i else TIDE)
		_shape(p,tip.x,tip.y,[reach*1,-5,reach*8,-6,reach*11,-4,reach*6,-2,reach*2,-2],INK)
		p.rect(tip.x+(4 if reach>0 else -6),tip.y-4,3,1,MINT)
		p.line(tip.x+reach*11,tip.y+1,tip.x+reach*8,tip.y+5,OXIDE,2)
		var cable_len := 16 + i*3 + roundi(sin(t*0.54+i)*4)
		p.line(tip.x,tip.y+3,tip.x,tip.y+cable_len,DEEP)
		p.rect(tip.x-1,tip.y+cable_len,4,2,WHEAT)
		if i==1:
			p.rect(tip.x-4,tip.y+cable_len+2,10,6,IRON)
			p.rect(tip.x-3,tip.y+cable_len+2,9,1,WHEAT)
			for rib in range(3):
				p.rect(tip.x-2+rib*3,tip.y+cable_len+4,1,3,CLAY)
	# A turntable, a staircase and a shared cable drum physically bind the three booms to the dock.
	_block(p,95,128,61,8,9,DEEP,IRON,INK)
	for i in range(7):
		p.line(96+i*8,123,101+i*8,128,SLATE)
	_machine_base(p, 125, 119)
	_block(p,144,117,14,4,9,IRON,CLAY,DEEP)
	p.rect(146,109,8,3,INK)
	p.rect(147,109,6,1,WHEAT)
	_rails(p,98,120,150,120)
	_pivot(p,Vector2(105,119),5,PAINT,IRON)
	for i in range(5):
		p.rect(148+i*2,120+i,4,1,TIDE)


static func _machine_base(p, x:int, y:int) -> void:
	_block(p,x-24,y,42,8,10,DEEP,SLATE,INK)
	for i in range(5):
		p.rect(x-21+i*8,y-5,4,2,IRON)
	_shape(p,x,y,[ -18,-11,-14,-26, -8,-30,16,-30,22,-25,20,-10 ],OXIDE)
	_shape(p,x,y,[ -19,-12,-14,-26,-8,-30,12,-30,8,-27,-10,-25,-14,-12 ],PAINT)
	_block(p,x-22,y-8,39,5,5,CLAY,PAINT,OXIDE)
	p.rect(x-9,y-26,14,6,DEEP)
	p.rect(x-8,y-25,6,3,MINT)
	for i in range(4):
		p.rect(x-11+i*5,y-17,3,1,WHEAT)
	p.rect(x+10,y-38,2,9,DEEP)
	p.rect(x+11,y-38,5,2,OXIDE)


static func _talos(p,t:float) -> void:
	var wrist := Vector2(181,82+roundi(sin(t*0.9)*4))
	var elbow := Vector2(161,52)
	# A shipyard press with a counterweight chest, a recognizable helmet and one vast hand.
	_girder(p,Vector2(103,92),Vector2(99,119),15,OXIDE,PAINT)
	_girder(p,Vector2(122,92),Vector2(139,117),13,OXIDE,CLAY)
	_block(p,89,123,20,6,6,IRON,PAINT,INK)
	_block(p,132,123,19,4,6,IRON,PAINT,INK)
	_shape(p,0,0,[85,70, 96,56, 121,53, 141,62, 142,76, 129,95, 106,103, 91,92],OXIDE)
	_shape(p,0,0,[85,70,96,56,121,53,138,61,115,65,100,89,91,87],PAINT)
	_shape(p,0,0,[103,72,119,64,137,63,132,80,114,87,105,84],CLAY)
	for i in range(4):
		p.line(108+i*3,81,114+i*3,72,OXIDE,1)
	_girder(p,Vector2(95,68),Vector2(74,92),11,OXIDE,WHEAT)
	_girder(p,Vector2(74,92),Vector2(57,100),8,IRON,CLAY)
	_pivot(p,Vector2(95,68),8,PAINT,OXIDE)
	_pivot(p,Vector2(74,92),5,CLAY,IRON)
	_girder(p,Vector2(132,67),elbow,14,OXIDE,PAINT)
	_girder(p,elbow,wrist,11,CLAY,WHEAT)
	_pivot(p,Vector2(132,67),8,PAINT,OXIDE)
	_pivot(p,elbow,7,WHEAT,CLAY)
	_shape(p,wrist.x,wrist.y,[-2,-5,4,-5,9,0,12,4,9,6,4,3,4,9,1,9,-3,4],OXIDE)
	p.line(wrist.x+8,wrist.y+5,wrist.x+8,wrist.y+16,INK)
	_block(p,int(wrist.x+4),int(wrist.y+23),9,3,6,IRON,PAINT,DEEP)
	_shape(p,0,0,[101,54,99,40,105,27,124,25,138,33,139,40,131,41,126,51,113,55],OXIDE)
	_shape(p,0,0,[99,40,105,27,120,23,132,28,136,32,121,31,111,37,111,42],WHEAT)
	_shape(p,0,0,[113,38,136,33,141,37,135,42,120,43],DEEP)
	p.rect(126,37,9,2,MINT)
	_shape(p,0,0,[113,47,123,46,131,42,126,50,117,54],CLAY)
	p.rect(103,36,4,9,CLAY)


static func _estuary(p, v:Dictionary,t:float,pulse:float) -> void:
	var land := Color("#829489")
	var fields := Color("#a7a88b")
	var dyke := Color("#b6aa8a")
	# Three river islands are built at an oblique scale. Tributaries remain open between them.
	_shape(p,0,0,[0,74, 103,76, 143,81, 163,87, 148,96, 101,104, 93,114, 54,129, 0,137],land)
	_shape(p,0,0,[177,75, 297,75, 259,83, 240,95, 215,94, 207,86, 170,82],land)
	_shape(p,0,0,[400,75, 400,139, 330,129, 288,114, 259,106, 259,98, 279,94, 296,83],land)
	_shape(p,0,0,[0,77, 70,80, 82,84, 72,86, 0,83],fields)
	_shape(p,0,0,[8,91, 77,91, 62,99, 0,102, 0,96],fields)
	_shape(p,0,0,[366,78,400,79,400,85,325,86],fields)
	for i in range(4):
		p.line(5,107+i*3,57-i*5,103+i*3,fields)
		p.line(316+i*8,102,343+i*8,93,fields)
	_street(p,25,93,7,true,5)
	_street(p,189,85,6,true,4)
	_street(p,323,103,9,true,7)
	var bridge_y:=106
	p.line(99,bridge_y,283,bridge_y-11,IRON,2)
	for col in range(8):
		var px := 105 + col*24
		p.rect(px,bridge_y-col-1,2,4,SLATE)
	_shape(p,0,0,[0,139, 50,130, 98,121, 142,123, 133,134, 85,152, 64,163, 37,185, 0,197],land)
	_shape(p,0,0,[400,136, 350,124, 309,119, 280,116, 263,121, 272,131, 323,145, 353,158, 400,166],land)
	_shape(p,0,0,[0,163, 46,149, 84,141, 56,157, 41,173, 0,185],fields)
	_shape(p,0,0,[368,138, 400,146, 400,154, 358,146, 345,137],fields)
	# Windowed hamlets and grain strips shrink toward the far end of the basin.
	_shed(p,17,124,15,6,3)
	_street(p,43,123,6,true,5)
	_street(p,333,125,6,true,4)
	_shed(p,368,126,17,6,3)
	# The balancing gate casts one continuous shadow over the water below.
	_shape(p,0,0,[86,139,224,155,322,140,314,147,221,166,98,149],Color("#315262"))
	_shape(p,0,0,[65,127,212,143,337,122,337,134,212,158,65,140],DEEP)
	_shape(p,0,0,[65,127,212,143,337,122,340,127,212,151,63,134],IRON)
	_shape(p,0,0,[65,126,212,141,337,121,337,124,212,146,65,130],PAINT)
	for i in range(10):
		var left := i < 5
		var px := 76 + i*25
		var py := 128 + i*3 if left else 141 - (i-5)*4
		_block(p,px,py+10,7,4,15,SLATE,dyke,DEEP)
		var spill := int(t*5.0+i) % 4
		p.line(px+10,py+5,px+5,py+15+spill,FOAM,2)
		p.line(px+13,py+6,px+10,py+12,TIDE)
	# The crossbar is a single movable structure on a stepped concrete pylon.
	_block(p,175,147,27,9,24,IRON,dyke,DEEP)
	_shape(p,0,0,[178,120,182,70,187,56,193,57,199,71,200,120],OXIDE)
	_shape(p,0,0,[178,120,182,70,187,56,190,57,186,77,186,119],PAINT)
	_shape(p,0,0,[176,119,201,116,208,123,199,126,174,126],WHEAT)
	for y in range(79,116,5):
		p.rect(190,y,6,1,CLAY)
	var tilt := roundi(sin(t * 0.55)*2)
	var tip_l := Vector2(119, 66+tilt)
	var tip_r := Vector2(260, 43-tilt)
	_girder(p,tip_l,Vector2(188,54),6,OXIDE,PAINT)
	_girder(p,Vector2(188,54),tip_r,6,OXIDE,PAINT)
	_pivot(p,Vector2(189,54),6,WHEAT,OXIDE)
	for side in range(2):
		var outer := tip_l if side == 0 else tip_r
		var pan_y := int(outer.y) + (28 if side==0 else 34)
		p.line(outer.x,outer.y,outer.x-14,pan_y,DEEP)
		p.line(outer.x,outer.y,outer.x+14,pan_y,DEEP)
		_shape(p,outer.x,pan_y,[-17,0,16,0,10,5,-8,6],OXIDE)
		p.line(outer.x-16,pan_y,outer.x+16,pan_y,WHEAT,2)
		p.rect(outer.x-6,pan_y-5,11,4,PAINT if side==0 else IRON)
		p.rect(outer.x-4,pan_y-7,7,2,WHEAT if side==0 else VIOLET)
	# Foreground levees frame the estuary; their shared stream of bills terminates at one clearing room.
	_quay(p,[-1,196, 51,177, 94,168, 120,171, 123,180, 97,195, 88,213, 58,230, -1,230],4,land)
	_compute(p,16,196,v,t,pulse,true)
	_street(p,8,213,10,true,8)
	_shed(p,76,201,14,8,3)
	_shed(p,62,216,13,7,3)
	for i in range(3):
		p.line(0,216+i*4,34,208+i*4,fields)
	_quay_stripes(p,88,214,25,-28,3)
	_quay(p,[160,230, 193,204, 245,187, 293,177, 324,173, 350,155, 400,163, 400,230],4,land)
	p.line(190,218,319,180,dyke,3)
	p.line(318,181,388,182,dyke,3)
	_street(p,223,205,7,true,6)
	_clearing(p,283,199,v,t)
	_lab(p,339,175,v,t,true)
	_shed(p,317,198,13,6,4)
	_street(p,335,221,9,true,7)
	_vent_tank(p,378,183,9,7)
	_cable(p,296,190,355,174,3)
	var a: Array = v.get("agent_counts",[])
	var has_contract := a.size()>1 and float(a[1])>0
	_agent_berth(p,356,206,has_contract,t,true)
	for i in range(mini(5, int(v.get("pending",0)))):
		p.rect(254+i*3,194-i,2,2,OXIDE)
	_hull(p,126 + int(t * 0.8) % 31, 184, 1, WHEAT)


## Roof seams, a loading door and cast contact shade read at the same oblique angle as the pier.
static func _shed(p,x:int,y:int,w:int,h:int,d:int) -> void:
	_shape(p,x,y,[0,0,w,0,w+d,-d,w+d+6,-d+2,w+3,3,4,3],DEEP)
	_block(p,x,y,w,d,h,IRON,SLATE,DEEP)
	_shape(p,x,y-h,[0,0, 2,-3, d+2,-d-3, w+d+2,-d-3, w,0],CLAY)
	_shape(p,x,y-h,[0,0,2,-3,w+2,-3,w,0],OXIDE)
	for i in range(2,w-1,6):
		p.line(x+i,y-h-1,x+i+d,y-h-d-2,PAINT)
	p.rect(x+2,y-h+2,w-4,2,INK)
	for i in range(3,w-2,5):
		p.rect(x+i,y-h+2,2,1,WHEAT)
	if h>9:
		p.rect(x+w-9,y-7,6,7,DEEP)
		p.rect(x+w-8,y-6,4,1,SLATE)
		p.rect(x+2,y-3,3,2,CLAY)


static func _vent_tank(p,x:int,y:int,w:int,h:int) -> void:
	_shape(p,x,y,[0,-h+2,2,-h,w-3,-h-1,w,-h+1,w,-2,w-3,0,2,1,0,-1],IRON)
	p.rect(x+2,y-h+2,2,h-3,SLATE)
	p.rect(x+w-3,y-h+2,2,h-3,DEEP)
	p.line(x+2,y-h,x+w-3,y-h-1,PAINT)
	p.line(x+1,y-4,x+w-2,y-5,TIDE)
	p.rect(x+w/2,y-h-4,2,3,DEEP)


static func _quay_stripes(p,x:int,y:int,dx:int,dy:int,n:int) -> void:
	for i in range(n):
		var a:=float(i)/n
		var xx:=x+roundi(dx*a)
		var yy:=y+roundi(dy*a)
		p.rect(xx,yy,2,3,INK)
		p.rect(xx,yy,2,1,WHEAT)


static func _cable(p,x:int,y:int,xx:int,yy:int,sag:int) -> void:
	var mx:=roundi((x+xx)/2.0)
	var my:=roundi((y+yy)/2.0)+sag
	p.line(x,y,x,y+7,DEEP)
	p.line(xx,yy,xx,yy+7,DEEP)
	p.line(x,y,mx,my,IRON)
	p.line(mx,my,xx,yy,IRON)


static func _bay(p, v:Dictionary, t:float, pulse:float) -> void:
	var a: Array = v.get("agent_counts",[])
	var first := a.size()>0 and float(a[0])>0
	var second := a.size()>1 and float(a[1])>0
	var paid_windows := roundi(log(1.0 + float(v.get("humans",0))) / 2.0)
	# Outer shore and an elongated breakwater behind the outlying shipyard.
	_shape(p,0,0,[0,73, 63,75, 95,84, 107,90, 91,95, 51,92, 28,100, 0,102],SLATE)
	_street(p,0,87,13,true,paid_windows)
	_shed(p,0,98,14,6,3)
	_shed(p,23,95,16,6,3)
	_vent_tank(p,75,91,8,5)
	_shape(p,0,0,[234,82, 279,75, 400,72, 400,109, 356,98, 325,95, 309,91, 251,91],SLATE)
	_street(p,262,87,17,true,paid_windows)
	_shed(p,335,95,16,8,3)
	_vent_tank(p,354,95,8,8)
	_vent_tank(p,366,96,7,8)
	p.line(319,102,385,117,IRON,3)
	p.line(319,100,385,115,PAINT)
	_quay(p,[-4,112, 45,99, 85,103, 115,98, 164,104, 193,118, 196,128, 165,137, 90,135, 50,128, 8,139,-4,135],7,SLATE)
	_pile_wall(p,13,138,50,128,7)
	_pile_wall(p,94,136,166,139,9)
	_pile_wall(p,166,139,196,129,5)
	_shed(p,3,122,26,11,5)
	_shed(p,32,119,16,8,3)
	_cargo(p,25,126,CLAY)
	_cargo(p,37,124,TIDE)
	_rails(p,68,134,153,131)
	_cargo(p,75,130,OXIDE)
	_vent_tank(p,168,120,9,12)
	_hydra(p,t)
	_agent_berth(p,62,129,first,t,false)
	_quay_stripes(p,93,136,71,1,7)
	# A2 bills originate on the second shore. The dry bay remains visibly dark until it is actually staffed.
	_quay(p,[400,108, 375,106, 343,115, 315,116, 282,124, 257,139, 268,147, 293,143, 326,141, 347,144, 400,132],7,SLATE)
	_pile_wall(p,267,148,319,142,8)
	_pile_wall(p,347,146,398,133,7)
	_block(p,265,142,42,5,4,DEEP,PAINT,INK)
	_print_press(p,292,133,second,t+0.8)
	_agent_berth(p,274,138,second,t+0.8,true)
	_rails(p,311,143,363,137)
	_cargo(p,315,140,OXIDE)
	_cargo(p,329,137,CLAY)
	_shed(p,312,134,22,9,5)
	_shed(p,337,132,17,8,3)
	_lab(p,369,123,v,t,true)
	_cable(p,315,125,356,119,2)
	_quay_stripes(p,294,143,53,-3,5)
	# The foreground is one continuous headland with a diagonal railway, rather than four isolated pads.
	_quay(p,[-5,203, 46,198, 82,188, 104,179, 141,172, 170,162, 197,161, 197,167, 174,180, 163,190, 179,195, 218,193, 255,183, 283,182, 294,189, 337,183, 370,170, 400,169, 400,230, -5,230],7,IRON)
	_pile_wall(p,0,205,45,200,7)
	_pile_wall(p,82,189,141,173,8)
	_pile_wall(p,141,173,196,163,8)
	_pile_wall(p,216,195,267,183,7)
	_pile_wall(p,300,189,367,172,8)
	p.line(4,217,158,183,DEEP,3)
	p.line(5,214,159,180,SLATE)
	for i in range(12):
		p.line(7+i*12,219-i*3,10+i*12,214-i*3,SLATE)
	_block(p,85,204,77,5,4,INK,SLATE,DEEP)
	_compute(p,88,199,v,t,pulse,false)
	# The water intake, plant shed and cooling tower form the landward end of the rack bays.
	_shed(p,46,194,23,13,4)
	p.line(69,185,83,185,DEEP,4)
	p.line(82,185,90,189,DEEP,4)
	p.line(69,184,82,184,TIDE)
	p.line(82,184,90,188,TIDE)
	_shed(p,109,218,19,10,4)
	_vent_tank(p,140,212,9,8)
	_street(p,10,223,9,true,paid_windows)
	# A roofed clearing quay receives subscription slips from the machines by boat.
	_shed(p,199,212,37,20,9)
	_clearing(p,250,199,v,t)
	_receipt_drum(p,241,204,t,float(v.get("revenue",0.0))>0)
	_rails(p,176,219,299,203)
	_cargo(p,181,216,TIDE)
	_cargo(p,194,216,CLAY)
	_cargo(p,206,212,OXIDE)
	_cargo(p,194,211,WHEAT)
	_street(p,287,213,7,true,paid_windows)
	_shed(p,343,198,25,11,4)
	_cargo(p,340,204,CLAY)
	_cargo(p,354,202,TIDE)
	_worker(p,273,208,PAINT)
	_worker(p,280,207,SLATE)
	_vent_tank(p,371,194,11,15)
	_shed(p,54,207,17,8,3)
	for i in range(mini(4,int(v.get("pending",0)))):
		_worker(p,280+i*4,209-i,SLATE)
	# A striped navigation light punctuates the waterline with a recognizable coastal anchor.
	_block(p,180,170,9,3,2,DEEP,PAINT,INK)
	_shape(p,182,168,[0,0, 1,-13,4,-13,6,0],WHEAT)
	p.rect(184,157,3,3,OXIDE)
	p.rect(182,153,6,2,DEEP)
	p.rect(183,151,4,2,GOLD)
	_hull(p,37+int(t*0.6)%22,151,2,PAINT)
	if first:
		_hull(p,197+int(t*0.6)%24,143,1,VIOLET)
	if second:
		var travel := fposmod(t*0.09,1)
		var bx := 171+roundi(travel*100)
		var by := 150-roundi(travel*18)
		_hull(p,bx,by,2,VIOLET)
		p.rect(bx-7,by+3,5,1,FOAM)
		if v.get("pulse_kind","")=="agent" and pulse>0:
			var rise:=roundi((1.0-pulse)*12)
			p.rect(285,119-rise,5,3,GOLD)
			p.rect(286,120-rise,2,1,OXIDE)


static func _pile_wall(p,x:int,y:int,xx:int,yy:int,count:int) -> void:
	p.line(x,y+1,xx,yy+1,INK,3)
	p.line(x,y,xx,yy,SLATE)
	for i in range(count):
		var a:=float(i)/count
		var qx:=roundi(lerpf(x,xx,a))
		var qy:=roundi(lerpf(y,yy,a))
		var nx:=roundi(lerpf(x,xx,float(i+1)/count))
		var ny:=roundi(lerpf(y,yy,float(i+1)/count))
		p.rect(qx,qy+1,2,8,DEEP)
		p.line(qx+1,qy+6,nx,ny+2,IRON)
		p.rect(qx+1,qy+6,1,2,TIDE)


static func _rails(p,x:int,y:int,xx:int,yy:int) -> void:
	p.line(x,y,xx,yy,DEEP)
	p.line(x,y-3,xx,yy-3,PAINT)
	var n:=maxi(2,roundi(absf(xx-x)/9.0))
	for i in range(n+1):
		var a:=float(i)/n
		var px:=roundi(lerpf(x,xx,a))
		var py:=roundi(lerpf(y,yy,a))
		p.rect(px,py-4,1,5,SLATE)


static func _cargo(p,x:int,y:int,face:Color) -> void:
	_block(p,x,y,11,3,5,face,face.lightened(0.18),face.darkened(0.36))
	for i in range(3):
		p.rect(x+1+3*i,y-4,1,3,face.darkened(0.3))


static func _print_press(p,x:int,y:int,active:bool,t:float) -> void:
	var paint:=VIOLET if active else SLATE
	_block(p,x,y,12,4,6,DEEP,IRON,INK)
	p.rect(x+1,y-17,3,11,paint)
	p.rect(x+10,y-17,2,11,paint.darkened(0.2))
	p.rect(x+1,y-18,11,3,paint)
	p.rect(x+4,y-16,4,4 + (roundi(sin(t*3)) if active else 0),IRON)
	if active:
		p.rect(x+4,y-8,7,2,GOLD)
		p.rect(x+11,y-7,3,4,WHEAT)


static func _receipt_drum(p,x:int,y:int,t:float,paying:bool) -> void:
	_block(p,x-7,y+2,21,5,4,INK,SLATE,DEEP)
	p.dot(x,y-5,7,INK)
	p.dot(x,y-6,6,CLAY)
	p.dot(x,y-6,4,GOLD if paying else IRON)
	p.dot(x,y-6,2,OXIDE)
	p.rect(x-1,y-5,2,5,DEEP)
	if not paying: return
	var advance:=roundi(fposmod(t*4.0,4.0))
	_shape(p,x,y, [2,-11,7,-8,9,-7,12,0,15,0,16,8,21,10,15,12,12,9,11,3,8,2,6,-4,1,-7],GOLD)
	p.rect(x+9,y-2,3,1,OXIDE)
	p.rect(x+13,y+3+advance,2,1,OXIDE)
	p.rect(x+12,y+12,8,2,WHEAT)
