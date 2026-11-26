extends RefCounted
## Open-air coastal archive, orbital computer and stellar collector. The model is a projected field.
## Fixed plates are generated at the same texel size as the animated machinery.

const ComputeLoad = preload("res://preview/compute_load.gd")
const CrowdUnits = preload("res://preview/argus/crowd_units.gd")
const INK := Color("#141d2b")
const DEEP := Color("#263242")
const BLUE := Color("#40596e")
const STEEL := Color("#879799")
const PALE := Color("#c2c7b8")
const CLAY := Color("#a96852")
const COPPER := Color("#c28d61")
const HONEY := Color("#ffcf73")
const MINT := Color("#7dd8c2")
const VIOLET := Color("#b39bc8")
const LILAC := Color("#ddc5de")
const COATS := [Color("#c27959"), Color("#68b5a2"), Color("#cfac66"), Color("#a590b9")]
const MIMIR_FOCUS := Vector2(190,57)
const ATLAS_FOCUS := Vector2(258,67)
const ALEPH_FOCUS := Vector2(268,68)
const AGENT_HEADS := [Vector2(0,-11),Vector2(2,-15),Vector2(0,-13),Vector2(3,-14)]
const STELLAR_HEADS := [Vector2(0,-23),Vector2(3,-27),Vector2(0,-22),Vector2(0,-23),Vector2(3,-19)]

static var geography: Image
static var plates: Dictionary = {}
static var globes: Dictionary = {}
static var projections: Dictionary = {}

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

static func _coordinates(numbers: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0,numbers.size(),2):
		points.append(Vector2(numbers[i],numbers[i+1]))
	return points

static func _film_shape(img: Image, coordinates: Array, color: Color) -> void:
	var points := _coordinates(coordinates)
	var bounds := Rect2(points[0],Vector2.ZERO)
	for at in points:
		bounds=bounds.expand(at)
	for y in range(maxi(0,floori(bounds.position.y)),mini(img.get_height(),ceili(bounds.end.y)+1)):
		for x in range(maxi(0,floori(bounds.position.x)),mini(img.get_width(),ceili(bounds.end.x)+1)):
			if Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5),points):
				img.set_pixel(x,y,color)

static func _ghost(level: int) -> Texture2D:
	if projections.has(level):
		return projections[level]
	# An optical interference print. It has no opaque silhouette; the world's coast, clouds
	# or stars stay visible through its features. The three masks age with the company.
	var film := Image.create(112,97,false,Image.FORMAT_RGBA8)
	film.fill(Color.TRANSPARENT)
	var tint := Color("#addbd0") if level==7 else Color("#c6d6dc") if level==8 else Color("#efc6aa")
	var mist := Color(tint,0.22)
	var skin := Color(tint,0.46)
	var edge := Color(tint,0.83)
	var deep := Color("#203747",0.32)
	_film_shape(film,[6,95,20,81,26,70,21,57,19,41,23,29,34,14,47,8,64,8,76,15,84,26,86,38,84,44,89,56,93,61,88,64,85,64,87,69,84,72,85,77,80,82,70,82,65,88,64,96],mist)
	# Brow plane, bridge, far eye socket, cheek, lip seam, jaw and rear skull.
	_film_shape(film,[26,34,33,22,47,13,62,13,75,18,82,28,82,34,73,29,60,25,41,27],skin)
	_film_shape(film,[30,36,43,32,58,33,70,39,65,43,52,37,39,37],skin)
	_film_shape(film,[41,42,48,39,59,40,65,44,62,47,57,44,50,43,44,45],edge)
	_film_shape(film,[45,46,51,43,57,44,60,46,55,47,49,46],deep)
	_film_shape(film,[70,39,77,36,84,39,84,42,77,41,73,44],edge)
	_film_shape(film,[72,43,78,42,83,44,81,46,75,46],skin)
	_film_shape(film,[69,42,72,43,73,51,80,57,86,59,91,60,88,63,78,63,72,60,67,59,71,56],skin)
	_film_shape(film,[43,51,54,50,63,53,65,57,56,61,47,61],mist)
	_film_shape(film,[50,66,58,65,67,61,71,61,66,67,58,71],skin)
	_film_shape(film,[70,69,77,67,85,68,86,70,80,71,72,70],edge)
	_film_shape(film,[73,73,80,73,84,72,83,75,77,76],skin)
	_film_shape(film,[44,68,52,74,66,79,79,79,83,77,79,82,69,83,59,81,49,76],edge)
	_film_shape(film,[20,42,22,37,28,36,32,39,33,51,29,59,25,56,26,47],skin)
	_film_shape(film,[22,70,29,59,37,64,45,74,55,83,34,78,20,89],mist)
	if level==7:
		_film_shape(film,[23,25,31,15,46,9,63,8,68,11,56,12,44,14,29,22],edge)
		_film_shape(film,[46,28,52,23,58,23,63,28,59,31,52,32],skin)
		_film_shape(film,[49,28,55,25,61,28,57,29,53,29],edge)
	elif level==8:
		_film_shape(film,[16,80,28,73,42,78,57,87,61,94,53,95,41,86,29,81,20,84],skin)
		_film_shape(film,[17,29,22,19,36,8,53,4,65,6,47,8,32,14,23,22],skin)
	else:
		_film_shape(film,[27,29,42,15,58,11,73,14,81,20,90,33,88,34,80,23,72,18,57,15,43,19],edge)
		_film_shape(film,[14,47,15,34,25,18,39,8,46,6,30,19,21,32],skin)
		_film_shape(film,[16,63,24,69,31,69,42,74,51,79,37,76,25,74],skin)
	# Sparse gaps break the neck and back into light, while preserving a stable profile.
	for y in 97:
		for x in 112:
			var col := film.get_pixel(x,y)
			if col.a==0: continue
			var fringe := clampf((43.0-x)/38.0,0,1)+clampf((y-77.0)/20.0,0,1)*0.4
			if (y%7==2 and (x<73 or y>69)) or _hash(x/3,y/2)<floori(80*fringe):
				col.a*=0.10
			elif y%4==0: col.a*=0.51
			film.set_pixel(x,y,col)
	projections[level]=ImageTexture.create_from_image(film)
	return projections[level]

