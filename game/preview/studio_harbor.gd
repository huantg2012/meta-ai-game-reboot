extends RefCounted
## Open production, subcontracting and admission equipment at three different scales.
const Plinth = preload("res://preview/studio_plinth.gd")

const INK := Color("#172a35")
const DEEP := Color("#263d49")
const IRON := Color("#535b5b")
const SLATE := Color("#506c7a")
const STEEL := Color("#849b9c")
const SEA := Color("#567781")
const FOAM := Color("#b0bdb2")
const COPPER := Color("#b37356")
const SHADE := Color("#794f47")
const BRASS := Color("#d9a774")
const CREAM := Color("#edd3aa")
const MINT := Color("#86d7bf")
const GOLD := Color("#ffd075")
const PLUM := Color("#715b75")
const VIOLET := Color("#b9a2c9")
const SKIN := Color("#dca58a")


static func paint(p, level:int, view:Dictionary, t:float, pulse:float) -> void:
	match level:
		4: _production(p,view,t,pulse)
		5: _subcontracts(p,view,t,pulse)
		6: _admissions(p,view,t,pulse)


static func _research_count(view:Dictionary) -> int:
	var n:=0
	for row:Dictionary in view.get("research",[]):
		if row.get("learned",false): n+=1
	return n


static func _shape(p,x:float,y:float,coords:Array,c:Color) -> void:
	var pts:=PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.append(Vector2(roundf(x+coords[i]),roundf(y+coords[i+1])))
	p.poly(pts,c)


static func _disc(p,x:float,y:float,r:int,c:Color) -> void:
	p.dot(x,y,r,c)


static func _oval(p,x:int,y:int,rx:int,ry:int,c:Color) -> void:
	var pts:=PackedVector2Array()
	for i in 16:
		var a:=TAU*float(i)/16.0
		pts.append(Vector2(roundi(x+rx*cos(a)),roundi(y+ry*sin(a))))
	p.poly(pts,c)


static func _joint(p,where:Vector2,r:int,lit:Color,side:Color) -> void:
	_disc(p,where.x,where.y+1,r+1,INK)
	_disc(p,where.x,where.y,r,side)
	_disc(p,where.x-1,where.y-1,maxi(1,r-2),lit)
	_disc(p,where.x,where.y,maxi(1,r-4),side)
	p.rect(where.x-1,where.y-2,2,1,CREAM)


static func _arm(p,a:Vector2,b:Vector2,w:float,lit:Color,base:Color) -> void:
	var direction:=a.direction_to(b)
	var n:=Vector2(-direction.y,direction.x)
	p.poly(PackedVector2Array([a-n*w,b-n*w*0.62,b+n*w*0.65,a+n*w]),base)
	p.line(a.x-n.x*w,a.y-n.y*w,b.x-n.x*w*0.62,b.y-n.y*w*0.62,lit,2)
	var outer:=a+n*w*0.72
	var end:=b+n*w*0.4
	p.line(outer.x,outer.y,end.x,end.y,INK,2)
	var a2:=a.lerp(b,.23)-n*w*.25
	var b2:=a.lerp(b,.78)-n*w*.16
	p.line(a2.x,a2.y,b2.x,b2.y,lit,1)


static func _case(p,x:int,y:int,w:int,h:int,d:int,face:Color,top:Color,side:Color) -> void:
	p.rect(x,y-h,w,h,face)
	_shape(p,x,y-h,[0,0,d,-d,w+d,-d,w,0],top)
	_shape(p,x+w,y-h,[0,0,d,-d,d,h-d,0,h],side)


