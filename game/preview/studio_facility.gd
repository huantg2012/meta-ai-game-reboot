extends RefCounted
## One working model company for L01–L07. Published generations refit its equipment.
const Plinth = preload("res://preview/studio_plinth.gd")

const INK := Color("#18282e")
const SHADOW := Color("#273b41")
const STEEL := Color("#637779")
const SILVER := Color("#a6aa95")
const FLOOR := Color("#8d8674")
const BRASS := Color("#c98455")
const GOLD := Color("#ffce7c")
const PAPER := Color("#f7e3b5")
const MINT := Color("#8ce2c8")
const TEAL := Color("#3b8480")
const LILAC := Color("#d6afd7")
const PLUM := Color("#705c79")
const RED := Color("#ae6757")
const COATS := [Color("#547d7e"),Color("#9b674d"),Color("#5d5978"),Color("#7f8164")]

const CASHIER := Vector2(235,171)
const RESERVE := Vector2(299,169)
const RESEARCH := Vector2(304,113)
const INTELLIGENCE := Vector2(288,72)
const COMPUTE := Vector2(156,98)
const AGENTS := Vector2(214,149)
const DECK := [Vector2(87,73),Vector2(373,56),Vector2(325,188),Vector2(28,205)]
const SOCKETS_PER_RAIL := 7

# Width, height, depth, drawer count, fan diameter, coolant loops, shell.
const CHASSIS := [
	[12,20,5,3,0,0,"#a67660"],
	[13,22,6,4,0,0,"#b98a62"],
	[14,24,7,5,0,1,"#ad9980"],
	[15,26,7,3,6,0,"#7dad99"],
	[16,29,7,3,7,2,"#73bca4"],
	[16,33,8,2,8,2,"#8bcfc4"],
	[17,35,9,2,9,3,"#a6e4c6"],
]

static func paint(p, v: Dictionary, time: float, pulse: float) -> void:
	var rank := int(v.level)
	Plinth.paint(p, PackedVector2Array(DECK), 13, FLOOR)
	_cables(p)
	_compute(p, v, time, pulse, rank)
	_intelligence(p, v, time, rank)
	_research(p, v, time, rank)
	_customers(p, v, time, rank)
	_cashier(p, v, time, rank)
	_reserve(p, v, pulse)

static func _pol(p, points: Array, color: Color) -> void:
	p.poly(PackedVector2Array(points), color)

static func _wire(p, points: Array, color: Color, width: int = 2) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		p.line(a.x, a.y, b.x, b.y, color, width)

static func _case(p, at: Vector2, w: float, h: float, depth: float, face: Color) -> void:
	var a := at - Vector2(0,h)
	var b := a + Vector2(w,0)
	var c := at + Vector2(w,0)
	var d := Vector2(depth,-depth * 0.58)
	p.rect(a.x, a.y, w, h, face)
	_pol(p, [a,b,b+d,a+d], face.lightened(0.29))
	_pol(p, [b,b+d,c+d,c], face.darkened(0.39))
	p.line(a.x,a.y,b.x,b.y,face.lightened(0.42))
	p.line(at.x,at.y,c.x,c.y,INK)

static func _fixture_shadow(p, at: Vector2, length: int, depth: int) -> void:
	_pol(p,[at+Vector2(-3,2),at+Vector2(length,2),at+Vector2(length+depth,-depth),at+Vector2(depth,-depth)],
		Color(INK,0.36))

static func _cables(p) -> void:
	var bus := [Vector2(53,153),Vector2(190,145),Vector2(207,135),Vector2(232,135),
		Vector2(247,126),Vector2(337,122)]
	_wire(p,bus,SHADOW,7)
	_wire(p,bus,Color("#8ca995"),3)
	for x in [71,99,126,153,181,222,253,281,315]:
		var y := 153 - roundi((x - 53) * 0.11)
		p.line(x,y-3,x+1,y+1,SILVER,2)
	# Hard conduits run to the single lab and the live inference stack.
	_wire(p,[Vector2(241,130),Vector2(241,87),Vector2(264,72),Vector2(290,72)],SHADOW,5)
	_wire(p,[Vector2(241,130),Vector2(241,87),Vector2(264,72),Vector2(290,72)],TEAL,2)
	_wire(p,[Vector2(247,131),Vector2(268,146),Vector2(300,143),Vector2(319,130)],PLUM,3)
	# Plate edges on the left form a clear entrance, with a separate amber waiting strip.
	_pol(p,[Vector2(40,181),Vector2(120,176),Vector2(116,184),Vector2(37,190)],Color("#797367"))
	for i in 10:
		p.line(41+i*8,186-i*0.57,44+i*8,180-i*0.57,BRASS,2)