static func _apparition(p,level: int, bounds: Rect2,v: Dictionary,t: float,pulse: float) -> void:
	var learned := bool(v.get("product_learned",false))
	var complete := str(v.get("pulse_kind",""))=="research" and not bool(v.get("running",false))
	var light := 1.0 if learned or complete and pulse>0.0 else 0.84
	var place := bounds
	place.position.y+=roundi(sin(t*0.74+level)*1.4)
	p.draw_texture_rect(_ghost(level),place,false,Color(1,1,1,light))
	var eye := place.position+Vector2(55.0/112*place.size.x,44.0/97*place.size.y)
	if learned or complete and pulse>0.1:
		p.rect(eye.x,eye.y,3,1,MINT)
	if complete and pulse>0.05:
		var bright := Color(LILAC,pulse*0.65)
		var r := 8.0+24.0*(1.0-pulse)
		_arc(p,eye,Vector2(r,r*0.53),0.15,2.7,-0.18,bright,2)

static func _module_count(v: Dictionary, base: int, limit: int) -> int:
	return mini(limit,base+maxi(0,int(v.get("racks",0))))

static func _server(p, at: Vector2, size: float, index: int, banks: Vector3i, bank: int, v: Dictionary, t: float, pulse: float) -> void:
	# Unshrouded, upright backplane. Each blade casts its own shadow against the rail.
	var slots := banks[bank]/3
	var total := banks.x+banks.y+banks.z
	var x := roundi(at.x)
	var y := roundi(at.y)
	var w := maxi(5,roundi(13*size))
	var h := maxi(4,roundi(15*size))
	var d := maxi(2,roundi(5*size))
	_block(p,x-2,y,w+3,maxi(2,h/4),d,STEEL,DEEP,INK)
	if index>=slots:
		p.line(x,y-1,x+w,y-1,BLUE)
		return
	var new_rack := str(v.get("pulse_kind",""))=="rack" and pulse>0.0 and index==slots-1
	var lift := roundi(pulse*pulse*10.0) if new_rack else 0
	for blade in 3:
		var sx := x+blade*maxi(2,roundi(w/3.0))
		var sy := y-blade-lift
		var channel := ComputeLoad.bank_index(banks,bank,index*3+blade)
		var foot: Color = p.compute_load.pixel_light(channel,total,0.0)
		var core: Color = p.compute_load.pixel_light(channel,total,0.48)
		var crown: Color = p.compute_load.pixel_light(channel,total,0.92)
		var face := DEEP.lerp(core,0.36)
		_form(p,[sx,sy,sx,sy-h,sx+d,sy-h-d,sx+d,sy-d],face)
		p.line(sx,sy-h,sx+d,sy-h-d,crown)
		p.line(sx+1,sy-1,sx+1,sy-h+1,DEEP.lerp(core,0.52))
		p.rect(sx+d-1,sy-h+2,1,maxi(2,h/3),core)
		p.rect(sx+1,sy,2,1,foot)
		if (int(t*6.0)+blade+index)%13==0 and core.v>0.60:
			p.rect(sx+d-1,sy-h+1,1,2,core.lightened(0.30))
	if new_rack and pulse>0.12:
		p.line(x-4,y-4,x-6,y-7,MINT,2)
		p.line(x+w+4,y-h,x+w+7,y-h-3,MINT,2)

static func _lab(p, at: Vector2, level: int, v: Dictionary, t: float,pulse: float) -> void:
	var x := roundi(at.x)
	var y := roundi(at.y)
	var run := bool(v.get("running",false))
	var complete := str(v.get("pulse_kind",""))=="research" and not run and pulse>0.08
	var learned := bool(v.get("product_learned",false))
	var cy := y-10+(roundi(sin(t*3.6)*2) if run else 0)
	if level==7:
		# A geological core is lifted into an uncased vertical sample rack.
		_block(p,x-16,y+1,29,5,6,PALE,BLUE,DEEP)
		for side: int in [-1,1]:
			p.line(x+side*13,y,x+side*9,y-27,STEEL,3)
			p.line(x+side*12,y-7,x+side*8,y-20,VIOLET)
		p.line(x-9,y-27,x+9,y-27,PALE,3)
		p.line(x,y-27,x,cy-5,LILAC)
		_block(p,x-4,cy-5,7,11,3,VIOLET,Color("#866f91"),DEEP)
		p.rect(x-4,cy-3,7,2,LILAC)
		p.rect(x-4,cy+2,7,1,COPPER)
		if run: p.line(x-8,cy+1,x+7,cy+1,LILAC)
	elif level==8:
		# Three free-flying interferometers point visibly towards one open target.
		for offset: Vector2 in [Vector2(-17,-4),Vector2(14,-4),Vector2(3,-23)]:
			var o := at+offset
			var f := (Vector2(x,cy)-o).normalized()
			var q := Vector2(-f.y,f.x)
			p.poly(PackedVector2Array([o-q*7,o-f*4-q*4,o-f*4+q*4,o+q*7,o+f*2]),VIOLET)
			p.line(o.x-q.x*6,o.y-q.y*6,o.x+q.x*6,o.y+q.y*6,LILAC)
			p.line(o.x,o.y,o.x+f.x*5,o.y+f.y*5,PALE)
			if run: p.line(o.x+f.x*5,o.y+f.y*5,x,cy,Color(LILAC,0.74))
		p.dot(x,cy,4,LILAC if run else VIOLET)
		p.rect(x,cy-2,2,2,MINT if learned else BLUE)
	else:
		# The stellar-scale experiment uses two separately orbiting pieces of one gravity mirror.
		_arc(p,Vector2(x,cy),Vector2(19,12),1.53,3.76,-0.21,VIOLET,3)
		_arc(p,Vector2(x,cy),Vector2(19,12),4.35,6.47,-0.21,LILAC,3)
		_arc(p,Vector2(x,cy),Vector2(15,10),1.76,3.63,-0.21,STEEL)
		_arc(p,Vector2(x,cy),Vector2(15,10),4.52,6.26,-0.21,STEEL)
		_block(p,x-4,y+3,11,3,3,STEEL,BLUE,INK)
		p.dot(x,cy,4,Color("#e5bb88") if run else VIOLET)
		p.dot(x+1,cy-1,3,INK)
		if run:
			_arc(p,Vector2(x,cy),Vector2(10,3),t*2.7,t*2.7+4.5,-0.3,LILAC)
	if learned:
		p.rect(x+9,y+2,5,3,LILAC)
		p.rect(x+10,y+1,3,1,MINT)
	if complete:
		var rad := 8.0+(1.0-pulse)*22
		_arc(p,Vector2(x,cy),Vector2(rad,rad*0.63),0.1,2.9,0.1,Color(LILAC,pulse),2)
		_arc(p,Vector2(x,cy),Vector2(rad,rad*0.63),3.4,5.8,0.1,Color(LILAC,pulse),2)