static func _lab(p,level:int,x:int,y:int,v:Dictionary,t:float,studies:int) -> void:
	var active:=bool(v.get("running",false))
	var active_color:=VIOLET.lightened(.15) if active else PLUM
	var phase:=roundi(sin(t*4)*3) if active else 0
	_oval(p,x+3,y+7,25,3,Color("#57615d"))
	# One test article, one work surface, two open braces. The active clamp has a mechanical stroke.
	_case(p,x-26,y+5,48,6,5,DEEP,STEEL,INK)
	p.rect(x-22,y+5,5,4,INK)
	p.rect(x+3,y+6,9,2,SHADE)
	p.rect(x+17,y+5,4,4,INK)
	match level:
		4:
			# Tool calibration: a sample arm lowers a tool into the brass mandrel.
			_case(p,x-22,y-1,9,10,3,PLUM,VIOLET,DEEP)
			_arm(p,Vector2(x-16,y-12),Vector2(x-12,y-29),3,VIOLET,PLUM)
			_arm(p,Vector2(x-12,y-29),Vector2(x+4,y-24+phase),3,VIOLET,PLUM)
			_joint(p,Vector2(x-12,y-29),4,VIOLET,PLUM)
			p.rect(x+2,y-24+phase,5,4,DEEP)
			p.rect(x+3,y-20+phase,2,8 if active else 4,CREAM)
			_case(p,x-1,y-1,13,6,3,COPPER,BRASS,SHADE)
			p.rect(x+3,y-10,6,4,active_color)
		5:
			# One hand offers and one receives the very same test workpiece.
			for side in 2:
				var dir:=1 if side==0 else -1
				var bx:=x-dir*19
				p.rect(bx-2,y-13,6,12,DEEP)
				_arm(p,Vector2(bx,y-12),Vector2(bx+dir*4,y-26),3,VIOLET,PLUM)
				_arm(p,Vector2(bx+dir*4,y-26),Vector2(x-dir*(3 if active else 9),y-17+phase),3,VIOLET,PLUM)
				_joint(p,Vector2(bx+dir*4,y-26),3,VIOLET,PLUM)
			p.rect(x-3+phase,y-(18 if active else 5),7,4,GOLD if active else COPPER)
		6:
			# An exposed permit die tests one protocol strip between its rollers.
			p.rect(x-18,y-29,5,28,PLUM)
			p.rect(x+9,y-30,5,29,PLUM)
			_case(p,x-18,y-26,33,5,4,PLUM,VIOLET,DEEP)
			p.rect(x-5,y-26,5,9+phase,STEEL)
			p.rect(x-9,y-17+phase,14,4,VIOLET)
			_disc(p,x-15,y-3,5,COPPER)
			_disc(p,x+14,y-4,5,COPPER)
			p.rect(x-15,y-5,29,2,CREAM)
			if active: p.rect(x-6+phase,y-6,4,2,PLUM)
	if active:
		var sleeve:=roundi(sin(t*4)*5)
		p.rect(x-11,y-10,20,3,PLUM)
		p.rect(x-8+sleeve,y-11,5,4,Color("#e6cfee"))
		p.rect(x+8,y-13,3,4,VIOLET)
		var dotpos:=int(t*6)%8
		for i in 8:
			p.rect(x-18+i*4,y+2,2,1,VIOLET if i<=dotpos else SLATE)
	else:
		p.rect(x-18,y+2,3,1,STEEL)
	for i in mini(7,studies):
		p.rect(x-24+i*4,y+7,2,3,VIOLET)


static func _bot(p,x:int,y:int,g:int,active:bool,t:float,variant:int) -> void:
	_oval(p,x,y+1,9,2,Color("#586a66"))
	var bob:=roundi(sin(t*2+variant)) if active else 0
	var active_color:=VIOLET if active else SLATE
	if g==1:
		# A1 is the squat courier on two bronze wheels; A2 is the high three-legged subcontractor.
		_disc(p,x-4,y-2,3,INK)
		_disc(p,x+4,y-2,3,INK)
		_disc(p,x-4,y-2,1,COPPER)
		_disc(p,x+4,y-2,1,COPPER)
		_case(p,x-7,y-4,12,8,3,PLUM,active_color,DEEP)
		p.rect(x-4,y-17+bob,8,5,INK)
		p.rect(x-3,y-16+bob,6,2,MINT if active else SLATE)
		p.line(x+5,y-9,x+11,y-12+bob,active_color,2)
		if active: p.rect(x+10,y-14+bob,4,3,GOLD)
	else:
		for leg in [-1,1]:
			p.line(x,y-8,x+leg*6,y-6,DEEP,2)
			p.line(x+leg*6,y-6,x+leg*8,y,INK,2)
		p.line(x+1,y-8,x+1,y+1,DEEP,2)
		_shape(p,x,y-11+bob,[-6,-6,0,-9,6,-7,8,-2,5,4,1,5,-5,2],PLUM)
		_shape(p,x,y-11+bob,[-5,-6,0,-8,5,-6,4,-3,-2,-2],active_color)
		p.rect(x+3,y-14+bob,5,2,MINT if active else SLATE)
		p.line(x-3,y-11+bob,x-9,y-7,active_color,2)
		if active: p.rect(x-13,y-10+bob,5,3,GOLD)


# The human seats sample the paying share of the tier’s market.
static func _coverage(v:Dictionary) -> float:
	return clampf(float(v.get("humans",0))/maxf(1.0,float(v.get("model",{}).get("human_limit",1))),0,1)