static func _compute(p, v: Dictionary, time: float, pulse: float, rank: int) -> void:
	var capacity := float(v.capacity)
	var service := float(v.used)
	var locked := float(v.locked)
	var occupied := compressed_capacity(capacity)
	var spec: Array = CHASSIS[rank]
	for row in 2:
		var y := 112 + row * 33
		var x := 103 - row * 19
		_fixture_shadow(p,Vector2(x-5,y+5),136,10)
		_case(p,Vector2(x-5,y+5),136,5,9,SHADOW)
		p.line(x-4,y+3,x+130,y+3,SILVER)
		for col in SOCKETS_PER_RAIL:
			var index := row * SOCKETS_PER_RAIL + col
			var at := Vector2(x + col * 20, y - roundi(col * 1.4))
			var share := clampf(occupied - index,0,1)
			if share <= 0:
				_socket(p,at)
				continue
			var load_color := _load_color(index, occupied, capacity, service, locked)
			var flash := pulse if v.get("pulse_kind") == "rack" and index == ceili(occupied)-1 else 0.0
			_rack(p,at,spec,share,load_color,time+col*0.2,flash)
	# Draw a continuous mix beside the module rail. The areas show the actual reservation split.
	var total := maxf(1,capacity)
	_case(p,Vector2(78,153),99,6,4,SHADOW)
	var used_width := roundi(91 * service / total)
	var locked_width := roundi(91 * locked / total)
	p.rect(82,149,91,2,STEEL)
	p.rect(82,149,used_width,2,MINT)
	p.rect(82+used_width,149,locked_width,2,LILAC)

static func compressed_capacity(capacity: float) -> float:
	if capacity <= 0: return 0.0
	return clampf(log(maxf(1,capacity)) / log(10.0) + 0.34, 0, 2 * SOCKETS_PER_RAIL)

static func _load_color(index: int, occupied: float, cap: float, used: float, locked: float) -> Color:
	var slot_fraction := (index + 0.5) / maxf(1,occupied)
	if slot_fraction <= used / maxf(1,cap): return MINT
	if slot_fraction <= (used+locked) / maxf(1,cap): return LILAC
	return STEEL

static func _socket(p, at: Vector2) -> void:
	_case(p,at,15,2,5,STEEL)
	p.rect(at.x+2,at.y-2,11,2,INK)
	p.rect(at.x+10,at.y-1,3,1,BRASS)

static func _rack(p, at: Vector2, spec: Array, share: float, load_color: Color, time: float, flash: float) -> void:
	var w: int = spec[0]
	var h: int = spec[1]
	var depth: int = spec[2]
	var fins: int = spec[3]
	var fan: int = spec[4]
	var coolant: int = spec[5]
	var accent := Color(spec[6])
	_fixture_shadow(p,at,w+2,depth)
	_case(p,at,w,h,depth,SHADOW)
	var top := at.y-h
	p.rect(at.x+1,top+2,w-2,h-4,INK)
	p.rect(at.x+1,top+2,2,h-4,accent.darkened(0.24))
	p.rect(at.x+w-3,top+2,2,h-4,accent.darkened(0.24))
	var pitch := 3 if fan > 0 else 4
	for fin in fins:
		var y := top+4+fin*pitch
		p.rect(at.x+3,y,w-6,1,accent if float(fin)/fins < share else STEEL.darkened(0.5))
		p.rect(at.x+w-5,y,1,1,load_color if fposmod(time+fin,2.5)>0.25 else STEEL)
	for fan_index in (2 if coolant >= 2 and h >= 32 else int(fan > 0)):
		var center := at+Vector2(w*0.5,-fan*(0.54+fan_index)-3)
		p.dot(center.x,center.y,fan*0.52,STEEL)
		p.dot(center.x,center.y,fan*0.41,INK)
		for i in 3:
			var angle := time * 4 + i * TAU / 3
			p.line(center.x,center.y,center.x+cos(angle)*fan*0.32,center.y+sin(angle)*fan*0.32,accent,1)
	for loop in coolant:
		var x := w + depth - 2 - loop * 2
		_wire(p,[at+Vector2(x,-h+1-loop*2),at+Vector2(x,-10-loop),at+Vector2(w+1,-6-loop*2)],accent,2)
	p.rect(at.x+2,at.y-3,w-4,2,STEEL.darkened(0.25))
	p.rect(at.x+2,at.y-3,maxi(1,roundi((w-4)*share)),2,load_color)
	if flash > 0:
		p.line(at.x-1,top-1,at.x+w+depth-1,top-1,Color(MINT,flash),2)

