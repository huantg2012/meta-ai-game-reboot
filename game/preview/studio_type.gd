extends RefCounted
## Compact engraved capitals and numerals for the model plate and the counter strip.
const GLYPHS := {
"0":[14,17,19,21,25,17,14],"1":[4,12,4,4,4,4,14],"2":[14,17,1,6,8,16,31],
"3":[30,1,1,14,1,1,30],"4":[2,6,10,18,31,2,2],"5":[31,16,16,30,1,1,30],
"6":[6,8,16,30,17,17,14],"7":[31,1,2,4,8,8,8],"8":[14,17,17,14,17,17,14],
"9":[14,17,17,15,1,2,12],"+":[0,4,4,31,4,4,0],".":[0,0,0,0,0,0,4],"/":[1,2,2,4,8,8,16],
"A":[14,17,17,31,17,17,17],"C":[15,16,16,16,16,16,15],"D":[28,18,17,17,17,18,28],
"E":[31,16,16,30,16,16,31],"G":[15,16,16,23,17,17,15],"H":[17,17,17,31,17,17,17],
"I":[14,4,4,4,4,4,14],"L":[16,16,16,16,16,16,31],"M":[17,27,21,21,17,17,17],
"O":[14,17,17,17,17,17,14],"P":[30,17,17,30,16,16,16],"R":[30,17,17,30,20,18,17],
"S":[15,16,16,14,1,1,30],"T":[31,4,4,4,4,4,4],"U":[17,17,17,17,17,17,14],
"Y":[17,17,10,4,4,4,4],
}
static func width(text:String,step:int) -> int:
	var pixels:=0
	for ch in text:
		pixels+=3 if ch=="." else (4 if ch==" " else 6)
	return maxi(0,pixels-1)*step

static func paint(p:CanvasItem,x:int,y:int,text:String,step:int,c:Color) -> void:
	for ch in text:
		var bits:Array=GLYPHS.get(ch,[])
		for row in bits.size():
			for col in 5:
				if int(bits[row]) & (1 << (4-col)):
					p.draw_rect(Rect2(x+(col-2 if ch=="." else col)*step,y+row*step,step,step),c)
		x+=(3 if ch=="." else (4 if ch==" " else 6))*step