static func _paid(v:Dictionary,g:int) -> bool:
	var counts:Array=v.get("agent_counts",[])
	return counts.size()>=g and int(counts[g-1])>0


static func _order(v:Dictionary,key:String) -> int:
	for item:Dictionary in v.get("purchases",[]):
		if str(item.id).ends_with("/"+key): return int(item.count)
	return 0


static func _worker(p,x:int,y:int,coat:Color,ticket:bool,small:bool=false) -> void:
	var s:=1 if small else 2
	p.rect(x-1,y-5*s,s*2,s,INK)
	p.rect(x,y-4*s,s*2,s,SKIN)
	p.rect(x-1,y-3*s,2*s,2*s,coat)
	p.rect(x-1,y-s,s,s,INK)
	p.rect(x+s,y-s,s,s,INK)
	if ticket: p.rect(x+2*s,y-3*s,2*s,s,GOLD)


static func _linebank(p,points:Array,color:Color,width:int=1) -> void:
	for i in range(0,points.size()-2,2):
		p.line(points[i],points[i+1],points[i+2],points[i+3],color,width)


static func _receipt(p,x:int,y:int,v:Dictionary,t:float,pulse:float) -> void:
	_case(p,x-6,y+2,12,8,3,DEEP,COPPER,INK)
	_disc(p,x-1,y-9,5,INK)
	_disc(p,x-1,y-9,4,BRASS)
	_disc(p,x-1,y-9,2,SHADE)
	var rate:=float(v.get("revenue",0))
	if rate<=0: return
	var pace:=.65+clampf(log(1.+rate/maxf(1.,float(v.get("model",{}).get("human_limit",1)))),0,4)
	var w:=clampi(roundi(1.+log(1.+float(v.get("fee",1)))),3,7)
	var shift:=int(t*pace*3.)%4
	_shape(p,x,y,[-1,-13,3,-11,5,-8,5,-2,8,0,11,-1,13,1,11,3,6,3,2,0,2,-7,-1,-9],GOLD)
	p.rect(x+3,y-7+shift,2,1,SHADE)
	p.rect(x+9+shift,y+4,w,2,CREAM)
	if pulse>.12 and v.get("pulse_kind","") in ["fee","market","agent"]:
		p.rect(x+9,y-6-shift,w,3,GOLD)


static func _power(p,v:Dictionary,t:float,pulse:float,era:int,x:int,y:int) -> void:
	var bought:=int(v.get("racks",0))
	var count:=mini(6,2+bought)
	var use:=clampf(1.-float(v.get("free",0))/maxf(1.,float(v.get("capacity",1))),0,1)
	for i in 6:
		var xx:=x+i*(13 if era==6 else 12);var yy:=y-i*2
		p.line(xx-2,yy+2,xx+8,yy,INK,2)
		if i>=count:
			p.rect(xx-2,yy-2,11,3,INK)
			p.rect(xx,yy-2,5,1,STEEL)
			p.rect(xx+6,yy-1,2,2,COPPER)
			continue
		var lit:=MINT if i+1<=ceili(use*count) else STEEL
		match era:
			4:
				_case(p,xx-2,yy,10,11,3,DEEP,STEEL,INK)
				_disc(p,xx+3,yy-7,5,INK)
				_disc(p,xx+3,yy-7,4,SLATE)
				var a:=t*(2+use)+i
				p.line(xx+3-roundi(cos(a)*3),yy-7-roundi(sin(a)*3),xx+3+roundi(cos(a)*3),yy-7+roundi(sin(a)*3),lit)
				p.rect(xx-2,yy,10,2,COPPER)
			5:
				_case(p,xx-2,yy,10,15,3,DEEP,STEEL,INK)
				p.rect(xx-1,yy-15,7,15,Color("#468686"))
				p.rect(xx+1,yy-12+(int(t*4.)+i)%6,4,4,lit)
				p.rect(xx-2,yy-15,10,2,BRASS)
				p.rect(xx-2,yy-3,10,2,COPPER)
				p.line(xx,yy+1,xx,yy+4,DEEP,2)
			6:
				_case(p,xx-2,yy,10,12,3,DEEP,STEEL,INK)
				for fin in 3: p.rect(xx+fin*3-2,yy-10,2,6,lit)
				p.rect(xx-2,yy-2,10,1,COPPER)
		if i>=2:
			# An installed cartridge stands proud of the baseline pair, with a live
			# lever and a copper plug in the deck. The socket is visible when vacant.
			_case(p,xx-2,yy-10,10,7,3,SLATE,STEEL,DEEP)
			p.rect(xx-1,yy-15,8,3,MINT)
			p.rect(xx+5,yy-13,3,6,COPPER)
			p.line(xx+8,yy-2,xx+10,yy+2,BRASS,2)
			p.rect(xx+7,yy+2,4,2,MINT)
		if float(v.get("locked",0))>0 and i==0: p.rect(xx-1,yy-4,8,2,VIOLET)
		if pulse>.12 and v.get("pulse_kind","")=="rack" and i==count-1:
			p.line(xx-2,yy+2,xx+9,yy,GOLD,2)
	if bought>4:
		p.rect(x-1,y+5,mini(62,(bought-4)*2),2,MINT)


