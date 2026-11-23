extends RefCounted
## Exposed waterfront machinery and its customers. No infrastructure is used as a substitute for a body.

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
	_shore(p,level,t)
	var studies:=_research_count(view)
	var capable:bool=view.get("product_learned",false)
	match level:
		4:
			_talos(p,t,capable,studies)
			_computers(p,4,view,t,pulse)
			_lab(p,4,332,149,view,t,studies)
			_customer_group(p,4,242,170,view,t,pulse)
		5:
			_hydra(p,t,capable,studies)
			_computers(p,5,view,t,pulse)
			_lab(p,5,334,149,view,t,studies)
			_customer_group(p,5,250,164,view,t,pulse)
		6:
			_themis(p,t,capable,studies,view)
			_computers(p,6,view,t,pulse)
			_lab(p,6,334,146,view,t,studies)
			_customer_group(p,6,251,172,view,t,pulse)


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


static func _shore(p,level:int,t:float) -> void:
	var sky:Color=[Color("#9da4aa"),Color("#a799a0"),Color("#91a7a6")][level-4]
	var haze:Color=[Color("#dbc7ac"),Color("#e3c49f"),Color("#cdcab0")][level-4]
	var water:Color=SEA if level!=6 else Color("#759697")
	for band in 10:
		p.rect(0,band*11,400,11,sky.lerp(haze,float(band)/10))
	var horizon:int=[99,87,80][level-4]
	_shape(p,0,horizon,[-2,1, -2,-10, 20,-12, 56,-16, 88,-7, 117,-9, 146,-3, 169,-7, 195,-14, 229,-13, 254,-7, 280,-12, 306,-8, 340,-15, 368,-12, 400,-18, 402,2],sky.lerp(SLATE,0.30))
	p.rect(0,horizon,400,230-horizon,water)
	p.rect(0,horizon+1,400,1,haze.lerp(water,0.5))
	var bank:Color=[Color("#8c9490"),Color("#96928a"),Color("#83958b")][level-4]
	if level==4:
		_shape(p,0,0,[0,142, 26,138,66,135,94,138,130,130,157,129,190,122,226,124,255,121,278,127,302,125,329,130,359,126,400,130,400,230,0,230],bank)
		_shape(p,0,0,[0,152,43,145,89,144,122,141,164,144,203,135,249,136,273,133,319,140,364,135,400,139,400,230,0,230],Color("#697a79"))
	elif level==5:
		_shape(p,0,0,[0,107,48,101,80,103,99,99,124,100,150,95,184,95,202,89,243,90,184,103,156,111,104,111,78,119,38,123,0,120],bank)
		_shape(p,0,0,[0,156,46,148,90,152,120,143,172,139,188,144,209,138,244,141,267,137,303,141,338,137,362,139,400,127,400,230,0,230],bank.darkened(0.10))
	else:
		_shape(p,0,0,[0,81,83,84,104,89,155,92,175,96,153,101,117,105,88,101,38,111,0,113],bank)
		_shape(p,0,0,[400,82,315,84,279,90,250,97,273,102,324,100,356,109,400,112],bank)
		_shape(p,0,0,[0,139,28,132,65,133,88,126,138,126,155,131,200,122,244,124,270,120,308,127,338,125,378,128,400,122,400,230,0,230],bank)
	for i in 23:
		var wy:=horizon+4+(i*13)%30
		var wx:=(33+i*41)%389
		if level == 4 or (level==5 and (wx>210 or wy>115)) or (level==6 and wx>165 and wx<250):
			p.rect(wx+roundi(sin(t*0.65+i)*2),wy,3+i%7,1,FOAM.lerp(water,0.4))
	_shape(p,0,0,[0,203,44,198,68,200,94,194,128,193,148,187,178,188,211,178,243,178,270,170,316,166,351,159,400,167,400,230,0,230],bank.darkened(0.16))
	# Long seams follow tidal sediment, giving a common perspective to feet and machines.
	for patch in [[11,210,39],[49,195,18],[102,211,24],[152,201,14],[188,217,27],[273,208,44],[318,188,25],[372,197,21]]:
		var x:int=patch[0]
		var y:int=patch[1]
		var w:int=patch[2]
		p.line(x,y,x+w,y-2,bank.darkened(0.25))
		p.rect(x+w,y-3,3,1,bank)
	for pebble in [[14,184,5],[80,208,6],[102,190,3],[145,218,8],[277,190,4],[300,217,7],[377,187,6],[389,161,4]]:
		p.rect(pebble[0],pebble[1],pebble[2],2,bank.darkened(0.36))
		p.rect(pebble[0]+1,pebble[1]-1,pebble[2]-2,1,bank.lightened(0.05))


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