static func _person(p, pos: Vector2, i: int, active: bool,t: float) -> void:
	var x := roundi(pos.x)
	var y := roundi(pos.y)
	p.rect(x-2,y-9,4,3,COPPER if i%2 else PALE)
	p.rect(x-2,y-10,4,2,DEEP if i%3 else CLAY)
	var coat: Color = COATS[i % COATS.size()]
	p.rect(x-2,y-6,4,4,coat)
	p.rect(x-2,y-6,3,1,coat.lerp(PALE,0.36))
	p.rect(x-2,y-2,4,1,CrowdUnits.DENIM)
	p.rect(x-2,y-1,2,2,CrowdUnits.DENIM)
	p.rect(x+1,y-1,1,1,CrowdUnits.DENIM)
	p.rect(x-2,y+1,2,1,CrowdUnits.SHOES)
	p.rect(x+1,y,2,1,CrowdUnits.SHOES)
	if active:
		p.rect(x+3,y-6,2,3,HONEY if (int(t*2)+i)%11 else PALE)
		p.rect(x+1,y-4,3,1,COPPER)

static func _human_activity(v: Dictionary) -> float:
	var scaled := float(v.get("humans",0))/1.0e10
	return scaled/(1.0+scaled)

static func _people(p, at: Vector2,v: Dictionary,t: float) -> void:
	var activity := _human_activity(v)
	for i in 8:
		var pos := at+Vector2(i*6,-(i%3)*2)
		p.rect(pos.x,pos.y+1,6,1,STEEL)
		if i<ceili(activity*8):
			var motion: Transform2D = p.salute.pose(pos,MIMIR_FOCUS,i,13.0)
			p.draw_set_transform_matrix(motion)
			_person(p,pos,i,true,t)
			p.record_payer(motion*(pos+Vector2(0,-10)),i,true,100)
			p.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _agent(p, pos: Vector2, generation: int, active: bool,t: float,flash: float=0.0) -> void:
	var x := roundi(pos.x)
	var y := roundi(pos.y)
	var lit := LILAC if active else STEEL
	var mid := Color("#927f9d") if active else BLUE
	var cycle := roundi(sin(t*2.4+generation)) if active else 0
	match generation:
		0: # A1 walking pair with a docket gripper
			p.rect(x-4,y-7,8,5,mid)
			p.rect(x-3,y-11,7,4,lit)
			p.rect(x-1,y-10,4,1,INK)
			p.line(x-3,y-2,x-4-cycle,y+1,STEEL,2)
			p.line(x+2,y-2,x+3+cycle,y+1,STEEL,2)
		1: # A2 subcontracts from a suspended hook
			p.line(x-4,y,x-3,y-9,STEEL,2)
			p.line(x-3,y-9,x+2,y-15,mid,3)
			p.line(x+2,y-15,x+8,y-12+cycle,lit,2)
			p.line(x+8,y-12+cycle,x+7,y-8+cycle,lit)
		2: # A3 open binocular audit cradle
			_oval(p,x,y-1,6,2,STEEL)
			p.line(x,y-2,x,y-8,mid,2)
			_form(p,[x-6,y-9,x-3,y-13,x+6,y-12,x+8,y-8,x+3,y-5,x-4,y-6],mid)
			p.rect(x-3,y-10,3,3,lit)
			p.rect(x+2,y-10,3,3,lit)
		3: # A4 repair sled with distinct spindles
			p.rect(x-6,y-4,13,4,mid)
			p.rect(x-4,y-10,3,6,lit)
			p.rect(x+2,y-13+cycle,3,9-cycle,lit)
			p.rect(x-6,y-11,7,2,STEEL)
			p.rect(x,y-14+cycle,7,2,STEEL)
		4: # A5 ceramic fin with a split actuator
			_form(p,[x-7,y,x-3,y-8,x+2,y-16,x+7,y-19,x+9,y-16,x+5,y-12,x+2,y-2],mid)
			p.line(x-3,y-5,x+5,y-16,lit,2)
			p.rect(x+4,y-15,3,2,INK)
			p.line(x+1,y-5,x+6,y-8+cycle,STEEL,2)
	if active:
		p.rect(x+6,y-4+cycle,3,2,HONEY)
	if flash>0.12:
		p.line(x-7,y-12,x-11,y-15,Color(LILAC,flash),2)
		p.line(x+8,y-14,x+11,y-18,Color(HONEY,flash),2)