static func _motor(p,x:int,y:int,hanging:bool,t:float) -> void:
	_case(p,x,y,24,6,4,DEEP,STEEL,INK)
	for i in 4:
		var xx:=x+3+i*5
		p.rect(xx,y-11,4,7,COPPER)
		p.rect(xx-1,y-13,5,3,BRASS)
		p.line(xx+1,y-7,xx+3,y-3,STEEL)
	_disc(p,x+26,y-5,5,INK)
	_disc(p,x+26,y-5,3,BRASS)
	p.rect(x+26,y-6,5,2,STEEL)
	if hanging: p.line(x+1,y+1,x+24,y-2,CREAM)
	else: p.rect(x+5+int(t*2)%3,y-5,2,1,MINT)


static func _deck(p,x:int,y:int,w:int,rise:int,d:int,h:int,top:Color,face:Color) -> void:
	_shape(p,x,y,[0,0,w,-rise,w+d,-rise-d,d,-d],top)
	_shape(p,x,y,[0,0,w,-rise,w,h-rise,0,h],face)
	_shape(p,x+w,y-rise,[0,0,d,-d,d,h-d,0,h],face.darkened(.29))
	p.line(x,y,x+w,y-rise,top.lightened(.18))


static func _belt(p,a:Vector2,b:Vector2,width:int,t:float,moving:bool) -> void:
	# A continuous motorized belt with rollers on the front edge.
	var rear:=Vector2(width,-width)
	var points:=PackedVector2Array([a,b,b+rear,a+rear])
	p.poly(points,IRON)
	var h:=Vector2(0,4)
	p.poly(PackedVector2Array([a,b,b+h,a+h]),DEEP)
	p.line(a.x+rear.x,a.y+rear.y,b.x+rear.x,b.y+rear.y,STEEL,2)
	var n:=maxi(2,roundi(a.distance_to(b)/6))
	for i in n:
		var f:=fposmod(i+(t*.9 if moving else 0.),n)/n
		var pos:=a.lerp(b,f)
		p.line(pos.x,pos.y,pos.x+rear.x,pos.y+rear.y,STEEL)
	p.line(a.x,a.y+1,b.x,b.y+1,SHADE,2)
	for i in range(0,n+1,3):
		var pos:=a.lerp(b,float(i)/n)
		p.rect(pos.x,pos.y+1,3,2,BRASS)


static func _post(p,x:int,y:int,h:int,w:int,c:Color) -> void:
	_case(p,x-3,y+2,w+6,3,3,DEEP,STEEL,INK)
	_case(p,x,y,w,h,3,c,c.lightened(.27),c.darkened(.38))
	p.rect(x+1,y-h+2,1,h-4,c.lightened(.24))


static func _customers(p,v:Dictionary,level:int,x:int,y:int,spacing:int,t:float) -> void:
	var count:=ceili(5.*sqrt(_coverage(v)))
	for i in count:
		var xx:=x+i*spacing;var yy:=y-i*2
		var coat:Color=[Color("#b18d58"),COPPER,SLATE][(i+level)%3]
		_oval(p,xx+1,yy,4,1,IRON)
		p.rect(xx-2,yy-4,2,4,INK)
		p.rect(xx+1,yy-4,2,4,DEEP)
		_shape(p,xx,yy,[-2,-10,2,-12,4,-8,4,-4,-3,-4,-3,-7],coat)
		p.rect(xx-1,yy-14,4,4,SKIN)
		p.rect(xx-2,yy-15,4,2,BRASS if level==4 else CREAM)
		if level==4: p.rect(xx-3,yy-14,7,1,BRASS)
		elif level==5: p.line(xx-2,yy-10,xx+2,yy-5,CREAM)
		else: p.rect(xx-1,yy-10,2,4,CREAM)
		p.rect(xx+2,yy-9,4,2,SKIN)
		p.rect(xx+4,yy-12,3,4,GOLD)
	for i in mini(2,int(v.get("pending",0))):
		_worker(p,x-11+i*6,y+6,IRON,false)
	if count>0 and int(t*1.5)%3==0: p.rect(x+4+(count-1)*spacing,y-7-(count-1)*2,4,2,GOLD)


