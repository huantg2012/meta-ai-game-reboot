extends RefCounted
## A coastal excavation, a planetary shoulder and a convex mirror.
## Fixed plates are generated at the same texel size as the animated machinery.

const INK := Color("#141d2b")
const DEEP := Color("#263242")
const BLUE := Color("#405767")
const STEEL := Color("#71858a")
const PALE := Color("#b3bbb1")
const CLAY := Color("#a96852")
const COPPER := Color("#bd8b62")
const HONEY := Color("#ffcf73")
const MINT := Color("#7dd8c2")
const VIOLET := Color("#b39bc8")
const LILAC := Color("#ddc5de")

static var geography: Image
static var plates: Dictionary = {}
static var globes: Dictionary = {}

static func paint(p, level: int, view: Dictionary, t: float, pulse: float) -> void:
	if not plates.has(level):
		plates[level] = ImageTexture.create_from_image(_plate(level))
	p.draw_texture(plates[level], Vector2.ZERO)
	match level:
		7: _well(p, view, t, pulse)
		8: _atlas(p, view, t, pulse)
		_: _lens(p, view, t, pulse)

static func _hash(x: int, y: int) -> int:
	var bits := (x*1597333 + y*607483 + 2133497) & 0x7fffffff
	bits = (bits ^ (bits >> 13)) * 1274126177
	return (bits ^ (bits >> 16)) & 255

static func _land_map() -> Image:
	if geography:
		return geography
	geography = Image.create(180, 90, false, Image.FORMAT_RGB8)
	geography.fill(Color.BLACK)
	# Longitude/latitude silhouettes; their coasts, night cities and ocean share one mask.
	var islands := [
		[-168,66,-151,70,-130,69,-119,74,-97,71,-82,65,-81,55,-65,61,-53,53,-59,48,-73,43,-83,33,-81,26,-87,29,-94,30,-97,23,-88,21,-86,16,-78,9,-83,8,-93,16,-105,21,-111,28,-115,32,-122,40,-126,49,-134,57,-147,60,-160,58],
		[-81,12,-72,11,-62,11,-50,3,-35,-6,-39,-18,-47,-24,-54,-32,-58,-39,-66,-55,-72,-52,-73,-37,-78,-19,-81,-5],
		[-57,83,-29,82,-19,73,-24,67,-45,59,-53,67,-63,75],
		[-10,36,-9,44,-1,44,0,49,8,54,5,59,17,70,28,70,28,61,39,68,62,69,75,73,108,77,129,71,145,72,176,66,169,60,158,57,161,52,144,46,135,48,129,42,123,38,121,30,113,22,108,20,106,9,101,4,99,16,92,21,87,21,79,8,74,10,67,24,59,27,52,25,57,21,49,14,43,12,34,30,32,36,23,36,16,41,14,37,10,44,5,43,2,41,-1,37],
		[-17,15,-15,27,-5,35,9,37,21,32,32,31,34,23,44,11,51,12,48,4,42,-1,40,-12,35,-20,31,-29,19,-35,15,-28,11,-18,12,-7,9,4,2,5,-3,5,-10,7],
		[113,-22,115,-15,125,-14,132,-11,139,-16,144,-11,152,-25,151,-35,141,-39,130,-32,119,-34,114,-30],
		[46,-13,50,-14,48,-25,44,-25], [130,31,133,34,139,36,141,42,144,43,143,36,138,33],
		[-11,50,-7,58,-4,58,2,51], [95,5,100,2,106,-6,103,-5], [110,1,115,6,119,4,117,-3,111,-3],
		[130,-3,142,-3,151,-8,146,-10], [167,-45,175,-35,178,-36,171,-46],
		[-179,-88,-179,-74,-142,-71,-108,-75,-62,-63,-51,-73,-20,-75,12,-69,38,-68,73,-71,97,-66,133,-67,165,-73,179,-76,179,-89]
	]
	for coast in islands:
		var points := PackedVector2Array()
		for j in range(0,coast.size(),2):
			points.append(Vector2((coast[j]+180.0)/2.0, (90.0-coast[j+1])/2.0))
		var bounds := Rect2(points[0], Vector2.ZERO)
		for v in points:
			bounds = bounds.expand(v)
		for y in range(maxi(0,floori(bounds.position.y)), mini(90,ceili(bounds.end.y)+1)):
			for x in range(maxi(0,floori(bounds.position.x)), mini(180,ceili(bounds.end.x)+1)):
				if Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5), points):
					geography.set_pixel(x,y,Color.WHITE)
	return geography