static func _cohort(p, at: Vector2, gen: int,v: Dictionary,t: float,pulse: float) -> void:
	var counts: Array=v.get("agent_counts",[])
	var many := float(counts[gen]) if counts.size()>gen else 0.0
	# Inactive hulls are absent. The bare berth signals qualification before a contract.
	_block(p,roundi(at.x)-9,roundi(at.y)+2,20,3,3,STEEL,BLUE,INK)
	if many<=0: return
	var flash := pulse if v.get("pulse_kind","")=="agent" and gen==int(v.get("level",9))-5 else 0.0
	var focus := MIMIR_FOCUS if int(v.level) == 7 else ATLAS_FOCUS
	var motion: Transform2D = p.salute.pose(at,focus,gen+11,18.0)
	p.draw_set_transform_matrix(motion)
	_agent(p,at,gen,true,t,flash)
	p.record_payer(motion*(at+AGENT_HEADS[gen]),gen+11,false,200)
	if many>=1.0e8:
		var other := at+Vector2(11,3)
		motion = p.salute.pose(other,focus,gen+24,16.0)
		p.draw_set_transform_matrix(motion)
		_agent(p,other,gen,true,t+1.9,flash)
		p.record_payer(motion*(other+AGENT_HEADS[gen]),gen+24,false,200)
	p.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _payoffice(p, at: Vector2, v: Dictionary, t: float, pulse: float) -> void:
	p.funds_at = at+Vector2(13,-3)
	var x := roundi(at.x)
	var y := roundi(at.y)
	var income := float(v.get("revenue",0))
	var wallet := maxf(0,float(v.get("cash",0)))
	# No roof: one can trace the tape over the visible roller into the company bin.
	_block(p,x-18,y+2,36,4,6,STEEL,BLUE,DEEP)
	_oval(p,x-8,y-5,9,8,INK)
	_oval(p,x-8,y-7,9,7,COPPER)
	_oval(p,x-8,y-7,6,5,Color("#795952"))
	for i in 4:
		var a := (t*0.85 if income>0 else 0.0)+i*PI/2
		p.line(x-8,y-7,x-8+5*cos(a),y-7+4*sin(a),PALE)
	p.rect(x-9,y-8,3,2,HONEY)
	if income>0:
		_form(p,[x-8,y-14,x-3,y-14,x+8,y-9,x+11,y-7,x+17,y-9,x+18,y-7,x+11,y-4,x+5,y-7],HONEY)
		var seq := x-2+int(fposmod(t*(1.5+log(1.0+income)*0.30),8))
		p.rect(seq,y-13+(seq-x+2)/2,2,1,CLAY)
	var bundles := clampi(ceili(log(1.0+wallet)/3.0),0,14)
	for i in bundles:
		var sx := x+2+(i%4)*5
		var sy := y+1-(i%4)-floori(i/4.0)*2
		p.rect(sx,sy,5,2,COPPER)
		p.rect(sx,sy,4,1,HONEY)
	if v.get("pulse_kind","")=="fee" and pulse>0.12:
		p.line(x+22,y-9,x+26,y-13,HONEY,2)
		p.line(x+16,y-12,x+16,y-17,HONEY,2)

static func _receipt(p,start:Vector2, bend:Vector2, end:Vector2,v:Dictionary,t:float,phase:float,stamped:bool=false) -> void:
	if float(v.get("revenue",0))<=0: return
	var f := fposmod(t*0.28+phase,1.0)
	var pos := start.lerp(bend,f).lerp(bend.lerp(end,f),f)
	p.rect(pos.x,pos.y,7 if stamped else 5,4 if stamped else 3,HONEY)
	p.rect(pos.x+1,pos.y+1,3,1,CLAY)
	if stamped: p.rect(pos.x+5,pos.y+2,2,2,VIOLET)

static func _paid(v: Dictionary, gen: int) -> bool:
	var counts: Array=v.get("agent_counts",[])
	return counts.size()>gen and int(counts[gen])>0

static func _audit_signed(v: Dictionary) -> bool:
	for quote in v.get("purchases",[]):
		if str(quote.id).ends_with("/audit"):
			return int(quote.count)>0
	return false

static func _audit_connection(p,v:Dictionary,t:float,signed:bool) -> void:
	# Meter on the open A3 dock. One of four service leads is released by the 0.75 contract.
	for port in 4:
		var x := 211+port*5
		var engaged := _paid(v,2) and (port<3 or not signed)
		var color := MINT if engaged else BLUE
		p.rect(x,173,4,4,STEEL)
		p.rect(x+1,174,2,2,color)
		if engaged:
			p.line(x+2,173,x+5,168,color)
			p.line(x+5,168,235+port,161,Color("#538987"))
		else:
			p.line(x+2,173,x+6,176,BLUE)
			p.rect(x+5,176,3,2,STEEL)
	if _paid(v,2):
		p.rect(243,151,5,2,INK)
		var lift := int(fposmod(t*2.1,3))
		p.rect(244,147-lift,7 if signed else 5,4 if signed else 3,HONEY)
		if signed: p.rect(249,149-lift,2,2,VIOLET)

static func _deck(p, contour: Array) -> void:
	var body := contour.duplicate()
	body.append_array([400,230,0,230])
	_form(p,body,DEEP)
	for i in range(0,contour.size()-2,2):
		var a := Vector2(contour[i],contour[i+1])
		var b := Vector2(contour[i+2],contour[i+3])
		p.line(a.x,a.y,a.x+(b.x-a.x),b.y,STEEL,3)
		p.line(a.x,a.y+4,b.x,b.y+4,INK)
		var n := maxi(1,roundi(a.distance_to(b)/12.0))
		for j in n:
			var c := a.lerp(b,float(j)/n)
			p.line(c.x,c.y+5,c.x+4,c.y+12,BLUE)
			p.line(c.x+4,c.y+12,c.x+10,c.y+5,BLUE)