static func _production(p,v:Dictionary,t:float,pulse:float) -> void:
	Plinth.paint(p,PackedVector2Array([Vector2(97,91),Vector2(362,76),Vector2(330,182),Vector2(47,195)]),9,Color("#928875"))
	# Narrow longitudinal unit: a single crankshaft carries the work past its successive fixtures.
	_deck(p,82,131,209,15,24,6,Color("#7b827b"),DEEP)
	_linebank(p,[93,124,96,118,199,111,213,106,298,101],INK,4)
	_post(p,99,126,48,6,SLATE)
	_post(p,232,114,47,6,SLATE)
	_deck(p,93,76,150,9,8,5,STEEL,DEEP)
	_linebank(p,[102,122,117,80,165,77],SLATE,2)
	_linebank(p,[231,109,216,76,205,71],SLATE,2)
	for i in 15:
		var x:=104+i*9
		p.rect(x,75-i*.5,4,2,BRASS if i%3==0 else SLATE)
	var sled:=143+roundi(sin(t*.53)*12)
	_case(p,sled,78,17,7,4,COPPER,BRASS,SHADE)
	var down:=roundi((1.+sin(t*.8))*2.5)
	p.rect(sled+6,78,5,11+down,INK)
	_shape(p,sled+8,91+down,[-7,1,-7,-3,-2,-7,2,-7,7,-3,7,1,4,1,3,-2,-3,-2,-4,1],BRASS)
	_case(p,sled+4,97+down,9,4,3,COPPER,BRASS,SHADE)
	# Tool magazine, chipped flywheel guard and separated journal blocks show physical work.
	for i in 4:
		p.line(107+i*8,111,110+i*8,99,INK,3)
		p.rect(107+i*8,98,6,4,CREAM if i%2 else COPPER)
	_deck(p,113,134,148,12,10,7,IRON,DEEP)
	_linebank(p,[115,127,134,123,217,116,250,110],STEEL,4)
	for i in 5:
		var xx:=133+i*19;var yy:=125-i*2
		_case(p,xx,yy,12,10,5,DEEP,IRON,INK)
		_shape(p,xx+4,yy-7,[-2,0,-6,-14,-1,-19,4,-16,7,0],COPPER)
		p.line(xx,yy-22,xx+8,yy-24,BRASS,3)
		p.line(xx+8,yy-12,xx+15,yy-20,STEEL,3)
		p.rect(xx+12,yy-22,8,3,CREAM)
		p.rect(xx+2,yy-3,8,2,COPPER)
	_flywheel(p,246,108,16,t,COPPER)
	_deck(p,261,119,34,2,8,4,STEEL,DEEP)
	_motor(p,268,106,true,t)
	# Intake-side power slides sit directly below the line, sharing its copper drive rail.
	_deck(p,65,164,73,7,8,4,IRON,DEEP)
	_linebank(p,[68,165,72,171,129,165,141,157,141,139],INK,4)
	_linebank(p,[69,164,74,168,128,162,138,156,138,140],COPPER,2)
	_power(p,v,t,pulse,4,71,159)
	_belt(p,Vector2(141,154),Vector2(254,145),8,t,_paid(v,1))
	var a1:=_paid(v,1)
	if a1:
		var f:=fposmod(t*.18,1.0)
		var trip:=clampf((f-.43)/.3,0.,1.) if f<.78 else (1.-clampf((f-.78)/.22,0.,1.))
		var xx:=212+roundi(trip*34)
		var yy:=146+roundi(trip*12)
		var part_x:=154+roundi(clampf(f/.43,0.,1.)*56)
		if f<.43:
			_case(p,part_x,149-roundi((part_x-154)*.08),11,6,3,COPPER,BRASS,SHADE)
			p.rect(part_x+5,140-roundi((part_x-154)*.08),2,8,STEEL)
		_bot(p,xx,yy,1,true,t,0)
		if f>=.43 and f<.78:
			_case(p,xx+6,yy-3,10,6,3,COPPER,BRASS,SHADE)
			p.line(xx+4,yy-8,xx+10,yy-7,VIOLET,2)
		if f>=.70 and f<.86:
			p.line(xx+4,yy-9,253,158,BRASS,2)
			p.rect(251,154,5,4,GOLD)
	else:
		_case(p,209,148,14,2,5,IRON,STEEL,INK)
		p.rect(213,144,5,2,SLATE)
	_customers(p,v,4,167,176,10,t)
	_receipt(p,258,169,v,t,pulse)
	# The closing calibration cell on the same drive axle has one replaceable sample.
	_linebank(p,[258,142,274,139,284,146,315,147],DEEP,4)
	_lab(p,4,310,152,v,t,_research_count(v))
	if v.get("product_learned",false):
		p.line(275,153,291,150,COPPER,3)
		for i in 3: p.rect(278+i*4,150-i,2,5,MINT)
	_work_marks(p,109,178,3)