static func _talos(p,t:float,capable:bool,studies:int) -> void:
	_oval(p,163,163,52,8,Color("#506463"))
	# Splayed load-bearing feet, bronze greaves, beveled chest, swan-neck helmet and articulated hands.
	_shape(p,0,0,[129,104,146,102,146,125,137,143,132,155,112,156,119,148,126,127],INK)
	_shape(p,0,0,[131,107,144,107,141,125,132,146,121,146,129,124],SHADE)
	_shape(p,0,0,[133,108,140,110,135,126,128,137,129,120],BRASS)
	_shape(p,0,0,[116,149,132,148,135,156,128,161,104,161,104,157],COPPER)
	p.rect(107,160,22,2,INK)
	_shape(p,0,0,[161,106,177,103,190,128,183,141,188,155,175,160,164,153,163,135,157,126],INK)
	_shape(p,0,0,[164,108,175,108,185,128,177,135,172,150,166,147,168,131],COPPER)
	_shape(p,0,0,[173,136,181,131,180,145,186,155,174,155],BRASS)
	_shape(p,0,0,[170,151,181,150,196,155,201,162,184,164,167,161],SHADE)
	_shape(p,0,0,[173,152,181,151,194,156,197,159,176,158],COPPER)
	_joint(p,Vector2(138,108),8,BRASS,SHADE)
	_joint(p,Vector2(170,109),8,BRASS,SHADE)
	_shape(p,0,0,[123,63,137,52,153,49,176,54,188,64,187,83,178,96,168,108,146,116,130,108,121,91],INK)
	_shape(p,0,0,[124,66,137,54,153,51,176,57,185,65,184,80,172,99,161,108,144,112,129,102,123,84],COPPER)
	_shape(p,0,0,[126,67,140,56,156,53,175,58,153,66,140,85,134,98,127,89],BRASS)
	_shape(p,0,0,[144,76,150,67,175,61,183,67,180,77,169,89,152,93,139,89],SHADE)
	_shape(p,0,0,[146,77,151,69,174,64,177,66,169,76,158,83,146,86],COPPER)
	for i in 4:
		p.line(146+i*5,94,152+i*5,88,SHADE)
	p.rect(141,102,21,2,INK)
	# Tilted neck makes the face look down toward the worker's receipt.
	_shape(p,0,0,[147,53,144,45,150,41,162,43,166,53,156,60],SHADE)
	_shape(p,0,0,[143,44,141,32,147,20,164,15,179,20,185,28,192,33,187,38,180,38,173,50,161,53,151,49],INK)
	_shape(p,0,0,[144,35,149,21,163,17,177,21,183,28,166,28,156,34,153,43],BRASS)
	_shape(p,0,0,[152,24,162,19,175,22,178,24,164,23],CREAM)
	_shape(p,0,0,[150,36,158,31,179,27,189,33,185,36,171,38,158,43],COPPER)
	_shape(p,0,0,[156,40,170,34,186,32,183,36,168,41,162,47,155,47],INK)
	p.rect(174,35,7,2,MINT)
	p.rect(171,37,4,1,MINT)
	_shape(p,0,0,[165,45,172,40,181,38,176,46,171,50,165,51],BRASS)
	p.rect(146,33,5,9,SHADE)
	_joint(p,Vector2(149,38),3,BRASS,SHADE)
	# The released tool module persists on the wrist after the representative study completes.
	var right:=Vector2(235,105+roundi(sin(t*.9)*(3 if capable else 1)))
	_arm(p,Vector2(177,69),Vector2(208,66),8,BRASS,COPPER)
	_arm(p,Vector2(207,66),right,6,CREAM,COPPER)
	_joint(p,Vector2(179,68),9,BRASS,SHADE)
	_joint(p,Vector2(207,66),6,BRASS,SHADE)
	_shape(p,right.x,right.y,[-6,-2,-2,-5,4,-4,8,1,10,4,8,6,4,3,3,8,0,9,-2,5,-5,4],SHADE)
	_shape(p,right.x,right.y,[-4,-3,-1,-4,4,-3,8,2,5,2,1,0,-2,3],BRASS)
	if capable:
		p.rect(right.x+1,right.y+4,6,2,MINT)
		p.line(right.x+4,right.y+6,right.x+4,right.y+13,CREAM)
		p.rect(right.x+3,right.y+13,6,2,GOLD)
	_arm(p,Vector2(129,72),Vector2(112,97),8,BRASS,SHADE)
	_arm(p,Vector2(112,97),Vector2(96,112),6,COPPER,SLATE)
	_joint(p,Vector2(128,71),9,BRASS,SHADE)
	_joint(p,Vector2(112,96),5,COPPER,IRON)
	_shape(p,95,110,[-4,-2,2,-3,6,0,3,5,0,5,-1,9,-4,9,-5,5,-8,7,-9,4],SHADE)
	for i in mini(6,studies):
		p.rect(137+i*4,101,2,2,MINT)