static func _well(p, v: Dictionary, t: float, pulse: float) -> void:
	# A continental coastline is physically cut by a circular archive; trains and piers
	# turn through its terraces. Settlements on the far coast give the cut its true size.
	var active_footprints := ceili(_human_activity(v)*44)
	for i in 44:
		var gx := 8+i*9
		var gy := 60+roundi(sin(i*0.34)*7)+(i%4)*2
		var h := 2+_hash(i,11)%5
		_block(p,gx,gy-h,3+(i%3),h,2,Color("#a6a897"),STEEL,BLUE)
		if i<active_footprints:
			p.rect(gx+1,gy-2,2,1,HONEY)
			_salute_uplink(p,Vector2(gx+1,gy-2),MIMIR_FOCUS,i,9.0)
	_oval(p,190,124,116,39,BLUE)
	_oval(p,189,114,117,37,Color("#a8a58d"))
	_oval(p,189,112,111,33,Color("#344b59"))
	for tier in 5:
		var rx := 105-tier*16
		var ry := 28-tier*4
		var cy := 110+tier*2
		_oval(p,189,cy,rx,ry,Color("#456475") if tier%2 else Color("#536f77"))
		_oval(p,189,cy-1,rx-3,ry-3,Color("#223747"))
		_arc(p,Vector2(189,cy),Vector2(rx,ry),0.25,2.85,0,Color("#92a49a"))
		for i in 10:
			var a := 3.35+i*0.29
			p.rect(189+cos(a)*(rx-2),cy+sin(a)*(ry-2),2,2,Color("#81919a"))
	# The data beam and the free-standing projection are separate from every piece of hardware.
	_oval(p,189,118,23,6,INK)
	for i in 3:
		var x := 184+i*5
		p.line(x,117,x-3,72,Color(MINT,0.12+i*0.04))
	_apparition(p,7,Rect2(145,12,90,98),v,t,pulse)
	_arc(p,Vector2(190,118),Vector2(23,5),0,TAU,0,STEEL)
	_deck(p,[0,175,66,159,123,172,148,192,170,188,203,163,237,152,265,157,307,151,349,145,400,153])
	# Rows run across the continent at three scales, each row leaves empty installation sockets.
	var modules := _module_count(v,2,7)
	var banks := Vector3i.ONE*modules*3
	for i in 7:
		_server(p,Vector2(21+i*9,95-i*2),0.46,i,banks,1,v,t,pulse)
		_server(p,Vector2(297+i*9,83+i),0.40,i,banks,2,v,t,pulse)
		_server(p,Vector2(7+i*15,170-i*3),0.94,i,banks,0,v,t,pulse)
	# The viewing platform has no walls: humans and machine customers can both be counted.
	_form(p,[22,210,88,198,112,202,45,216],BLUE)
	_people(p,Vector2(42,206),v,t)
	var signed := _audit_signed(v)
	for g in 3:
		var berth := Vector2(204+g*18,157-g*3)
		_cohort(p,berth,g,v,t,pulse)
		if _paid(v,g):
			_receipt(p,berth+Vector2(6,-5),Vector2(198,171+g*2),Vector2(143,180),v,t,0.17+g*0.31,signed and g==2)
	_audit_connection(p,v,t,signed)
	_lab(p,Vector2(322,145),7,v,t,pulse)
	_payoffice(p,Vector2(144,188),v,t,pulse)
	if int(v.get("humans",0))>0:
		_receipt(p,Vector2(78,201),Vector2(112,191),Vector2(143,180),v,t,0.02)

static func _orbit_pos(center: Vector2, axes: Vector2, a: float, tilt: float) -> Vector2:
	return center+Vector2(axes.x*cos(a),axes.y*sin(a)).rotated(tilt)

static func _ring(p,center:Vector2,axes:Vector2,tilt:float,start:float,end:float,banks:Vector3i,v:Dictionary,t:float,pulse:float,front:bool) -> void:
	var n := 32 if front else 23
	var width := 5 if front else 2
	_arc(p,center+Vector2(0,width),axes,start,end,tilt,DEEP,width+2)
	_arc(p,center,axes,start,end,tilt,STEEL,width)
	_arc(p,center-Vector2(0,2),axes,start,end,tilt,Color("#b4b6a4") if front else BLUE)
	var bank := 0 if front else 1
	var installed := banks[bank]
	var total := banks.x+banks.y+banks.z
	for k in n:
		var a := start+(end-start)*(k+0.45)/n
		var at := _orbit_pos(center,axes,a,tilt)
		var forward := (_orbit_pos(center,axes,a+0.012,tilt)-at).normalized()
		var outside := Vector2(forward.y,-forward.x)
		if outside.y>0: outside=-outside
		var slot := (k*7+5)%n if front else (k*3+1)%n
		var reach := (15.0+5*sin(a)) if front else 6.0
		var w := 4.6 if front else 2.6
		if slot>=installed:
			p.line(at.x,at.y,at.x+outside.x*3,at.y+outside.y*3,BLUE,2)
			continue
		# Pair of exposed cooling wings and central register. Rails visibly recede behind the globe.
		var channel := ComputeLoad.bank_index(banks,bank,slot)
		var foot: Color = p.compute_load.pixel_light(channel,total,0.06)
		var body: Color = p.compute_load.pixel_light(channel,total,0.48)
		var edge: Color = p.compute_load.pixel_light(channel,total,0.96)
		if not front:
			body = body.darkened(0.32)
			edge = edge.darkened(0.28)
		for side: int in [-1,1]:
			var top := at+outside*reach
			var a1 := at+forward*side*w
			var end_wing := top+forward*side*(w+1.5)
			p.poly(PackedVector2Array([a1,at+outside*2,top,end_wing]),DEEP.lerp(body,0.37))
			p.line(top.x,top.y,end_wing.x,end_wing.y,edge)
			if front:
				var rib := at+outside*reach*0.50
				p.line(rib.x,rib.y,rib.x+forward.x*side*w,rib.y+forward.y*side*w,body)
		if front:
			p.rect(at.x,at.y,2,1,foot.lightened(0.22) if foot.v>0.60 and (int(t*5)+k)%10==1 else foot)
		if front and v.get("pulse_kind","")=="rack" and pulse>0.10 and slot==installed-1:
			_arc(p,at+outside*reach,Vector2(9,5),PI,TAU,0,Color(MINT,pulse),2)