static func _intelligence(p, v: Dictionary, time: float, rank: int) -> void:
	var at := INTELLIGENCE + Vector2(-22,17)
	var iq := float(v.iq)
	var base_iq := maxf(1,float(v.base_iq))
	var core_layers := clampi(floori(log(maxf(1,iq))/log(10.0))+1,1,10)
	_fixture_shadow(p,at,46,13)
	_case(p,at,44,8,12,PLUM.darkened(0.2))
	p.rect(at.x+3,at.y-4,35,2,INK)
	var trim := Color("#94798f").lerp(LILAC,float(rank)/6.0)
	for side in [4,38]:
		p.rect(at.x+side,at.y-47,3,43,SHADOW)
		p.rect(at.x+side,at.y-43,1,40,SILVER)
	for i in core_layers:
		var plate := at+Vector2(8,-10-i*4)
		_case(p,plate,28,3,6,trim.darkened(0.28))
		p.rect(plate.x+2,plate.y-2,4,1,LILAC if int(time*4+i)%4!=0 else PLUM)
	var gained := maxf(0, iq/base_iq-1.0)
	var learned_fraction := gained / (0.65 + gained)
	p.rect(at.x+8,at.y-4,26,2,PLUM)
	p.rect(at.x+8,at.y-4,26*learned_fraction,2,LILAC)
	# The thin glass sample rises continuously within a tier, independently of decade boundaries.
	var rise := roundi(15*learned_fraction)
	p.rect(at.x+48,at.y-36,9,28,INK)
	p.rect(at.x+50,at.y-34,5,24,PLUM.darkened(0.1))
	p.rect(at.x+50,at.y-11-rise,5,1+rise,LILAC)
	for y in [-31,-26,-21,-16]:
		p.rect(at.x+55,at.y+y,3,1,SILVER)

static func _research(p, v: Dictionary, time: float, rank: int) -> void:
	var d := RESEARCH + Vector2(-22,20)
	var running: bool = v.running
	_fixture_shadow(p,d,43,10)
	_case(p,d,46,6,10,PLUM.darkened(0.17))
	_case(p,d+Vector2(11,-5),25,3,5,STEEL)
	_case(p,d+Vector2(17,-8),11,3,4,LILAC if running else SILVER)
	var clamp_height := 28 + rank
	for side in [6,37]:
		p.rect(d.x+side,d.y-clamp_height,4,clamp_height-5,PLUM)
		p.rect(d.x+side,d.y-clamp_height,1,clamp_height-6,SILVER)
	var bridge := d+Vector2(5,-clamp_height+4)
	_case(p,bridge,36,6,5,PLUM)
	_case(p,bridge+Vector2(15,2),9,8,5,LILAC if running else SILVER)
	var down := 12+roundi(sin(time*5)*2) if running else 3
	p.rect(bridge.x+18,bridge.y+2,3,down,PLUM)
	p.rect(bridge.x+16,bridge.y+2+down,7,2,LILAC if running else STEEL)
	if running:
		var job: Dictionary = v.job
		var progress := clampf((float(v.time)-float(job.started))/(float(job.ends)-float(job.started)),0,1)
		p.rect(d.x+5,d.y-3,35,2,SHADOW)
		p.rect(d.x+5,d.y-3,35*progress,2,LILAC)
		p.line(d.x+23,d.y-9,d.x+23,bridge.y+down+4,Color(LILAC,0.35),3)
	var archive := 0
	for study: Dictionary in v.research:
		if study.learned: archive += 1
	if archive > 0:
		_case(p,d+Vector2(48,0),11,4,4,TEAL)
		for i in mini(6,archive):
			p.rect(d.x+49+(i%3)*3,d.y-5-(i/3)*4,3,3,MINT if v.product_learned and i==0 else PAPER)