static func _neck(p,path:Array,widths:Array,body:Color,lit:Color) -> void:
	var upper:=PackedVector2Array()
	var lower:=PackedVector2Array()
	for i in path.size():
		var tangent:Vector2=path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]
		var normal:=Vector2(-tangent.y,tangent.x).normalized()
		upper.append(path[i]+normal*float(widths[i]))
		lower.append(path[i]-normal*float(widths[i]))
	var outline:=PackedVector2Array(upper)
	var reverse:=PackedVector2Array(lower)
	reverse.reverse()
	outline.append_array(reverse)
	p.poly(outline,body)
	for i in range(path.size()-1):
		var u:=upper[i]
		var v:=upper[i+1]
		var d:=lower[i]
		var e:=lower[i+1]
		p.line(u.x,u.y,v.x,v.y,lit,2)
		p.line(d.x,d.y,e.x,e.y,INK,2)
		if i>0:
			var start:=u.lerp(d,.2)
			var end:=d.lerp(e,.22)
			p.line(start.x,start.y,end.x,end.y,INK)
			p.rect(start.x+1,start.y+1,2,1,CREAM)


static func _serpent_head(p,pos:Vector2,facing:int,kind:int,t:float,awake:bool) -> void:
	var profile:Array
	if kind==0: profile=[-11,-7, -3,-10,7,-8,16,-4,20,1,17,4,6,3,1,9,-7,7,-13,1]
	elif kind==1: profile=[-14,-5,-7,-13,1,-15,13,-9,17,-5,22,-2,22,2,12,5,4,5,-4,12,-10,9,-14,4]
	else: profile=[-13,-5,-5,-10,5,-9,9,-5,17,-3,21,1,20,5,12,6,2,5,-3,10,-12,7]
	for i in range(0,profile.size(),2): profile[i]*=facing
	var mat:Color=[SLATE,COPPER,SHADE][kind]
	var lit:Color=[STEEL,BRASS,COPPER][kind]
	_shape(p,pos.x,pos.y,profile,INK)
	var plate:=[-12,-4,-5,-10,3,-11,9,-7,13,-5,18,-2,16,0,9,1,1,-1,-5,4,-12,3]
	var jaw:=[-5,5,0,1,7,2,15,3,17,2,17,6,10,8,2,8,-2,12,-6,10]
	for i in range(0,plate.size(),2): plate[i]*=facing
	for i in range(0,jaw.size(),2): jaw[i]*=facing
	_shape(p,pos.x,pos.y,plate,mat)
	_shape(p,pos.x,pos.y+(1 if awake and int(t*2+kind)%3==0 else 0),jaw,lit)
	p.line(pos.x-facing*8,pos.y-6,pos.x+facing*2,pos.y-10,lit,2)
	p.rect(pos.x+(6 if facing>0 else -11),pos.y-5,6,2,MINT if awake else STEEL)
	_joint(p,pos+Vector2(-8*facing,1),3,lit,mat)
	for i in range(3):
		p.rect(pos.x+facing*(6+i*4),pos.y+2,1,2,CREAM)