static func _atlas(p,v:Dictionary,t:float,pulse:float) -> void:
	var center := Vector2(193,93)
	var rails := Vector2(184,50)
	var tilt := -0.26
	var orbit := _module_count(v,15,29)
	var banks := Vector3i(orbit,mini(23,orbit),_module_count(v,3,7)*3)
	_ring(p,center,rails,tilt,PI,TAU,banks,v,t,pulse,false)
	_arc(p,center,Vector2(168,48),PI,TAU,tilt,Color("#536176"))
	p.draw_texture(_globe(77),center-Vector2(79,79))
	# The human is an intermittent wavefront larger than the Earth's night side.
	# Its transparent rendering lets the terminator cut straight through its cheeks.
	_surface_customers(p,center,77,v,t)
	_apparition(p,8,Rect2(147,-9,230,167),v,t,pulse)
	_ring(p,center,rails,tilt,0,PI,banks,v,t,pulse,true)
	_arc(p,center+Vector2(0,7),Vector2(182,51),0.10,3.04,tilt,Color("#718b83"))
	_deck(p,[0,211,42,208,87,199,124,190,151,188,184,191,221,180,263,164,281,169,316,155,348,151,400,143])
	# Additional packs build a bank of larger blades facing the populated side of the ring.
	for i in 7:
		var x := 94+i*14
		var y := 144-roundi(sin(i*0.43)*8)
		_server(p,Vector2(x,y),0.66,i,banks,2,v,t,pulse)
	_ground_uplink(p,v,t)
	for g in 4:
		var berth := Vector2(214+g*21,177-g*4)
		_cohort(p,berth,g,v,t,pulse)
		if _paid(v,g):
			_receipt(p,berth,Vector2(197,189),Vector2(126,179),v,t,0.12+g*0.23)
	_lab(p,Vector2(331,150),8,v,t,pulse)
	_payoffice(p,Vector2(124,186),v,t,pulse)
	if int(v.get("humans",0))>0:
		_receipt(p,Vector2(66,192),Vector2(92,194),Vector2(126,179),v,t,0.33)