static func _customers(p, v: Dictionary, time: float, rank: int) -> void:
	var paid := int(v.humans)
	var frozen := int(v.get("policy",{}).get("out",0))
	var pending := int(v.pending)
	var scale := log(1.0 + paid + frozen)/log(10.0)
	var chairs := mini(18,ceili(1.85*scale))
	var paused_chairs := ceili(float(chairs)*frozen/maxf(paid+frozen,1))
	var stripe := BRASS.lerp(SILVER,float(rank)/6)
	for row in 2:
		var y := 169 + row * 14
		var x := 76 - row * 8
		_case(p,Vector2(x-5,y+2),131,3,4,SHADOW)
		for col in 9:
			var at := Vector2(x+14*col,y-roundi(col*0.65))
			var index := col*2+row
			p.rect(at.x,at.y-2,8,2,STEEL)
			if index >= chairs: continue
			var offline := index >= chairs-paused_chairs
			var display := at+Vector2(5,-2)
			_case(p,display,6,7,2,stripe if not offline else RED)
			p.rect(display.x+1,display.y-6,4,3,INK)
			p.rect(display.x+1,display.y-5,3,1,MINT if not offline else RED)
			if rank >= 3:
				p.rect(display.x+4,display.y-8,1,2,SILVER)
			_person(p,at+Vector2(2,0),index,not offline,time)
			if offline: p.rect(at.x+5,at.y-8,4,2,RED.lightened(0.25))
	for i in mini(5,ceili(log(1.0+pending)/log(4.0))):
		_person(p,Vector2(44+i*8,191),i,false,time)
	var counts: Array = v.agent_counts
	for gen in mini(2,counts.size()):
		var group := int(counts[gen])
		var berth := AGENTS + Vector2(9+gen*21,-gen*3)
		_case(p,berth+Vector2(-4,1),15,3,4,STEEL)
		if group > 0:
			_robot(p,berth,gen,time)
			if group >= 100_000_000:
				_robot(p,berth+Vector2(11,-9),gen,time+0.4)