static func _hydra(p,t:float,capable:bool,studies:int) -> void:
	_oval(p,155,158,67,10,Color("#51686b"))
	for leg in [[112,128,97,147,91,151],[142,133,134,155,119,158],[176,129,194,146,206,148]]:
		_arm(p,Vector2(leg[0],leg[1]),Vector2(leg[2],leg[3]),7,BRASS,SHADE)
		_shape(p,leg[4],leg[5],[-6,-2,7,-4,12,0,10,3,-10,4,-11,1],SLATE)
	var z0:=roundi(sin(t*.8)*2)
	var z1:=roundi(sin(t*.76+1)*2)
	var z2:=roundi(sin(t*.83+2)*2)
	_neck(p,[Vector2(124,118),Vector2(111,100),Vector2(112,82),Vector2(104,68),Vector2(91,66),Vector2(80,73+z0)],[11,10,8,7,6,5],SLATE,STEEL)
	_serpent_head(p,Vector2(74,74+z0),-1,0,t,true)
	_neck(p,[Vector2(134,112),Vector2(146,91),Vector2(143,68),Vector2(141,50),Vector2(148,38),Vector2(161,32+z1)],[14,13,11,9,8,7],COPPER,BRASS)
	_serpent_head(p,Vector2(170,33+z1),1,1,t,true)
	_neck(p,[Vector2(169,120),Vector2(187,111),Vector2(193,94),Vector2(188,76),Vector2(195,66),Vector2(209,65),Vector2(218,71+z2)],[11,10,9,7,6,6,5],SHADE,COPPER)
	_serpent_head(p,Vector2(227,73+z2),1,2,t,true)
	_shape(p,0,0,[94,119,107,105,125,102,146,106,163,105,179,110,188,119,183,133,164,139,126,143,107,138,94,130],INK)
	_shape(p,0,0,[94,119,108,106,124,104,148,109,164,107,179,112,185,119,178,125,151,130,122,130,103,126],COPPER)
	_shape(p,0,0,[99,118,108,109,124,106,142,110,139,113,119,111,108,116,103,122],BRASS)
	_shape(p,0,0,[114,130,147,129,180,122,177,130,160,136,125,139,112,136],SLATE)
	for i in 6:
		p.line(120+i*8,133-i/3,124+i*8,137-i/2,INK)
	_joint(p,Vector2(110,124),6,BRASS,SHADE)
	_joint(p,Vector2(169,122),5,BRASS,SHADE)
	if capable:
		p.line(219,80+z2,229,85+z2,CREAM,2)
		p.rect(230,85+z2,6,4,GOLD)
	for i in mini(7,studies):
		p.rect(122+i*5,120,3,2,MINT)