static func _flywheel(p,x:int,y:int,r:int,t:float,edge:Color) -> void:
	_oval(p,x+3,y-2,r,r+1,INK)
	_oval(p,x,y,r,r+1,edge)
	_oval(p,x,y,r-3,r-2,DEEP)
	for i in 6:
		var a:=t*.85+i*TAU/6
		p.line(x,y,x+roundi(cos(a)*(r-3)),y+roundi(sin(a)*(r-2)),STEEL,2)
	_disc(p,x,y,3,BRASS)
	p.rect(x-1,y-1,2,2,INK)


static func _work_marks(p,x:int,y:int,n:int) -> void:
	for i in n: p.line(x+i*6,y,x+i*6+3,y-4,BRASS,2)

static func _subcontracts(p,v:Dictionary,t:float,pulse:float) -> void:
	Plinth.paint(p,PackedVector2Array([Vector2(110,74),Vector2(372,67),Vector2(333,188),Vector2(34,201)]),12,Color("#887f74"))
	var a1:=_paid(v,1)
	var a2:=_paid(v,2)
	var teamed:=bool(v.get("product_learned",false))
	# Feet carry three offset work levels and a single high-current copper spine.
	for support in [[106,157,42],[135,135,55],[183,149,47],[215,128,56],[270,142,43],[309,118,52]]:
		_post(p,support[0],support[1],support[2],6,SLATE)
	_linebank(p,[112,153,142,87,181,145,215,77,269,139,307,77],Color("#657878"),3)
	_deck(p,127,83,179,11,12,6,STEEL,DEEP)
	for i in 3:
		var dx:=i*4
		_linebank(p,[114+dx,125,114+dx,91,129+dx,70-i*3,287+dx,61-i*3,303+dx,65-i*3,310+dx,79-i*3],INK,4)
		_linebank(p,[114+dx,124,114+dx,90,130+dx,69-i*3,287+dx,60-i*3,303+dx,64-i*3,310+dx,78-i*3],BRASS if i==1 else COPPER,2)
	for i in 5:
		var xx:=137+i*34;var yy:=66-i*2
		p.rect(xx,yy-9,4,13,DEEP)
		p.rect(xx-1,yy-5,6,3,CREAM)
		p.rect(xx-1,yy+2,6,2,STEEL)
	# Paired clutch packs distribute drive from the upper bus to the two work decks.
	for i in 2:
		var x:=152+i*80
		_post(p,x,90-i*5,26,6,IRON)
		_oval(p,x+4,68-i*5,9,5,INK)
		_oval(p,x+4,65-i*5,9,5,SLATE)
		_oval(p,x+4,63-i*5,7,3,BRASS)
		p.rect(x+1,58-i*5,6,4,STEEL)
	_deck(p,95,119,118,7,15,6,Color("#758b87"),DEEP)
	for i in 4:
		var xx:=111+i*21;var yy:=111-i*2
		_case(p,xx,yy,14,13,5,DEEP,STEEL,INK)
		p.rect(xx+1,yy-11,10,4,COPPER)
		p.rect(xx+3,yy-9,5,3,BRASS)
		p.rect(xx+2,yy-3,9,2,MINT.darkened(.16))
	_deck(p,80,144,101,4,14,7,STEEL,DEEP)
	_belt(p,Vector2(99,141),Vector2(187,136),7,t,a1)
	# The cargo lift is one open lattice tower. A real A2 contract joins its top outlet.
	_post(p,178,148,73,6,SLATE)
	_post(p,202,143,73,5,SLATE)
	_linebank(p,[182,145,203,127,184,112,203,96,184,82,205,70],STEEL,2)
	_deck(p,176,77,29,2,6,4,COPPER,SHADE)
	var lift:=137-roundi((1.-cos(t*.84))*(18. if a2 else 3.))
	_deck(p,178,lift,28,2,8,4,BRASS,DEEP)
	for k in 2:
		p.line(181+k*21,78,181+k*21,lift-2,INK)
	if a1: _motor(p,179,lift-3,true,t)
	_deck(p,211,109,96,6,14,7,Color("#85938f"),DEEP)
	_belt(p,Vector2(205,110),Vector2(292,104),8,t,a2)
	# A2's folded receiver opens into an entire receiving bay when it becomes a paying subcontractor.
	if a2:
		_arm(p,Vector2(297,104),Vector2(306,78),4,BRASS,COPPER)
		_arm(p,Vector2(306,78),Vector2(282,85),3,BRASS,COPPER)
		_joint(p,Vector2(306,78),5,BRASS,COPPER)
		p.rect(278,85,8,2,STEEL)
		p.rect(278,86,2,4,DEEP);p.rect(284,86,2,4,DEEP)
		var f:=fposmod(t*.35,1.)
		var xx:=212+roundi(f*56)
		_case(p,xx,103,11,6,3,COPPER,BRASS,SHADE)
		p.rect(xx+5,96,2,7,CREAM)
		_bot(p,277,104,2,true,t,4)
		p.rect(264,109,29,2,MINT)
	else:
		_case(p,289,103,15,10,5,IRON,STEEL,INK)
		_linebank(p,[292,95,299,90,305,95],IRON,4)
		_work_marks(p,251,103,3)
	if a1:
		_bot(p,155,136,1,true,t,0)
		_case(p,163,135,8,5,2,COPPER,BRASS,SHADE)
	# Liquid-cooled computers and the middle conveyor share a wheeled lower frame.
	_deck(p,53,180,90,9,11,6,STEEL,DEEP)
	_power(p,v,t,pulse,5,60,172)
	for i in 3:
		var xx:=75+i*16
		_linebank(p,[xx,177-i*2,xx,181-i*2,xx+10,184-i*2,xx+16,179-i*2],DEEP,3)
	for xy in [[57,184],[128,177],[96,152]]: _disc(p,xy[0],xy[1],4,INK);_disc(p,xy[0],xy[1],2,STEEL)
	_linebank(p,[117,176,139,172,146,163,146,145],COPPER,3)
	_belt(p,Vector2(192,165),Vector2(289,157),6,t,a1)
	_customers(p,v,5,162,177,11,t)
	_receipt(p,271,167,v,t,pulse)
	# One hand-off simulator gets the last berth on the common chassis.
	_lab(p,5,316,155,v,t,_research_count(v))
	if teamed:
		_case(p,285,159,11,6,3,PLUM,VIOLET,INK)
		p.rect(288,153,4,3,MINT)
		p.rect(295,157,7,2,COPPER)
	_work_marks(p,75,189,3)