static func _sun() -> Texture2D:
	if globes.has("sun"): return globes["sun"]
	var radius := 66
	var size := 177
	var img := Image.create(size,size,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var hot := PackedColorArray([Color("#a95645"),Color("#cd7052"),Color("#df8e5f"),Color("#edaa70"),Color("#efbc86"),Color("#f1cf94")])
	for y in size:
		for x in size:
			var u := (x-88.0)/radius
			var vv := (y-88.0)/radius
			var rr := sqrt(u*u+vv*vv)
			var a := atan2(vv,u)
			if rr<=1.0:
				var nz := sqrt(maxf(0,1.0-rr*rr))
				var east := atan2(u,nz)
				var bands := sin(vv*15+sin(east*3-vv*4)*1.7)
				var swift := cos(vv*37+east*3+sin(east*4.8)*1.8)
				var light := 1.2+nz*2.6+0.85*bands+0.62*swift
				var shade := clampi(floori(light),0,5)
				img.set_pixel(x,y,hot[shade])
			else:
				var flare := 0.036+pow(maxf(0,cos(9*a+sin(a*6))),10)*0.13+pow(maxf(0,cos(17*a-1)),15)*0.11
				var d := rr-1
				if d<flare*0.32: img.set_pixel(x,y,Color("#e0a477"))
				elif d<flare*0.65: img.set_pixel(x,y,Color("#985c56"))
				elif d<flare and (x+2*y)%5<3: img.set_pixel(x,y,Color("#614653"))
	globes["sun"]=ImageTexture.create_from_image(img)
	return globes["sun"]

static func _stellar_blades(p,banks:Vector3i,v:Dictionary,t:float,pulse:float) -> void:
	# Each open black-violet tile is a stellar photovoltaic collector connected to a compute blade.
	# The rails overlap the star and the apparent orbital distance collapses toward the far rim.
	var center := Vector2(6,57)
	var tilt := -0.33
	var total := banks.x+banks.y+banks.z
	for track in 2:
		var cells := banks[track]
		var axes := Vector2(157+track*17,68+track*17)
		_arc(p,center,axes,-0.8,2.4,tilt,BLUE,3)
		_arc(p,center+Vector2(0,2),axes,-0.8,2.4,tilt,STEEL)
		for j in 14:
			var a := -0.49+2.15*j/13.0
			var loc := _orbit_pos(center,axes,a,tilt)
			var f := (_orbit_pos(center,axes,a+0.015,tilt)-loc).normalized()
			var normal := Vector2(-f.y,f.x)
			var socket := (5*j+4)%14
			if socket>=cells:
				p.rect(loc.x-1,loc.y,3,2,STEEL)
				continue
			var w := 3.5+track
			var h := 7+track*3
			var channel := ComputeLoad.bank_index(banks,track,socket)
			var foot: Color = p.compute_load.pixel_light(channel,total,0.05)
			var body: Color = p.compute_load.pixel_light(channel,total,0.52)
			var edge: Color = p.compute_load.pixel_light(channel,total,0.98)
			for side: int in [-1,1]:
				var tip := loc+normal*h*side
				var panel := PackedVector2Array([loc-f*w,loc+f*w,tip+f*(w+1),tip-f*(w+1)])
				p.poly(panel,DEEP.lerp(body,0.27+track*0.12))
				p.line(tip.x-f.x*w,tip.y-f.y*w,tip.x+f.x*w,tip.y+f.y*w,edge)
				p.line(loc.x,loc.y,tip.x,tip.y,body)
			p.rect(loc.x,loc.y,2,1,foot.lightened(0.24) if foot.v>0.60 and (int(t*6)+j)%11==0 else foot)
			if pulse>0.15 and v.get("pulse_kind","")=="rack" and socket==cells-1:
				p.rect(loc.x-2,loc.y-3,5,5,Color(MINT,pulse))

static func _lens(p,v:Dictionary,t:float,pulse:float) -> void:
	# The solar photosphere fills the entire left side. Earth is now one tiny customer world.
	# The opposite profile forms in the star field; no solid body holds the model in place.
	p.draw_texture(_sun(),Vector2(-61,-37))
	_arc(p,Vector2(17,56),Vector2(161,47),-1.19,1.4,-0.10,Color("#55515c"))
	p.draw_texture(_globe(8),Vector2(139,69))
	p.rect(162,76,2,2,PALE)
	_arc(p,Vector2(149,79),Vector2(12,3),0.1,PI,-0.3,BLUE)
	# Distant polarized starlight follows a single caustic across the face of ALEPH.
	for i in 6:
		var center := Vector2(277,76)
		var axes := Vector2(83+i*4,49+i*4)
		_arc(p,center,axes,3.52+i*0.04,5.18+i*0.035,-0.22,Color("#534657") if i%3 else Color("#776276"))
	_cosmic_gaze(p,v,t,pulse)
	var orbital_cells := _module_count(v,4,14)
	var banks := Vector3i(orbital_cells,orbital_cells,_module_count(v,2,8)*3)
	_stellar_blades(p,banks,v,t,pulse)
	# Open collectors banking into the foreground make the nested system one continuous place.
	_deck(p,[0,188,48,172,72,158,106,162,127,181,157,177,191,162,214,156,246,160,282,155,318,144,347,145,375,140,400,140])
	for i in 8:
		_server(p,Vector2(11+i*12,151-i*2),0.83,i,banks,2,v,t,pulse)
	# A1 through A5 each have their own exposed operating berth on the same settlement rail.
	# The cutaway near lip is close enough to follow the human payment without magnifying Earth.
	_world_accounts(p,v,t)
	var seats := [Vector2(34,210),Vector2(77,204),Vector2(157,207),Vector2(181,178),Vector2(210,152)]
	for g in 5: _stellar_customers(p,seats[g],g,v,t,pulse)
	_lab(p,Vector2(343,144),9,v,t,pulse)
	_payoffice(p,Vector2(123,184),v,t,pulse)
	for g in 5:
		var counts: Array = v.get("agent_counts",[])
		if counts.size()>g and int(counts[g])>0:
			_receipt(p,seats[g]+Vector2(10,-8),Vector2(seats[g].x,182+(g%2)*8),Vector2(126,177),v,t,g*0.19)

static func _surface_customers(p, center: Vector2, radius: int,v:Dictionary,t:float) -> void:
	# Project paid footprints into the same geographic coordinates and camera as the base earth.
	var activity := _human_activity(v)
	var cities := [Vector2(72,25),Vector2(9,48),Vector2(110,31),Vector2(30,30),Vector2(15,0),Vector2(77,19),Vector2(101,14),Vector2(27,-27),Vector2(-4,43),Vector2(73,35),Vector2(47,-19),Vector2(125,37),Vector2(24,59),Vector2(3,10),Vector2(80,12),Vector2(36,38)]
	for i in ceili(activity*cities.size()):
		var ll: Vector2=cities[i]
		var lat := deg_to_rad(ll.y)
		var lon := deg_to_rad(ll.x)-0.84
		var z := cos(lat)*cos(lon)
		var y := -sin(lat)*cos(0.34)+z*sin(0.34)
		if z*cos(0.34)+sin(lat)*sin(0.34)<0.08: continue
		var a := center+radius*Vector2(cos(lat)*sin(lon),y)
		for j in 4:
			var dx := _hash(i*4+j,2)%5-2
			var dy := _hash(i*4+j,5)%3-1
			p.rect(a.x+dx,a.y+dy,2,1,HONEY if (int(t*1.6)+i)%9 else COPPER)
		if i%3==0 and (int(t*1.5)+i)%4==0:
			_arc(p,a,Vector2(5,2),2.9,6.1,-0.2,COPPER)
		_salute_uplink(p,a,ATLAS_FOCUS,i,16.0)

static func _ground_uplink(p,v:Dictionary,t:float) -> void:
	# A golden downlink couples the terrestrial subscriber traces with the orbiting till.
	var origin := Vector2(147,126)
	var dock := Vector2(66,196)
	p.line(origin.x,origin.y,dock.x,dock.y,Color("#635c56"))
	_block(p,49,197,27,4,5,STEEL,BLUE,INK)
	_oval(p,63,191,10,4,COPPER)
	p.line(62,191,67,184,HONEY,2)
	if int(v.get("humans",0))>0:
		var q := origin.lerp(dock,fposmod(t*0.28,1.0))
		p.rect(q.x,q.y,3,2,HONEY)

static func _world_accounts(p,v:Dictionary,t:float) -> void:
	# At this distance human activity appears on a single tiny lit planet.
	var c := Vector2(149,79)
	var activity := _human_activity(v)
	for i in ceili(activity*8):
		var a := 0.15+i*0.34
		var at := c+Vector2(cos(a)*6,sin(a)*5)
		p.rect(at.x,at.y,2,1,HONEY if (int(t*2)+i)%7 else COPPER)
		_salute_uplink(p,at,ALEPH_FOCUS,i,13.0)
	if activity>0.0:
		var pos := c.lerp(Vector2(135,99),fposmod(t*0.33,1))
		p.rect(pos.x,pos.y,2,1,HONEY)

static func _salute_uplink(p, at: Vector2, focus: Vector2, index: int, height: float) -> void:
	var motion: Transform2D = p.salute.pose(at,focus,index,height)
	var raised := motion*at
	p.record_payer(raised,index)
	var rise := raised.distance_to(at)
	if rise < 1.0: return
	var forward := raised.direction_to(focus)
	var tip := raised+forward*(2.0+rise*0.42)
	var side := forward.orthogonal()*2.0
	p.line(raised.x+side.x,raised.y+side.y,tip.x,tip.y,HONEY)
	p.line(raised.x-side.x,raised.y-side.y,tip.x,tip.y,PALE)

static func _cosmic_gaze(p,v:Dictionary,t:float,pulse:float) -> void:
	# A caustic with a sightline and a black pupil, smaller echoes appear inside the pupil.
	# The lids are built from separate arcs of starlight; there is no supporting shell or screen.
	var center := Vector2(276,68)
	var eye := center+Vector2(-8+roundi(sin(t*0.36)*2),0)
	var opening := 24.0
	var blink := fposmod(t,8.0)
	if blink>7.64: opening*=0.62+0.38*absf(blink-7.82)/0.18
	for side: int in [-1,1]:
		for k in 4:
			var previous := Vector2.ZERO
			for j in 39:
				var u := j/38.0
				var x := center.x-83+u*166
				var arch := pow(maxf(0,sin(u*PI)),0.82)*(opening+k*3.8)
				var y := center.y+side*arch-(u-0.5)*17.0+k*side
				var point:=Vector2(x,y)
				if j>0 and not (k>0 and (j+k*4)%13<3):
					var col := [Color("#d4ac9a"),Color("#957d85"),Color("#6a6273"),Color("#454b62")][k] as Color
					p.line(previous.x,previous.y,x,y,col,2 if k==0 else 1)
				previous=point
	for k in 5:
		_arc(p,eye,Vector2(23+k,20+k),2.8+k*0.05,6.14-k*0.09,-0.13,Color("#725f71") if k%2 else Color("#a4959b"))
	p.dot(eye.x,eye.y,19,INK)
	_arc(p,eye,Vector2(17,17),0.2,2.7,0,Color("#d6aa82"),2)
	_arc(p,eye,Vector2(15,15),3.3,4.9,0,Color("#79959b"))
	_arc(p,eye,Vector2(9,4),0.12,3.05,-0.15,VIOLET)
	_arc(p,eye,Vector2(9,4),3.26,6.18,-0.15,COPPER)
	p.dot(eye.x-2,eye.y,3,Color("#1a2030"))
	p.rect(eye.x-3,eye.y-2,2,2,HONEY)
	if bool(v.get("product_learned",false)) or (v.get("pulse_kind","")=="research" and not bool(v.get("running",false)) and pulse>0.1):
		_arc(p,eye,Vector2(30,25),0.3,2.9,-0.15,VIOLET)
		p.rect(eye.x,eye.y,1,1,MINT)

static func _stellar_customers(p,at:Vector2,g:int,v:Dictionary,t:float,pulse:float) -> void:
	var counts: Array=v.get("agent_counts",[])
	var active := counts.size()>g and float(counts[g])>0
	var x:=roundi(at.x)
	var y:=roundi(at.y)
	_block(p,x-13,y+2,27,4,6,STEEL,BLUE,INK)
	p.line(x-12,y+6,x-5,y+13,STEEL)
	p.line(x-5,y+13,x+7,y+6,BLUE)
	if not active:
		p.line(x-7,y-2,x-7,y-6,BLUE,2)
		p.line(x+7,y-2,x+7,y-6,BLUE,2)
		return
	var motion: Transform2D = p.salute.pose(at,ALEPH_FOCUS,g+17,20.0)
	p.draw_set_transform_matrix(motion)
	p.record_payer(motion*(at+STELLAR_HEADS[g]),g+17,false,200)
	match g:
		0: # An ambulant A1 buys service after unloading its cargo basket.
			_block(p,x-9,y-15,13,7,4,LILAC,VIOLET,BLUE)
			_block(p,x-4,y-23,11,7,3,PALE,BLUE,DEEP)
			p.rect(x-2,y-21,6,2,MINT)
			p.line(x-5,y-8,x-8,y+1,STEEL,3)
			p.line(x+2,y-8,x+5,y+1,STEEL,3)
			_block(p,x+8,y-8,6,5,2,COPPER,CLAY,DEEP)
		1: # A2 is a bridge crane with a second crane hanging from it.
			p.line(x-8,y+1,x-7,y-19,STEEL,3)
			p.line(x-7,y-19,x+12,y-19,LILAC,3)
			p.line(x-7,y-18,x+3,y-27,VIOLET,2)
			p.line(x+3,y-27,x+12,y-18,STEEL)
			p.line(x+7,y-18,x+7,y-8,VIOLET)
			_block(p,x+3,y-7,9,4,3,LILAC,VIOLET,DEEP)
		2: # A3 has a wide binocular aperture and a card reader.
			p.line(x,y,x+1,y-12,STEEL,4)
			_form(p,[x-14,y-15,x-10,y-22,x+10,y-21,x+15,y-15,x+10,y-10,x-7,y-10],VIOLET)
			for q in [-6,5]:
				_oval(p,x+q,y-16,4,4,LILAC)
				_oval(p,x+q+1,y-16,2,2,DEEP)
			p.rect(x+9,y-6,6,2,HONEY)
		3: # A4 keeps spare parts inside an open repair hoop.
			_arc(p,Vector2(x,y-11),Vector2(13,12),2.45,6.88,-0.2,STEEL,3)
			_arc(p,Vector2(x,y-11),Vector2(11,10),2.68,6.7,-0.2,VIOLET)
			p.line(x-8,y-5,x-8,y+1,PALE,3)
			p.line(x+8,y-5,x+8,y+1,PALE,3)
			var gear := Vector2(x+1,y-11+roundi(sin(t*2)))
			_form(p,[gear.x-5,gear.y,gear.x,gear.y-5,gear.x+5,gear.y,gear.x,gear.y+4],LILAC)
		4: # Three jointed ceramic fins unfold like a flock when the night shift first signs.
			for i in 3:
				var bx := x-10+i*7
				var by := y+(i%2)*2
				var rise := 15+(2-i)*3
				_form(p,[bx-3,by,bx,by-9,bx+5,by-rise,bx+10,by-rise-3,bx+12,by-rise,bx+7,by-rise+4,bx+4,by-3],VIOLET if i==1 else Color("#887997"))
				p.line(bx+1,by-9,bx+8,by-rise-1,LILAC,2)
				p.rect(bx+8,by-rise,2,2,INK)
	# Each receipt originates at the agent's own outgoing tray.
	var issue := int(fposmod(t*3.5+g,5))
	_block(p,x+11,y-5,5,4,2,COPPER,DEEP,INK)
	p.rect(x+13,y-6-issue,4,3,HONEY)
	p.rect(x+13,y-5-issue,2,1,CLAY)
	if str(v.get("pulse_kind",""))=="agent" and g==4 and pulse>0.12:
		_arc(p,Vector2(x+2,y-9),Vector2(20+(1-pulse)*6,9),3.3,5.8,0,Color(LILAC,pulse),2)
	p.draw_set_transform_matrix(Transform2D.IDENTITY)