static func _themis(p,t:float,capable:bool,studies:int,view:Dictionary) -> void:
	_oval(p,170,159,54,10,Color("#566a67"))
	# Robed body with split, articulated folds. One hand carries the scale; the other holds a permit die.
	_shape(p,0,0,[149,75,169,66,192,74,197,100,196,122,213,155,204,162,163,167,120,161,126,146,137,122,137,101],INK)
	_shape(p,0,0,[148,78,171,70,190,76,192,101,190,121,206,154,197,159,163,163,125,159,132,144,143,118,140,100],SLATE)
	_shape(p,0,0,[149,84,160,81,158,103,149,131,139,154,129,157,137,137,145,117],STEEL)
	_shape(p,0,0,[164,84,174,78,173,100,171,121,164,155,149,159,158,133],Color("#a0a99c"))
	_shape(p,0,0,[179,86,187,82,187,107,185,126,192,152,181,157,177,135,178,114],DEEP)
	p.line(174,96,163,153,STEEL,2)
	p.line(189,122,198,151,STEEL)
	_shape(p,0,0,[142,62,152,54,164,49,180,52,197,61,204,76,197,88,182,91,173,87,154,99,142,93,132,80],INK)
	_shape(p,0,0,[142,64,153,56,164,51,180,54,196,63,200,73,194,82,181,86,172,83,151,95,141,89,135,79],COPPER)
	_shape(p,0,0,[142,65,154,58,165,54,181,58,193,65,178,62,164,64,145,79,138,78],BRASS)
	_shape(p,0,0,[147,83,167,66,180,64,174,70,154,89],CREAM)
	for i in 4: p.rect(166+i*4,80-i,2,2,SHADE)
	# Patinated blindfold and an unbroken human facial profile.
	_shape(p,0,0,[157,51,151,42,151,25,159,17,172,14,184,19,190,26,188,34,192,39,187,41,182,50,172,55,165,58],INK)
	_shape(p,0,0,[157,46,154,40,154,27,161,20,173,17,182,21,186,27,183,34,188,38,183,40,180,48,171,52,164,52],BRASS)
	_shape(p,0,0,[154,28,158,20,171,14,185,18,192,26,188,30,180,26,167,25,159,33],COPPER)
	_shape(p,0,0,[153,34,162,27,179,27,186,31,187,34,177,33,163,34,157,40,152,44],DEEP)
	p.line(157,34,171,29,STEEL)
	p.rect(176,30,8,1,STEEL)
	p.rect(179,43,5,1,SHADE)
	_shape(p,0,0,[153,34,147,36,141,42,135,43,144,44,150,42,155,39],STEEL)
	var hand:=Vector2(119,68+roundi(sin(t*.6)))
	_arm(p,Vector2(145,69),Vector2(128,87),6,BRASS,SLATE)
	_arm(p,Vector2(128,87),hand,5,STEEL,SLATE)
	_joint(p,Vector2(146,68),6,BRASS,SHADE)
	_shape(p,hand.x,hand.y,[-4,-2,-1,-5,2,-5,4,0,6,0,4,4,0,6,-3,4],BRASS)
	# Each charter ratification removes a brass weight from the publication side.
	var charters := 0
	for item: Dictionary in view.purchases:
		if str(item.id).ends_with("/charter"):
			charters = int(item.count)
			break
	var remaining := maxi(0, 3 - charters)
	var lean:=roundi(sin(t*.48)*2) + remaining*2
	p.line(94,49+lean,144,42-lean,INK,4)
	p.line(94,48+lean,144,41-lean,BRASS,2)
	p.line(119,45,119,68,BRASS,2)
	for i in 2:
		var px:=94+i*50
		var py:=49+lean if i==0 else 42-lean
		p.line(px,py,px-10,py+23,STEEL)
		p.line(px,py,px+10,py+23,STEEL)
		_shape(p,px,py+23,[-12,0,11,-1,7,3,-5,5],BRASS)
		if i==0:
			for weight in remaining:
				p.rect(px-5,py+19-weight*3,10,3,COPPER)
				p.rect(px-5,py+19-weight*3,9,1,CREAM)
		else:
			p.rect(px-3,py+19,7,3,VIOLET)
	if charters>0:
		# The signed permit stays on the blindfolded model after the transaction.
		_shape(p,0,0,[164,71,178,74,173,92,167,87,161,89],CREAM)
		p.rect(166,79,6,5,COPPER)
	var right:=Vector2(227,104+roundi(sin(t*.9)*2))
	_arm(p,Vector2(193,68),Vector2(205,91),7,BRASS,SLATE)
	_arm(p,Vector2(205,91),right,5,STEEL,SLATE)
	_joint(p,Vector2(194,68),6,BRASS,SHADE)
	_shape(p,right.x,right.y,[-3,-1,0,-3,6,-1,6,3,1,4,-2,3],BRASS)
	p.rect(right.x+2,right.y+4,3,5,INK)
	p.rect(right.x-1,right.y+8,9,3,VIOLET if capable else SHADE)
	for i in mini(7,studies):
		p.rect(151+i*4,98-i,2,2,MINT)


static func _case(p,x:int,y:int,w:int,h:int,d:int,face:Color,top:Color,side:Color) -> void:
	p.rect(x,y-h,w,h,face)
	_shape(p,x,y-h,[0,0,d,-d,w+d,-d,w,0],top)
	_shape(p,x+w,y-h,[0,0,d,-d,d,h-d,0,h],side)