static func _person(p, at: Vector2, n: int, paid: bool, time: float) -> void:
	var lean := 1 if int(time*2.5+n)%7==0 and paid else 0
	var motion: Transform2D = p.salute.pose(at,COMPUTE,n,12.0)
	p.draw_set_transform_matrix(motion)
	p.rect(at.x-2,at.y-1,6,2,SHADOW)
	p.rect(at.x-1,at.y-5,4,4,COATS[n%4])
	p.rect(at.x-1+lean,at.y-9,3,4,BRASS.lightened(0.38))
	p.rect(at.x-1+lean,at.y-10,4,2,INK)
	if paid:
		p.rect(at.x+3,at.y-5,3,2,GOLD)
		p.record_payer(motion*(at+Vector2(lean,-10)))
	p.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _robot(p, at: Vector2, gen: int, time: float) -> void:
	var motion: Transform2D = p.salute.pose(at,COMPUTE,gen+20+roundi(at.x),15.0)
	p.draw_set_transform_matrix(motion)
	p.record_payer(motion*(at+Vector2(3,-7-gen)))
	if gen == 0:
		p.dot(at.x,at.y,2,INK)
		p.dot(at.x+7,at.y,2,INK)
		_case(p,at+Vector2(-1,-2),8,5,3,PLUM)
		p.rect(at.x+1,at.y-6,5,1,LILAC)
	else:
		p.line(at.x,at.y-5,at.x-2,at.y,PLUM,2)
		p.line(at.x+3,at.y-4,at.x+7,at.y,PLUM,2)
		_case(p,at+Vector2(-1,-5),8,5,3,TEAL)
		p.rect(at.x+3,at.y-8,3,1,LILAC)
	p.rect(at.x+8,at.y-5+int(time*3)%2,4,2,GOLD)
	p.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _cashier(p, v: Dictionary, time: float, rank: int) -> void:
	var at := CASHIER
	_fixture_shadow(p,at,30,8)
	_case(p,at,25,13,7,SHADOW)
	p.rect(at.x+3,at.y-10,13,6,INK)
	p.rect(at.x+5,at.y-8,9,2,GOLD if v.revenue > 0 else STEEL)
	p.rect(at.x+3,at.y-3,13,2,BRASS)
	p.rect(at.x+19,at.y-9,3,5,SILVER)
	var track := [at+Vector2(20,-7),at+Vector2(31,-7),RESERVE+Vector2(-12,-5),RESERVE+Vector2(-3,-7)]
	_wire(p,track,SHADOW,6)
	_wire(p,track,BRASS,2)
	if v.revenue > 0:
		var rate := clampf(1.0 + log(1.0+float(v.revenue) / maxf(1.0,float(v.fee))),1,16)
		var t := fposmod(time*(0.40+0.035*rate),1.0)
		if v.humans > 0:
			var entry := Vector2(194,171).lerp(at,t)
			p.rect(entry.x,entry.y-4,4,2,GOLD)
		for gen in mini(2,v.agent_counts.size()):
			if int(v.agent_counts[gen]) > 0:
				var node := AGENTS+Vector2(19+gen*21,-gen*3)
				var ticket := node.lerp(at,fposmod(t+gen*0.38,1))
				p.rect(ticket.x,ticket.y-3,3,2,LILAC)
		var q: Vector2 = track[1].lerp(track[2],t)
		p.rect(q.x-2,q.y-1,5,3,PAPER)
		p.rect(q.x,q.y,2,1,BRASS)
	if rank == 1 and (_purchase(v,"egg") > 0):
		p.rect(at.x-11,at.y-16,7,10,RED if not v.policy.is_empty() else GOLD)
		p.rect(at.x-10,at.y-15,5,2,PAPER)
	if rank == 2 and _purchase(v,"strike") > 0:
		p.rect(at.x+7,at.y-15,10,3,BRASS)
		p.rect(at.x+10,at.y-15,5,1,PAPER)
	if rank == 3 and _purchase(v,"meter") > 0:
		p.dot(at.x+26,at.y-13,5,INK)
		p.dot(at.x+26,at.y-13,4,GOLD)
		p.line(at.x+26,at.y-13,at.x+28,at.y-15,RED)
	if rank == 6 and _purchase(v,"charter") > 0:
		_case(p,at+Vector2(-10,-1),9,3,4,TEAL)
		p.rect(at.x-9,at.y-6,7,3,PAPER)
		p.rect(at.x-6,at.y-5,2,1,PLUM)

static func _reserve(p, v: Dictionary, pulse: float) -> void:
	var at := RESERVE + Vector2(-3,14)
	p.funds_at = at+Vector2(17,-8)
	_fixture_shadow(p,at,29,16)
	_case(p,at,29,5,16,SHADOW)
	_case(p,at+Vector2(0,-2),29,2,16,BRASS.darkened(0.32))
	# Bonds are grouped into more expensive bundles as the cash balance crosses decades.
	var cash := maxf(0,float(v.cash))
	var fill := clampf(log(1.0+cash)/log(10.0),0,14)
	for i in ceili(fill):
		var position := at+Vector2(3+(i%3)*8+(i/9)*2,-3-((i/3)%3)*4-(i/9)*5)
		_case(p,position,7,3,4,BRASS.lerp(GOLD,float(i)/14.0))
		p.rect(position.x+2,position.y-2,2,1,PAPER)
	var frac := fill-floorf(fill)
	p.rect(at.x+3,at.y-3,23,2,INK)
	p.rect(at.x+3,at.y-3,23*frac,2,GOLD)
	if v.spending:
		var leaving := at.lerp(at+Vector2(-20,-16),1-pulse)
		p.rect(leaving.x,leaving.y,7,3,Color(GOLD,pulse))
		p.rect(leaving.x+1,leaving.y,4,1,Color(PAPER,pulse))

static func _purchase(v: Dictionary, key: String) -> int:
	for item: Dictionary in v.purchases:
		if str(item.id).ends_with("/"+key): return int(item.count)
	return 0
