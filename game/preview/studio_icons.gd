extends RefCounted
## Each glyph has a cut silhouette and one spot colour on the shop's printed paper.
const PIXELS := {
	"price_tag":["      +++++++ ","     +ooo###+ ","    +oooo#.#+ ","   +oooooo##+ ","  +ooo##ooo+  "," +ooo##ooo+   ","+o##oo#oo+    ","+oo##ooo+     "," +ooooo+      ","  +ooo+       ","   +++        "],
	"departure":["   ++++       ","  +oooo+      ","  +oooo+      ","   ++++   +   ","  +####+  ++  "," +######+++++ "," +###oo#ooooo+"," +######+++++ ","  +####+  ++  ","  ++  ++  +   ","  ++  ++      "],
	"event_risk":["       ++       ","      +oo+      ","     +oooo+     ","    +oo##oo+    ","   +ooo##ooo+   ","  +oooo##oooo+  "," +ooooo##ooooo+ "," +oooooooooooo+ ","+oooooo##oooooo+","++++++++++++++++"],
	"event_clock":["     ++++++     ","    +oooooo+    ","   +oo##oooo+   ","  +ooo##ooooo+  ","  +ooo####ooo+  ","  +oooooooooo+  ","  +oooooooooo+  ","   +oooooooo+   ","    +oooooo+    ","     ++++++     "],
	"system":["      +++       ","   +++   +++    ","  ++  ooo  ++   "," ++ oo   oo ++  "," + o   +   o +  ","   o  +++  o    ","      #+#       ","     +###+      ","    +#####+     "],
	"rack": [" .++++++++++.   "," +##########+   "," +#oooooo..#+   "," +##########+   "," .++++++++++.   "," +##########+   "," +#oooooo..#+   "," +##########+   "," .++++++++++.   "," +##########+   "," +#oooooo..#+   "," +##########+   "," .++++++++++.   ","  ++      ++    "],
	"market":["     +++.       ","    +###o+  +++ ","    +#oo#+ +#oo+","     +++.  +###+","   .++#++.  +++ ","  +###o##++++#++","  +##oo##+##o##+","  +##o###+#####.","   +####+ .+++. ","    ++.++       ","    ++ ++       ","   .++ ++.      "],
	"agent":["        .++     ","     ++++o+     ","    +.   ++     ","  .++++++++.    ","  +########+    ","  +#......#+    ","+++#+oo+oo#+++  ","+#+#......#+o+  ","+++########+++  ","  .++####++.    ","    ++++++      ","   ++#oo#++     ","   ++++++++     "],
	"fee":  ["   .++++++++.   ","   +oooooooo+   ","   +o######o+   ","   +oooooooo+   ","   +o####ooo+   ","   +oooooooo+   "," ..++++++++++.. "," +############+ "," +#oooooooooo#+ "," +############+ ","  ++++++++++++  ","      +ooo+     ","      +oo#+     ","      +o++      "],
	"research":["    ++++++.     ","     +##+       ","     +..+       ","     +..+       ","    +....+      ","   +..oo..+     ","  +..oooo..+    "," +..oooooo..+   "," +.oooooooo.+   "," +oooooooooo+   ","  ++++++++++    "],
	"evolve":["       ++       ","     ++oo++     ","   ++oo##oo++   ","  +oo######oo+  ","   ++oo##oo++   ","     ++oo++     ","   ++##++##++   ","  +##++  ++##+  ","   ++      ++   "],
	"tool":["       +++ .++  ","      +##+ +o+  ","      +##+++o+  ","     .+#####+   ","    ++oo+++.    ","   ++oo++       ","  ++oo++        "," ++oo++         ","++#o++          ","+##++           ",".++.            "],
	"lock": ["     ++++++     ","    +++..+++    ","    ++    ++    ","    ++    ++    ","  ++++++++++++  ","  +##########+  ","  +####oo####+  ","  +####oo####+  ","  +##########+  ","  ++++++++++++  "],
	"wallet": ["   +++++++   ","  +ooooooo+  "," +oo#####oo+ "," +o##ooo##o+ "," +o##oo###o+ "," +oo#####oo+ ","  +ooooooo+  ","   +++++++   ","   ++...++   ","   +++++++   "],
	"income": ["         +   ","        +o+  ","       +ooo+ ","      +ooooo+","       ++o++ ","  ++++++#o+  ","  +ooooo+++  ","  +o###o+    ","  +o###o+    ","  +ooooo+    ","  +++++++    "],
}

static func stamp(p:CanvasItem, at:Vector2, key:String, step:int, ink:Color, fill:Color, spot:Color) -> void:
	var pattern:Array = PIXELS.get(key,PIXELS.tool)
	for y in pattern.size():
		var row:String=pattern[y]
		for x in row.length():
			var ch:=row[x]
			if ch==" ":
				continue
			var color:=ink
			if ch=="o": color=spot
			if ch=="#": color=fill
			if ch==".": color=ink.lerp(fill,0.45)
			p.draw_rect(Rect2(at.x+x*step,at.y+y*step,step,step),color)