static func _computers(p,level:int,view:Dictionary,t:float,pulse:float) -> void:
	var built:=int(view.get("racks",0))
	var n:=mini(4,2+built)
	var base_y:=166 if level!=5 else 160
	_oval(p,61,base_y+2,49,7,Color("#4e6266"))
	var used:=1.0-float(view.get("free",0.0))/maxf(1.0,float(view.get("capacity",1.0)))
	var lock_fraction:=float(view.get("locked",0.0))/maxf(1.0,float(view.get("capacity",1.0)))
	# Empty slide rails and occupied spindle sockets make an expansion permanently visible.
	_case(p,15,base_y,76,4,5,DEEP,STEEL,INK)
	for slot in 4:
		var x:=18+slot*18
		var y:=base_y-3
		if slot>=n:
			p.rect(x+1,y-2,12,2,SLATE)
			p.rect(x+2,y-2,3,1,MINT.darkened(.45))
			continue
		match level:
			4:
				# Cylindrical accelerator, cutaway fan, handles and an exposed high-current busbar.
				_case(p,x,y,13,16,5,DEEP,STEEL,INK)
				_disc(p,x+7,y-10,7,INK)
				_disc(p,x+7,y-10,5,SLATE)
				for blade in 4:
					var angle:=t*(1.3+used)+slot+blade*PI*.5
					p.line(x+7,y-10,x+7+roundi(cos(angle)*4),y-10+roundi(sin(angle)*4),STEEL,2)
				_disc(p,x+7,y-10,2,MINT)
				p.rect(x+1,y-3,12,2,COPPER)
			5:
				# Flow-through compute cylinders expose coolant jackets and two machined copper collars.
				_case(p,x,y,13,24,4,DEEP,Color("#74a39d"),INK)
				p.rect(x+2,y-22,3,19,SLATE)
				p.rect(x+5,y-21,5,17,Color("#5c9e9b"))
				p.rect(x+5,y-18+int(t*3+slot)%10,4,3,MINT)
				p.rect(x,y-21,13,2,BRASS)
				p.rect(x,y-5,13,2,COPPER)
				p.rect(x+4,y-26,5,2,DEEP)
			6:
				# A bank of rule processors is recognizable by the upright parallel blades and spine.
				for k in 3:
					_case(p,x+k*3,y-k,3,21+k*2,3,SLATE if k%2 else DEEP,STEEL,INK)
					p.rect(x+k*3,y-17-k*2,2,6,MINT.darkened(0.1*k))
				p.rect(x+1,y-4,11,2,COPPER)
		if lock_fraction>0 and slot==0:
			p.rect(x,y-8,13,3,VIOLET)
		if pulse>0 and view.get("pulse_kind","")=="rack" and slot==n-1:
			p.rect(x,y-3,13,2,GOLD)
	for i in 6:
		p.rect(18+i*11,base_y+1,5,1,MINT if i+1<=ceili(used*6) else SLATE)
	if built>2:
		p.rect(17,base_y-1,mini(67,3*(built-2)),2,MINT)



static func _lab(p,level:int,x:int,y:int,v:Dictionary,t:float,studies:int) -> void:
	var active:=bool(v.get("running",false))
	var active_color:=VIOLET.lightened(.15) if active else PLUM
	var phase:=roundi(sin(t*4)*3) if active else 0
	_oval(p,x+2,y+8,34,6,Color("#52656a"))
	# One test article, one work surface, two open braces. The active clamp has a mechanical stroke.
	_case(p,x-26,y+5,48,6,5,DEEP,STEEL,INK)
	p.rect(x-22,y+5,5,4,INK)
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
		var dotpos:=int(t*6)%8
		for i in 8:
			p.rect(x-18+i*4,y+2,2,1,VIOLET if i<=dotpos else SLATE)
	else:
		p.rect(x-18,y+2,3,1,STEEL)
	for i in mini(7,studies):
		p.rect(x-24+i*4,y+7,2,3,VIOLET)