static func _admissions(p,v:Dictionary,t:float,pulse:float) -> void:
	Plinth.paint(p,PackedVector2Array([Vector2(111,61),Vector2(373,53),Vector2(333,190),Vector2(25,203)]),14,Color("#84918a"))
	var charters:=_order(v,"charter")
	var learned:=bool(v.get("product_learned",false))
	# All three admission frames engage a single exposed transmission. Each has an actual feed lane.
	_deck(p,82,138,220,13,33,7,Color("#74817d"),DEEP)
	_deck(p,109,104,194,11,15,5,Color("#a39781"),DEEP)
	var center:=Vector2(160,85)
	_shape(p,center.x,center.y,[-33,-14,-13,-29,12,-30,27,-24,36,-12,35,4,17,17,-7,22,-31,15,-39,4],DEEP)
	_shape(p,center.x,center.y,[-35,-15,-16,-31,10,-33,28,-27,36,-15,32,-5,10,7,-12,8,-36,0,-39,-6],COPPER)
	_shape(p,center.x,center.y,[-31,-15,-14,-27,8,-29,24,-24,30,-16,27,-9,8,1,-12,2,-29,-4,-33,-8],BRASS)
	_shape(p,center.x,center.y,[-24,-14,-11,-23,7,-25,19,-21,23,-16,21,-11,6,-4,-9,-3,-23,-7,-26,-10],DEEP)
	_shape(p,center.x,center.y,[-16,-14,-8,-19,5,-21,15,-18,16,-14,5,-9,-6,-8,-16,-10],STEEL)
	for i in 12:
		var a:=TAU*i/12.+t*.15
		var x:=center.x+roundi(cos(a)*29);var y:=center.y-13+roundi(sin(a)*13)
		p.rect(x,y,3,2,CREAM)
	# A punched contract feeds between the two rollers, crosses the drum and
	# drops into the transmission. Three toothed cables leave the same input shaft.
	_case(p,172,54,16,7,4,DEEP,STEEL,INK)
	p.rect(175,48,10,3,CREAM)
	_shape(p,0,0,[173,52,183,52,175,61,168,63,156,72,148,75,144,83,136,87,137,80,145,70,159,62],CREAM)
	for i in 6:
		p.rect(142+i*5,78-i*4,2,2,PLUM if i%2==0 else SHADE)
	_disc(p,145,79,4,INK);_disc(p,145,79,2,BRASS)
	if charters>0: p.rect(156,65,6,4,PLUM)
	# One source of authority drives a diagonal copper shaft through the top of every arch.
	_linebank(p,[135,83,145,100,170,101,198,88,282,83,301,90],INK,6)
	_linebank(p,[135,81,146,98,170,99,198,86,282,81,301,88],COPPER,3)
	for i in 3:
		var xx:=144+i*46;var yy:=130-i*4
		_linebank(p,[xx+4,94-i*3,xx+14,88-i*3,xx+15,97-i*4],STEEL,2)
		var raised:=mini(9,4*charters)
		_admission_frame(p,xx,yy,i,raised,t,learned)
		var path_start:=Vector2(xx-20,yy+17);var path_end:=Vector2(xx+7,yy-4)
		_belt(p,path_start,path_end,4,t,float(v.get("revenue",0))>0)
		var cover:=_coverage(v)
		var count:=ceili(cover*3.)
		for j in count:
			var f:=fposmod(t*.14+j*.34+i*.1,1.)
			var pos:=path_start.lerp(path_end,f)
			_worker(p,roundi(pos.x),roundi(pos.y),BRASS if j%2 else SLATE,true,true)
	# The standard governing height can be read on the physical toothed gauge, even while stopped.
	_post(p,286,126,42,5,SLATE)
	for i in 7: p.rect(280,111-i*4,5 if i%2==0 else 3,1,CREAM)
	var gy:=99+mini(9,4*charters)
	_shape(p,278,gy,[-4,-2,3,0,-4,2],GOLD)
	if charters>0:
		_case(p,292,121,13,5,3,COPPER,BRASS,SHADE)
		p.rect(295,115,6,4,CREAM);p.rect(297,116,2,2,PLUM)
	var a1:=_paid(v,1);var a2:=_paid(v,2)
	if a1: _bot(p,224,153,1,true,t,1)
	if a2: _bot(p,251,147,2,true,t,2)
	# Front interlock panel: gearboxes, feeders and blade processors share two unbroken bus bars.
	_deck(p,48,174,93,8,9,6,STEEL,DEEP)
	_power(p,v,t,pulse,6,56,167)
	_linebank(p,[56,176,124,171,144,160,211,156,238,151,269,151],INK,5)
	_linebank(p,[57,174,124,169,143,158,211,154,238,149,269,149],COPPER,2)
	_linebank(p,[65,180,130,174,149,165,211,160,239,155],BRASS,2)
	_customers(p,v,6,145,180,11,t)
	_receipt(p,242,170,v,t,pulse)
	_lab(p,6,316,165,v,t,_research_count(v))
	if learned:
		p.rect(284,163,12,3,CREAM)
		for i in 3: p.rect(285+i*4,163,2,2,VIOLET)
	_work_marks(p,65,186,3)


static func _admission_frame(p,x:int,y:int,serial:int,raised:int,t:float,learned:bool) -> void:
	var metal:Color=[SLATE,Color("#677e7e"),Color("#7b8883")][serial]
	var h:=28+serial*4
	_deck(p,x-12,y+2,32,2,7,4,STEEL,DEEP)
	_post(p,x-9,y, h,5,metal)
	_post(p,x+13,y-2,h,5,metal)
	_deck(p,x-12,y-h,31,1,6,5,metal.lightened(.2),DEEP)
	var gap:=7+raised
	var lower:=y-gap-roundi((sin(t*1.2-serial)+1.)*1.5)
	_case(p,x-3,lower,17,maxi(3,lower-(y-h+4)),3,IRON,STEEL,DEEP)
	for i in 3: p.rect(x-2,lower-3-i*4,13,1,BRASS if i==0 else STEEL)
	p.rect(x-7,lower,3,2,MINT if learned or raised>0 else BRASS)
	p.rect(x-9,y-h+5,4,8,COPPER)
	_disc(p,x+17,y-h,4,INK);_disc(p,x+17,y-h,2,BRASS)