static func _globe(radius: int) -> Texture2D:
	if globes.has(radius):
		return globes[radius]
	var map := _land_map()
	var size := radius*2+5
	var img := Image.create(size,size,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var seas := PackedColorArray([Color("#1c2b3c"),Color("#203e58"),Color("#315e7a"),Color("#40849c"),Color("#69a5b1")])
	var lands := PackedColorArray([Color("#303e47"),Color("#48534e"),Color("#727861"),Color("#a3a17b"),Color("#d3bc8a")])
	var clouds := PackedColorArray([Color("#354858"),Color("#526a79"),Color("#809399"),Color("#b6c4b7"),Color("#e4dcba")])
	var light := Vector3(-0.76,-0.52,0.26).normalized()
	var exposure := 0.84
	var pitch := 0.34
	for y in size:
		for x in size:
			var nx := float(x-radius-2)/radius
			var ny := float(y-radius-2)/radius
			var rr := nx*nx+ny*ny
			if rr > 1.0:
				if rr < 1.0+2.6/radius and nx*light.x+ny*light.y > 0.15:
					img.set_pixel(x,y,Color("#9cc8c1") if rr<1.0+1.15/radius else Color("#507780"))
				continue
			var nz := sqrt(1.0-rr)
			var latitude := asin(clampf(-ny*cos(pitch)+nz*sin(pitch),-1.0,1.0))
			var longitude := atan2(nx, nz*cos(pitch)+ny*sin(pitch)) + exposure
			var mx := posmod(floori((longitude/TAU+0.5)*180),180)
			var my := clampi(floori((0.5-latitude/PI)*90),0,89)
			var land := map.get_pixel(mx,my).r>0.5
			var day := Vector3(nx,ny,nz).dot(light)
			var bands := 2.45 + day*2.5
			# Order the transition at the edge of the terminator in small, deliberate clusters.
			var band_dither := (float((x%2)*2 + y%2)-1.5)*0.09
			var shade := clampi(floori(bands+band_dither),0,4)
			var cloud_lane := sin(latitude*22.0 + sin(longitude*3.0+latitude*5.0)*2.4 + sin(longitude*6.5)*0.8)
			var cloud := cloud_lane > 0.68 and sin(longitude*4.0-latitude*6.0) + 0.55*sin(longitude*9.0 +latitude*8.0)>0.08
			var color := lands[shade] if land else seas[shade]
			if cloud or absf(latitude)>1.29:
				color=clouds[shade]
			elif land and day < 0.09 and _hash(mx,my)>167 and (not map.get_pixel((mx+2)%180,my).r>0.5 or _hash(floori(mx/3.0),floori(my/3.0))>227) and _hash(x,y)>130:
				color=COPPER if day> -0.25 else Color("#d8a86e")
			img.set_pixel(x,y,color)
	globes[radius]=ImageTexture.create_from_image(img)
	return globes[radius]

static func _plate(level: int) -> Image:
	var img := Image.create(400,230,false,Image.FORMAT_RGB8)
	var sky := PackedColorArray([Color("#172434"),Color("#203042"),Color("#304052"),Color("#455461"),Color("#656c70"),Color("#92918a"),Color("#b3a391"),Color("#ceae87")])
	var rock := PackedColorArray([Color("#384d59"),Color("#45616b"),Color("#57717a"),Color("#6b8180"),Color("#7f8e87"),Color("#a4a58d")])
	var sea := PackedColorArray([Color("#2a4654"),Color("#345663"),Color("#3e656e"),Color("#507981")])
	if level!=7:
		img.fill(Color("#172331") if level==8 else Color("#1c2231"))
		for j in 68:
			var x := _hash(j,11)*399/255
			var y := _hash(j,93)*229/255
			var c := Color("#748087") if j%4==0 else Color("#394652")
			img.set_pixel(x,y,c)
			if j%16==0 and x>1 and x<398 and y>1 and y<228:
				img.set_pixel(x+1,y,c.darkened(0.28))
				img.set_pixel(x,y+1,c.darkened(0.25))
		return img
	for x in 400:
		var horizon := 43.0 + 0.00029*(x-168)*(x-168)
		var ridge := horizon - 7.0 - 3.5*sin(x*0.039)-4.5*sin(x*0.013+0.8)
		for y in 230:
			var color: Color
			if y < ridge:
				color=sky[clampi(floori(y/6.0),0,7)]
				if y>7 and y<27 and sin(x*0.018+y*0.77)+sin(x*0.049+y*0.24)>1.35:
					color=color.lightened(0.10)
			elif y<horizon:
				color=Color("#7f8784")
			else:
				var depth := (y-horizon)/155.0
				var bx := (x-156.0)/(0.44+depth*0.9)
				var band := sin(bx*0.017+depth*11.0)+0.58*sin(bx*0.037-depth*19.0)
				var coast := sin(bx*0.016-depth*7.4)+0.61*sin(bx*0.027+depth*10.0)+0.35*sin(bx*0.087+depth*11.0)
				if coast < -0.06:
					color=sea[clampi(floori(1.1+sin(depth*43.0 +sin(bx*0.028))*0.8+band*0.7),0,3)]
					if coast> -0.12: color=Color("#96aaa0")
				else:
					var terrace := floori(3.0+band*1.4+sin(depth*17+bx*0.009))
					color=rock[clampi(terrace,0,5)]
				if depth<0.25: color=color.lerp(Color("#899592"),0.32)
			img.set_pixel(x,y,color)
	return img

static func _form(p, coordinates: Array, color: Color) -> void:
	var points: Array = []
	for i in range(0,coordinates.size(),2):
		points.append(Vector2(coordinates[i],coordinates[i+1]))
	p.poly(points,color)

static func _oval(p, x: float, y: float, rx: float, ry: float, color: Color) -> void:
	for j in range(-roundi(ry),roundi(ry)+1):
		var width := roundi(rx*sqrt(maxf(0,1.0-j*j/(ry*ry))))
		p.rect(roundi(x)-width, roundi(y)+j, width*2+1, 1, color)

static func _arc(p, center: Vector2, axes: Vector2, start: float, end: float, tilt: float, color: Color, width: int=1) -> void:
	var steps := maxi(10,ceili(absf(end-start)*axes.x/6.0))
	var prev := center+Vector2(axes.x*cos(start),axes.y*sin(start)).rotated(tilt)
	for i in range(1,steps+1):
		var a := lerpf(start,end,float(i)/steps)
		var at := center+Vector2(axes.x*cos(a),axes.y*sin(a)).rotated(tilt)
		p.line(roundi(prev.x),roundi(prev.y),roundi(at.x),roundi(at.y),color,width)
		prev=at

static func _block(p, x: int, y: int, w: int, h: int, d: int, top: Color, face: Color, side: Color) -> void:
	_form(p,[x,y,x+d,y-d,x+w+d,y-d,x+w,y],top)
	p.rect(x,y,w,h,face)
	_form(p,[x+w,y,x+w+d,y-d,x+w+d,y+h-d,x+w,y+h],side)

static func _compute(p, x: int, y: int, v: Dictionary, t: float, pulse: float) -> void:
	var count := 2+mini(int(v.get("racks",0)),4)
	var share := clampf(float(v.get("free",0))/maxf(1,float(v.get("capacity",1))),0.0,1.0)
	var occupied := ceili((1.0-share)*count*3)
	for i in 6:
		var ox := x+9*i
		var oy := y-i*2
		p.line(ox-1,oy+9,ox+9,oy+7,BLUE)
		if i>=count: continue
		_block(p,ox,oy,8,9,3,STEEL,BLUE,DEEP)
		for row in 3:
			var led := MINT if i*3+row<occupied else STEEL
			if v.get("pulse_kind","")=="rack" and pulse>0.2 and i==count-1: led=Color("#dcf1cc")
			p.rect(ox+1,oy+1+row*2,5,1,led)
		p.rect(ox+1,oy+7,1,1,MINT if int(t*2+i)%4==0 else STEEL)

static func _lab(p, x: int, y: int, v: Dictionary, t: float) -> void:
	var running := bool(v.get("running",false))
	_block(p,x-10,y+1,18,4,3,STEEL,BLUE,DEEP)
	p.rect(x-7,y-10,2,12,STEEL)
	p.rect(x+6,y-11,2,12,DEEP)
	p.line(x-6,y-11,x-2,y-14,VIOLET)
	p.line(x-2,y-14,x+3,y-14,LILAC)
	p.line(x+3,y-14,x+6,y-10,VIOLET)
	var h := 3 if running else 7
	p.rect(x-6,y-h,4,2,VIOLET)
	p.rect(x+3,y-h,4,2,VIOLET)
	if running:
		p.dot(x,y-3+roundi(sin(t*4)),2,LILAC)

static func _vault(p, x: int, y: int, v: Dictionary, t: float, pulse: float) -> void:
	_block(p,x,y,20,9,4,COPPER,CLAY,DEEP)
	p.rect(x+3,y+1,13,3,INK)
	var stacks := clampi(floori(log(1.0+maxf(0,float(v.get("cash",0))))/6.0),0,6)
	for i in stacks:
		p.rect(x+2+(i%3)*5,y-1-floori(i/3.0)*2,4,2,HONEY)
	p.rect(x+1,y+8,18,1,Color("#715452"))
	if float(v.get("revenue",0))>0:
		var seats := maxf(1.0,float(v.get("humans",0))+float(v.get("agents",0)))
		var rate := float(v.get("revenue",0))
		var speed := 2.0 + 0.26*log(1.0+rate)
		var denomination := clampi(2+roundi(sqrt(rate/seats)),3,10)
		var y_receipt := y-10+int(fposmod(t*speed,10))
		p.rect(x+9,y_receipt,denomination,4,Color("#ffdda0"))
		p.rect(x+9,y_receipt+1,denomination-1,1,COPPER)
		if v.get("pulse_kind","")=="fee" and pulse>0.15:
			p.line(x+7,y_receipt-2,x+5,y_receipt-5,HONEY)
			p.line(x+11+denomination,y_receipt-2,x+13+denomination,y_receipt-5,HONEY)

static func _settlement(p, x: int, y: int, v: Dictionary, t: float, maximum: int) -> void:
	var coverage := clampf(float(v.get("humans",0))/8.0e9,0.0,1.0)
	for i in maximum:
		var dx := x+i*5
		var dy := y+roundi(sin(i*0.75)*2)
		var h := 2+_hash(i,5)%5
		p.rect(dx,dy-h,4,h,DEEP)
		p.rect(dx,dy-h,3,1,STEEL)
		if i<ceili(maximum*coverage):
			p.rect(dx+1,dy-2,2,1,HONEY if int(t+i)%9!=0 else COPPER)

static func _well(p, v: Dictionary, t: float, pulse: float) -> void:
	var center := Vector2(190,119)
	# The lower faces taper toward the viewer; the terraced void is cut into the same land.
	_oval(p,190,134,123,45,Color("#334956"))
	_oval(p,188,123,124,43,Color("#596c71"))
	_oval(p,189,118,124,42,Color("#aaa48b"))
	_oval(p,190,116,118,37,Color("#354953"))
	for tier in 5:
		_oval(p,190,116+tier*2,114-tier*16,34-tier*4,Color("#526773") if tier%2==0 else Color("#455766"))
		_oval(p,190,113+tier*2,112-tier*16,31-tier*4,Color("#203343") if tier%2==0 else Color("#2a3d4d"))
		_arc(p,Vector2(190,115+tier*2),Vector2(113-tier*16,32-tier*4),0.28,2.72,0.0,Color("#92a49a"))
		for j in 10:
			var a := 3.34+j*0.285
			var gate := Vector2(190,115+tier*2)+Vector2((110-tier*16)*cos(a),(29-tier*4)*sin(a))
			p.rect(gate.x,gate.y,2,2,Color("#788988") if (j+tier)%3 else Color("#b1aa8f"))
	for i in 18:
		var a := TAU*i/18.0
		var base := center+Vector2(cos(a)*120,sin(a)*39)
		p.line(base.x,base.y,base.x+cos(a)*5,base.y+sin(a)*2,Color("#817e72"),2)
	_oval(p,190,122,31,11,INK)
	# An observing eye is physically hoisted up from the records.
	p.line(154,81,186,115,DEEP,3)
	p.line(154,80,186,114,STEEL)
	p.line(221,78,197,113,DEEP,3)
	p.line(221,77,197,112,STEEL)
	for dock in [154,221]:
		_block(p,dock-5,81,10,5,3,PALE,BLUE,DEEP)
		p.rect(dock,69,2,13,DEEP)
		p.line(dock-3,78,dock+1,70,STEEL)
		p.rect(dock-2,68,7,3,COPPER)
	var ey := 117+roundi(sin(t*0.8)*2)
	_oval(p,191,ey,18,7,CLAY)
	_oval(p,191,ey-2,18,6,COPPER)
	_oval(p,191,ey-2,12,4,Color("#e9cf9e"))
	_oval(p,192,ey-2,4,4,INK)
	p.rect(192,ey-4,1,2,MINT)
	_settlement(p,21,84,v,t,13)
	for i in 14:
		var x := 285+(i%7)*7+(i/7)*3
		var y := 60+(i%4)+(i/7)*6
		var h := 2+_hash(i,12)%6
		_block(p,x,y-h,3,h,2,Color("#b3ad97"),STEEL,BLUE)
	for i in 9:
		_block(p,269+i*8,84+(i%3)*2,5,3,3,PALE,STEEL,BLUE)
	# The narrow gauge railway follows the near retaining wall to the audit workshops.
	_form(p,[0,187,118,160,176,161,243,151,322,160,400,149,400,164,318,174,244,165,178,176,111,173,0,202],Color("#3b4e58"))
	_form(p,[0,186,118,159,175,160,244,150,324,159,400,148,400,152,324,164,244,155,175,165,118,164,0,191],Color("#b0a78e"))
	for i in 9:
		var x := 80+i*12
		p.line(x,181-i,x+3,177-i,Color("#7b8581"))
	_compute(p,48,180,v,t,pulse)
	var counts: Array = v.get("agent_counts",[])
	var auditors := int(counts[2]) if counts.size()>2 else 0
	for i in 4:
		var x := 221+i*17
		var y := 163+i*2
		_block(p,x,y,12,7,4,Color("#b4b0a0"),STEEL,BLUE)
		if auditors>0:
			p.rect(x+3,y+2,5,2,VIOLET)
			p.rect(x+3+(int(t*3)+i)%4,y+2,1,1,LILAC)
	_lab(p,320,161,v,t)
	_vault(p,159,172,v,t,pulse)

static func _joint(p, x: int, y: int, rx: int, ry: int) -> void:
	_oval(p,x+1,y+2,rx,ry,INK)
	_oval(p,x,y,rx,ry,COPPER)
	_oval(p,x+1,y+1,rx-3,ry-3,CLAY)
	_oval(p,x,y,rx-5,ry-5,DEEP)
	p.rect(x-2,y-1,4,3,STEEL)

static func _atlas(p, v: Dictionary, t: float, pulse: float) -> void:
	# Cool rim against the bronze shoulder. The supporting forearm covers the lower limb.
	_arc(p,Vector2(241,95),Vector2(117,30),PI,TAU,-0.15,BLUE)
	p.draw_texture(_globe(84), Vector2(155,9))
	# Sentinel in side view: stepped brow, bridge, cheek recess and respirator.
	_form(p,[0,209,12,172,30,154,44,117,51,94,58,72,72,64,86,50,111,44,126,49,137,62,139,76,132,86,129,99,140,112,157,118,169,138,175,166,154,194,118,222,0,230],INK)
	_form(p,[0,211,15,173,38,149,48,120,64,101,77,100,97,115,122,105,145,121,155,149,138,180,91,210,38,229,0,229],Color("#7e5754"))
	_form(p,[18,175,39,150,52,120,68,112,79,120,68,139,48,158,31,180],COPPER)
	_form(p,[59,96,55,82,65,67,79,60,87,50,110,47,124,51,134,63,133,73,126,82,125,96,111,108,100,116,80,110,69,103],Color("#b88866"))
	_form(p,[56,81,65,68,80,63,90,54,108,50,119,52,101,58,89,67,74,72,68,83],Color("#e4bc86"))
	_form(p,[58,86,70,76,84,74,83,80,72,84,68,91,61,91],DEEP)
	p.rect(65,84,9,2,MINT)
	_form(p,[58,91,65,89,67,92,62,98,65,101,61,105,54,104,55,100,52,98],COPPER)
	_form(p,[67,96,78,89,85,89,82,101,76,110,67,106],Color("#77514d"))
	for i in 4:
		p.line(71+i*3,101-i,68+i*3,107-i,DEEP)
	_form(p,[91,68,106,61,118,64,126,72,126,84,118,95,106,101,91,95,85,84],Color("#986952"))
	_joint(p,108,79,14,12)
	for i in 4:
		p.line(118+i*3,84+i,129+i*2,103+i*2,DEEP,2)
	# Chunky peened shoulder plates and separate telescoping piston.
	_form(p,[70,122,95,111,117,111,137,121,150,139,147,151,127,147,103,146,74,149,58,142],COPPER)
	_form(p,[67,124,95,114,117,115,128,120,111,119,92,122,70,132],Color("#ddba86"))
	_form(p,[61,149,81,152,107,148,124,151,108,160,77,163,54,161],Color("#936750"))
	_form(p,[50,164,77,167,104,164,116,165,97,176,65,178,42,175],Color("#ab7958"))
	for rivet in [Vector2(76,141),Vector2(131,143),Vector2(61,158),Vector2(49,172)]:
		p.rect(rivet.x,rivet.y,2,2,DEEP)
	# This massive, stepped service arm physically cradles the bottom of Earth.
	_form(p,[102,216,128,176,155,159,195,151,212,152,239,160,269,151,292,136,315,128,335,121,351,108,358,112,353,132,332,145,308,153,289,170,263,182,229,189,196,183,170,188,145,221,130,230,100,230],INK)
	_form(p,[117,208,140,179,163,164,196,156,218,160,236,166,264,162,287,151,313,136,336,128,352,118,347,129,326,141,303,149,284,166,257,177,228,183,198,177,167,183,139,214],Color("#8b6252"))
	_form(p,[140,179,162,163,198,154,216,157,231,162,222,164,197,160,166,168,147,183],Color("#ddba86"))
	_form(p,[242,166,267,158,292,143,310,136,306,142,287,153,269,164,250,169],COPPER)
	# Fingers curl against the night-side limb; daylight edges reveal each hinge.
	_form(p,[293,150,304,137,310,128,312,117,317,113,320,119,317,130,310,142,304,147],Color("#a57d60"))
	p.line(311,130,315,118,PALE)
	_form(p,[304,146,321,134,329,126,333,113,339,108,342,112,337,126,328,137,319,142],COPPER)
	p.line(331,125,337,112,Color("#e1be86"))
	_form(p,[320,139,338,129,348,121,351,111,357,106,359,111,355,122,347,131,337,136],Color("#8c6c5a"))
	for i in 4:
		p.line(43+i*5,172,40+i*5,178,DEEP)
	for i in 5:
		var ox := 71+i*10
		var oy := 132-roundi(sin(i*0.7)*4)
		p.line(ox,oy,ox+7,oy-1,Color("#a57757"))
		p.rect(ox+1,oy+3,1,1,Color("#e3b880"))
	# Maintenance stair and the torso counterweight remain legible at full silhouette scale.
	p.line(30,186,63,167,DEEP,2)
	for i in 7:
		p.rect(29+i*5,185-i*3,4,1,STEEL)
	_form(p,[68,181,74,179,94,177,90,186,78,192,63,194],DEEP)
	for i in 4: p.line(69+i*5,184,67+i*5,189,STEEL)
	_joint(p,153,184,16,12)
	p.line(166,185,207,175,STEEL,3)
	p.line(168,184,207,174,PALE)
	_arc(p,Vector2(241,95),Vector2(117,30),0.05,2.5,-0.15,Color("#a39986"))
	for i in 9:
		var a := 0.21+i*0.25
		var stop := Vector2(241,95)+Vector2(117*cos(a),30*sin(a)).rotated(-0.15)
		p.rect(stop.x-1,stop.y-1,2,2,STEEL if i%3 else COPPER)
	# Foreground service deck provides an unbroken baseline for the interactive modules.
	_form(p,[0,213,36,202,89,198,141,210,204,200,267,203,306,192,352,196,400,181,400,230,0,230],DEEP)
	_form(p,[0,211,39,200,87,196,141,207,205,197,269,200,306,190,352,193,400,179,400,183,352,198,306,195,269,204,205,202,141,212,87,201,39,205,0,216],STEEL)
	_settlement(p,2,204,v,t,13)
	_compute(p,172,187,v,t,pulse)
	_lab(p,292,192,v,t)
	_vault(p,243,200,v,t,pulse)
	var counts: Array = v.get("agent_counts",[])
	var a4 := int(counts[3]) if counts.size()>3 else 0
	for i in 4:
		_block(p,322+i*12,187-i*3,8,6,3,STEEL,BLUE,INK)
		if a4>0: p.rect(323+i*12,188-i*3,4,1,VIOLET if (int(t)+i)%3 else LILAC)

static func _mirror_texture() -> Texture2D:
	if globes.has("lens"): return globes["lens"]
	var r := 80
	var img := Image.create(2*r+3,2*r+3,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var shells := PackedColorArray([Color("#141b28"),Color("#1b2736"),Color("#233443"),Color("#2d4451"),Color("#49606a"),Color("#798488")])
	for y in img.get_height():
		for x in img.get_width():
			var u := (x-r-1)/float(r)
			var v := (y-r-1)/float(r)
			var d := u*u+v*v
			if d>1: continue
			var fresnel := pow(d,3.4)
			var key := clampf((0.66-u*0.47-v*0.68),0.0,1.0)
			var c := shells[clampi(floori(fresnel*(2.0+key*3.3)),0,5)]
			# The large bent reflection is cut by the lens rim and changes width with curvature.
			var reflected := v+0.58*u+0.89-0.28*u*u
			if reflected>0 and reflected<0.10+0.14*fresnel and u<0.2:
				c=Color("#374553") if reflected<0.085 else Color("#263342")
			if d>0.96 and key>0.77: c=PALE
			if d>0.968 and u>0.2 and v>0.2: c=Color("#a78478")
			img.set_pixel(x,y,c)
	globes["lens"]=ImageTexture.create_from_image(img)
	return globes["lens"]

static func _window(p, x: int, y: int, t: float) -> void:
	# The original room as a real architectural reflection, down to the tiny desk and CRT.
	_form(p,[x,y+4,x+37,y,x+39,y+26,x+1,y+32],Color("#745252"))
	_form(p,[x+2,y+5,x+35,y+2,x+36,y+23,x+4,y+28],Color("#c79262"))
	_form(p,[x+3,y+6,x+33,y+3,x+33,y+12,x+3,y+16],Color("#e8bf82"))
	p.line(x+4,y+15,x+32,y+11,CLAY)
	p.line(x+3,y+5,x+34,y+1,COPPER)
	p.line(x+7,y+24,x+34,y+20,DEEP,2)
	p.rect(x+21,y+13,10,8,Color("#605754"))
	p.rect(x+22,y+14,7,5,INK)
	p.rect(x+23,y+15,5,3,MINT if int(t)%5 else STEEL)
	p.rect(x+24,y+18,2,1,Color("#e2d8ba"))
	p.rect(x+12,y+17,3,4,DEEP)
	p.rect(x+10,y+20,6,5,DEEP)
	p.line(x+7,y+5,x+8,y+26,Color("#925f4e"))
	p.rect(x+32,y+20,1,4,Color("#eadfc0"))

static func _lens(p, v: Dictionary, t: float, pulse: float) -> void:
	var center := Vector2(240,96)
	# A thin backlit crescent grounds the impossible mirror in a real orbital installation.
	_arc(p,center,Vector2(91,85),3.2,6.11,-0.38,Color("#514a5b"),2)
	_arc(p,center,Vector2(84,83),2.8,5.63,0,Color("#ab8880"),2)
	# A machined optical housing, with cast toes and three independently bolted arc segments.
	for seg in 3:
		var start := 0.36+0.66*seg
		_arc(p,center,Vector2(86,85),start,start+0.57,0,BLUE,5)
		_arc(p,center,Vector2(88,87),start,start+0.49,0,STEEL)
		for j in 3:
			var angle := start+0.09+j*0.17
			var pos := center+Vector2(86*cos(angle),85*sin(angle))
			p.rect(pos.x,pos.y,2,2,COPPER)
	_form(p,[177,151,184,154,178,165,175,176,160,180,167,173,171,159],DEEP)
	p.line(169,174,178,157,STEEL,2)
	_form(p,[305,150,313,141,323,143,331,156,344,159,333,163,322,159,316,148,312,151],BLUE)
	p.draw_texture(_mirror_texture(),center-Vector2(81,81))
	p.draw_texture(_globe(31),Vector2(249,38))
	_arc(p,Vector2(281,70),Vector2(37,11),0.2,2.7,-0.28,Color("#79939a"))
	_window(p,188,102,t)
	for reflection in [Vector2(203,83),Vector2(229,55),Vector2(246,107),Vector2(274,106),Vector2(250,140)]:
		p.rect(reflection.x,reflection.y,1,1,BLUE)
	_arc(p,center,Vector2(77,77),3.65,4.68,0,Color("#8f999b"))
	_arc(p,center,Vector2(79,76),0.17,1.36,0,Color("#b39078"))
	# The near limb hides the rear rails. Five real contract cohorts share its foundry.
	var counts: Array = v.get("agent_counts",[])
	# Their outer ends are embedded in the near face of one orbital colony.
	_form(p,[0,20,11,17,16,26,12,47,17,58,13,77,21,89,18,108,26,120,22,140,32,154,28,176,39,189,33,210,0,226],DEEP)
	for j in 5:
		var by := 32+j*27
		var bx := j*3
		_form(p,[bx,by,bx+12,by-4,bx+20,by-1,bx+18,by+4,bx+5,by+7,bx+2,by+18,bx,by+18],BLUE)
		p.line(bx+2,by+5,bx+16,by+1,STEEL)
		p.line(bx+5,by+9,bx+12,by+17,BLUE,2)
	for g in 5:
		var cy := 36+g*27
		var x0 := -8+g*4
		# The furthest tracks approach the lens limb and turn away at its surface.
		var span := int([190,165,151,145,155][g])
		var x1 := x0+span
		var y1 := cy+24
		var steel := BLUE.lightened(g*0.028)
		_form(p,[x0,cy+1,x0+25,cy-1,x0+span*0.57,cy+3,x0+span*0.86,cy+12,x1,cy+20,x1+9,y1+7,x1+3,y1+9,x0+span*0.86,cy+17,x0+span*0.54,cy+10,x0+25,cy+5,x0,cy+7],DEEP)
		_form(p,[x0,cy,x0+23,cy-3,x0+span*0.57,cy+1,x0+span*0.86,cy+10,x1+3,cy+20,x1+6,cy+24,x0+span*0.86,cy+13,x0+span*0.56,cy+5,x0+22,cy,x0,cy+3],steel)
		var clasp := x0+roundi(span*0.83)
		_block(p,clasp,cy+6,6,4,2,STEEL,BLUE,DEEP)
		# The service galleries have recessed doors and repeatable supporting arches.
		for bay in 4:
			var bx := x0+22+bay*19
			var by := cy+4+maxi(0,bay-1)
			p.line(bx,by,bx+3,by+7,BLUE,2)
			p.line(bx+3,by+7,bx+10,by,BLUE)
			p.rect(bx+2,by+2,2,1,Color("#a4a7a1"))
		for k in 3:
			var x := x0+19+k*23
			var y := cy-2+maxi(0,k*5-3)
			var active := counts.size()>g and int(counts[g])>0
			_block(p,x,y-6,11,6,3,Color("#839397"),BLUE,DEEP)
			match g:
				0:
					p.line(x+2,y-5,x+6,y-10,PALE)
					p.rect(x+5,y-11,4,2,STEEL)
				1:
					p.rect(x+3,y-12,2,7,COPPER)
					p.line(x+2,y-12,x+10,y-12,STEEL)
					p.rect(x+9,y-12,1,4,PALE)
				2:
					_form(p,[x+1,y-7,x+3,y-12,x+8,y-14,x+12,y-11,x+10,y-8,x+6,y-6],STEEL)
					p.rect(x+6,y-13,3,2,VIOLET)
				3:
					p.rect(x+1,y-12,3,7,CLAY)
					p.rect(x+7,y-15,3,9,COPPER)
					p.rect(x,y-13,5,2,STEEL)
					p.rect(x+6,y-15,5,2,PALE)
				4:
					_form(p,[x-2,y-6,x+4,y-17,x+9,y-19,x+11,y-16,x+7,y-13,x+4,y-6],VIOLET)
					p.line(x+4,y-15,x+8,y-17,LILAC)
					p.rect(x+8,y-17,1,2,INK)
			if active:
				p.rect(x+1,y-4,7,1,VIOLET if g<4 else LILAC)
				p.rect(x+6,y-12+(int(t*1.7+k)%2),2,1,HONEY)
		if counts.size()>g and int(counts[g])>0:
			var f := fposmod(t*0.19+g*0.19,1.0)
			var px := x0+span*0.50+span*0.48*f
			var py := cy+3+8.5*f+8.0*f*f
			p.rect(px,py-3,5,3,HONEY)
			p.rect(px+1,py-2,3,1,CLAY)
			if v.get("pulse_kind","")=="agent" and pulse>0.15 and g==4:
				p.line(x1-13,y1-5,x1-1,y1-1,LILAC,2)
	# Counterweight, cooling vent sections and foreground print works.
	_form(p,[0,219,42,207,97,202,135,191,174,190,208,176,246,178,276,164,315,164,354,154,400,157,400,230,0,230],INK)
	_form(p,[0,216,42,203,99,198,134,187,173,186,208,172,246,174,277,160,313,160,354,150,400,153,400,160,354,156,315,166,278,167,248,180,208,178,174,192,135,194,100,204,43,209,0,222],STEEL)
	for i in 6:
		var x := 263+i*21
		p.line(x,174-i*2,x+6,189-i*2,BLUE,2)
		p.line(x+6,189-i*2,x+15,172-i*2,DEEP,2)
	_compute(p,277,157,v,t,pulse)
	_lab(p,362,152,v,t)
	_settlement(p,199,175,v,t,10)
	_vault(p,137,187,v,t,pulse)
	# Paper takes a real path round the pay-office drum and down into its receiving tray.
	_block(p,78,203,30,7,6,STEEL,DEEP,INK)
	_oval(p,93,194,13,11,INK)
	_oval(p,92,192,13,10,COPPER)
	_oval(p,91,192,9,7,Color("#70574c"))
	for spoke in 4:
		var angle := spoke*PI/2 + (t*0.7 if float(v.get("revenue",0))>0 else 0.0)
		p.line(91,192,91+cos(angle)*8,192+sin(angle)*6,COPPER)
	p.rect(90,191,3,2,HONEY)
	if float(v.get("revenue",0))>0.0:
		_form(p,[94,182,99,182,111,185,115,189,120,190,131,188,132,190,120,193,113,192,109,188],Color("#e6c587"))
		var dx := 102+int(fposmod(t*5,9))
		p.rect(dx,184+(dx-102)/4,3,1,CLAY)
	var note_piles := clampi(floori(log(1.0+maxf(0.0,float(v.get("cash",0))))/3),0,13)
	for k in note_piles:
		var ix := 114+(k%4)*5
		var iy := 194-floori(k/4.0)*3-(k%4)
		p.rect(ix,iy,6,3,COPPER)
		p.rect(ix,iy,5,1,HONEY)
		p.rect(ix+1,iy+1,2,1,Color("#f6d9aa"))
	# The paper from each shift joins the same physical archive spindle.
	for i in 4:
		var x := 161+i*19
		var y := 190-i*4
		_block(p,x,y,13,6,4,COPPER,Color("#8c7059"),DEEP)
		for jj in 2: p.rect(x+1,y+1+jj*2,10,1,Color("#d6ad79"))
	p.line(132,211,199,198,BLUE)
	p.line(205,198,249,198,BLUE)
	for i in 7: p.rect(128+i*16,216-(i%5)*3,4,1,BLUE)