static func _person(p,x:int,y:int,level:int,serial:int,t:float,paid:bool) -> void:
	var coat:Color=[COPPER,SLATE,Color("#8d9d8f")][level-4]
	if serial%2==1: coat=coat.lightened(.15)
	var bob:=1 if int(t*1.3+serial)%5==0 else 0
	_oval(p,x+1,y+1,6,2,Color("#586a66"))
	p.rect(x-3,y-5,3,6,INK)
	p.rect(x+1,y-5,3,6,DEEP)
	_shape(p,x,y+bob,[-3,-16,1,-18,4,-16,5,-9,7,-5,-4,-5,-5,-10],coat)
	p.rect(x-2,y-21+bob,5,5,SKIN)
	p.rect(x+2,y-20+bob,2,2,SKIN)
	match level:
		4:
			p.rect(x-3,y-23+bob,5,3,BRASS)
			p.rect(x-4,y-21+bob,9,1,CREAM)
			p.rect(x-2,y-13+bob,2,5,BRASS)
			p.rect(x+2,y-13+bob,1,5,BRASS)
		5:
			p.rect(x-3,y-23+bob,5,3,SHADE)
			p.rect(x-3,y-21+bob,8,1,COPPER)
			p.line(x-2,y-15+bob,x+3,y-8+bob,BRASS,2)
			p.rect(x+2,y-10+bob,5,5,SHADE)
		6:
			_shape(p,x,y+bob,[-4,-20,-3,-24,0,-25,3,-23,3,-21,0,-20,-1,-16,-4,-15],CREAM)
			p.line(x-1,y-15+bob,x+4,y-8+bob,CREAM,2)
	p.line(x,y-13+bob,x+6,y-11+bob,coat,2)
	p.rect(x+5,y-12+bob,3,2,SKIN)
	if paid:
		p.rect(x+6,y-16+bob,4,5,GOLD)
		p.rect(x+7,y-15+bob,2,1,SHADE)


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


static func _customer_group(p,level:int,x:int,y:int,v:Dictionary,t:float,pulse:float) -> void:
	var counts:Array=v.get("agent_counts",[])
	var paid:=int(v.get("humans",0))
	var pending:=int(v.get("pending",0))
	var a1:=counts.size()>0 and int(counts[0])>0
	var a2:=counts.size()>1 and int(counts[1])>0
	var coverage := clampf(float(paid) / maxf(1.0, float(v.model.human_limit)), 0.0, 1.0)
	var representatives := ceili(7 * sqrt(coverage))
	for i in representatives:
		_person(p,x-68+i*10,y+13-(i%2)*4,level,i,t,true)
	for i in mini(2,pending):
		_person(p,x-76+i*9,y+21,level,4+i,t,false)
	# Actual generations occupy the scene. Empty space is preserved until the first self-paying agent.
	if a1: _bot(p,x+7,y+11,1,true,t,0)
	if level>=5 and a2: _bot(p,x+34,y+5,2,true,t,1)
	# The second representative enters only with real demand for that generation.
	var human_market := maxf(1.0, float(v.model.human_limit))
	if a1 and float(counts[0]) / human_market >= 0.4:
		_bot(p,x+12,y+28,1,true,t,2)
	if a2 and float(counts[1]) / human_market >= 0.20:
		_bot(p,x+42,y+24,2,true,t,3)
	# This waist-high receipt spindle sits within reach of the paying humans and agents.
	_case(p,x-9,y+1,12,7,3,DEEP,COPPER,INK)
	_disc(p,x-4,y-8,5,COPPER)
	_disc(p,x-4,y-8,3,GOLD if paid>0 or a1 or a2 else SLATE)
	if paid>0 or a1 or a2:
		var lead:=int(t*5)%4
		_shape(p,x,y,[-4,-11,0,-10,2,-7,2,-2,6,-2,7,1,3,4,0,3,-1,-5,-5,-8],GOLD)
		p.rect(x+1,y-5+lead,2,1,SHADE)
	var rate := float(v.get("revenue",0))
	if rate > 0:
		var pace := 0.7 + clampf(log(1.0 + rate / maxf(1, v.model.human_limit)), 0, 4)
		var width := clampi(roundi(2.0 + log(1.0 + float(v.fee))), 3, 8)
		var slip_x := x + 8 + roundi(fmod(t * pace, 1.0) * 12)
		p.rect(slip_x,y+3,width,3,CREAM)
		p.rect(slip_x+1,y+4,width-2,1,SHADE)
	if pulse>0 and v.get("pulse_kind","") in ["agent","fee","market"]:
		var lift:=roundi(7*(1.0-pulse))
		p.rect(x+6,y-16-lift,5,3,GOLD)
