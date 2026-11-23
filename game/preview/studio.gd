extends Control
const Session = preload("res://preview/studio_session.gd")
const World = preload("res://preview/studio_world.gd")
const Icons = preload("res://preview/studio_icons.gd")
const Type = preload("res://preview/studio_type.gd")

const DESIGN := Vector2i(1152,648)
const BG := Color("#16242b")
const DECK := Color("#24363b")
const EDGE := Color("#46616a")
const PALE := Color("#eee2c6")
const SOFT := Color("#a7bab6")
const MINT := Color("#88d9ba")
const GOLD := Color("#f2be73")
const LILAC := Color("#ccb1ce")
const CLAY := Color("#e99c7f")
const PAPER := Color("#d3c29e")
const PRINT := Color("#263638")
const DIM_INK := Color("#475556")
const SPEEDS := [1,10,60,600,3600]
const PLACES := ["临街出租屋","神使通讯楼","档案街区","城区验证炉","青铜船坞","分包港湾","冲积平原","大陆档案井","地球轨道","行星透镜"]
const FOCUS_BUYS := ["market","egg","strike","meter","agent1","agent2","charter","audit","census","agent5"]
const REASONS := {"cash":"余额不足","capacity":"算力不足","intelligence":"智力不足","learned":"已完成","slot_busy":"实验席占用","ratio_cap":"比例已满","purchase_cap":"已购满","policy_active":"恢复中"}
const ROW_TOP := 151
const ROW_H := 113

var session := Session.new()
var world := World.new()
var frame := SubViewport.new()
var live: Dictionary = {}
var models: Array = []
var rows: Array = []
var research_tab := false
var page := 0
var speed := 0
var clock := 0.0
var since_draw := 0.0
var effect := 0.0
var event_kind := ""
var receipt := ""
var receipt_life := 0.0
var shutter := 0.0
var is_capturing := false
var pointer := ""
var buttons: Dictionary = {}
var model_menu := PopupMenu.new()
var main_font := SystemFont.new()
var heavy := SystemFont.new()
var mono := SystemFont.new()
var world_view: Dictionary = {}
var overlay := Control.new()
var prior_world: Dictionary = {}
var payout_age := 0.0
var payout := 0.0
var pending_income := 0.0
var next_payout := 0.0
var popup := ""
const TILLS := [Vector2(214,122),Vector2(171,163),Vector2(188,153),Vector2(209,148),Vector2(243,170),Vector2(250,199),Vector2(320,150),Vector2(159,172),Vector2(243,200),Vector2(137,187)]
const LABS := [Vector2(239,131),Vector2(207,120),Vector2(204,160),Vector2(248,136),Vector2(342,140),Vector2(369,123),Vector2(339,175),Vector2(320,161),Vector2(292,192),Vector2(362,152)]

func _ready() -> void:
	get_window().title = "模型公司 · 夜班营业所"
	get_window().content_scale_size = DESIGN
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	get_window().size = DESIGN
	main_font.font_names = PackedStringArray(["PingFang SC","Noto Sans CJK SC","Microsoft YaHei","sans-serif"])
	heavy.font_names = main_font.font_names
	heavy.font_weight = 720
	mono.font_names = PackedStringArray(["Menlo","Consolas","DejaVu Sans Mono","monospace"])
	if not session.open():
		push_error("无法载入评审样机的本地经济数据")
		get_tree().quit(1)
		return
	models=session.model_list()
	frame.size = Vector2i(400,230)
	frame.render_target_update_mode = SubViewport.UPDATE_ONCE
	frame.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(frame)
	frame.add_child(world)
	var image := TextureRect.new()
	image.position = Vector2(16,89)
	image.size = Vector2(800,460)
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = frame.get_texture()
	add_child(image)
	overlay.position=image.position
	overlay.size=image.size
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.clip_contents=true
	add_child(overlay)
	overlay.draw.connect(_on_overlay_draw)
	_controls()
	_refresh()
	var args := OS.get_cmdline_user_args()
	var capture_index := args.find("--capture-studio")
	if capture_index >= 0 and capture_index+1 < args.size():
		is_capturing = true
		_capture.call_deferred(args[capture_index+1])
	var reel_index:=args.find("--capture-shift")
	if reel_index>=0 and reel_index+1<args.size():
		is_capturing=true
		_capture_shift.call_deferred(args[reel_index+1])

func _controls() -> void:
	_hit("model",Rect2(12,5,176,66),_select_model,"选择观测代际（← →），返回时保留本次操作。")
	_hit("buytab",Rect2(843,99,124,39),_tab.bind(false),"浏览本代购买项")
	_hit("labtab",Rect2(971,99,125,39),_tab.bind(true),"浏览本代能力研究")
	for i in 3:
		_hit("row"+str(i),Rect2(844,ROW_TOP+i*ROW_H,285,ROW_H-6),_order.bind(i),"")
	_hit("prev",Rect2(846,497,53,34),_page.bind(-1),"上一页")
	_hit("next",Rect2(1076,497,53,34),_page.bind(1),"下一页")
	_hit("speed",Rect2(842,548,287,32),_change_speed,"切换本次试演的时间倍率")
	_hit("admission",Rect2(692,552,124,29),_admission,"暂停或恢复新用户接入")
	_hit("research",Rect2(491,597,176,41),_quick_research,"开始当前课题；其余课题在研究页")
	_hit("evolve",Rect2(684,591,451,49),_evolve,"提交当前代进化研究")
	add_child(model_menu)
	for i in models.size():
		var model:Dictionary = models[i]
		model_menu.add_item("%02d   %s  ·  %s" % [i+1,model.name,model.gloss],i)
	model_menu.id_pressed.connect(_jump)

func _hit(id:String, area:Rect2, fn:Callable, tip:String) -> void:
	var b := Button.new()
	b.flat = true
	b.modulate = Color(1,1,1,0)
	b.position = area.position
	b.size = area.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = tip
	b.pressed.connect(fn)
	b.mouse_entered.connect(_hover.bind(id))
	b.mouse_exited.connect(_hover.bind(""))
	b.focus_entered.connect(queue_redraw)
	b.focus_exited.connect(queue_redraw)
	add_child(b)
	buttons[id]=b

func _hover(id:String) -> void:
	pointer=id
	queue_redraw()

func _select_model() -> void:
	var factor := get_screen_transform()
	model_menu.position = Vector2i(factor * Vector2(14,68))
	model_menu.popup()

func _jump(level:int) -> void:
	if level==int(live.level) or not session.visit(level): return
	page=0
	research_tab=false
	effect=0.0
	shutter=0.0
	receipt_life=0.0
	event_kind=""
	popup=""
	payout=0
	payout_age=0
	next_payout=0
	pending_income=0
	_refresh()

func _tab(research:bool) -> void:
	research_tab=research
	page=0
	_refresh()

func _page(direction:int) -> void:
	page=clampi(page+direction,0,_pages()-1)
	_refresh()

func _pages() -> int:
	return maxi(1,ceili(rows.size()/3.0))

func _change_speed() -> void:
	speed=(speed+1)%SPEEDS.size()
	queue_redraw()

func _admission() -> void:
	session.submit({"type":"set_admission_paused","paused":not live.paused})
	_refresh()

func _quick_item() -> Dictionary:
	for item:Dictionary in live.research:
		if str(item.id).ends_with("/product") and not item.learned: return item
	for item:Dictionary in live.research:
		if not item.learned: return item
	return {}

func _quick_research() -> void:
	var item:=_quick_item()
	if not item.is_empty() and item.available: _act(item,"research")

func _evolve() -> void:
	if not live.evolution.is_empty() and live.evolution.available: _act(live.evolution,"evolve")

func _order(slot:int) -> void:
	var idx:=page*3+slot
	if idx<rows.size() and rows[idx].available:
		_act(rows[idx],"research" if research_tab else "purchase")

func _act(item:Dictionary,kind:String) -> void:
	var before:=live
	var result:=session.submit({"type":kind,"id":item.id})
	if not result.ok:
		_refresh()
		return
	event_kind=_item_kind(item) if kind=="purchase" else "research"
	effect=1
	receipt_life=4
	_refresh()
	var change:=float(live.revenue)-float(before.revenue)
	var new_agents:=int(live.subscribers-live.humans)-int(before.subscribers-before.humans)
	var gained:=int(live.humans)-int(before.humans)
	var details:=PackedStringArray(["−"+_n(item.cash)])
	if live.capacity>before.capacity: details.append("算力 +"+_n(live.capacity-before.capacity))
	if gained>0: details.append("付费人类 +"+_n(gained))
	if new_agents>0: details.append("Agent +"+_n(new_agents))
	if absf(change)>0.01: details.append("收入 %s%s/分" % ["+" if change>0 else "",_n(change)])
	if kind!="purchase": details.append("锁定 "+_n(live.locked)+" 算力")
	if details.size()==1: details.append(str(item.name))
	receipt="   ·   ".join(details)
	if new_agents>0:
		var growth:PackedStringArray=[]
		for i in live.agents.size():
			var delta:=int(live.agents[i].count)-int(before.agents[i].count)
			if delta>0: growth.append("A%d +%s" % [i+1,_n(delta)])
		popup=growth[0] if growth.size()==1 else "付费 Agent  +"+_n(new_agents)
	elif gained>0: popup="新付费  +"+_n(gained)
	elif live.capacity>before.capacity: popup="算力  +"+_n(live.capacity-before.capacity)
	elif kind!="purchase": popup="实验开工  ·  锁定 "+_n(live.locked)
	elif absf(change)>0.01: popup="收入  "+("+" if change>0 else "")+_n(change)+"/分"
	else: popup=str(item.name)
	overlay.queue_redraw()
	queue_redraw()

func _process(delta:float) -> void:
	if live.is_empty() or is_capturing: return
	clock+=delta
	since_draw+=delta
	if since_draw<1.0/15.0: return
	var elapsed:=since_draw
	since_draw=0
	_tick(elapsed)

func _tick(elapsed:float) -> void:
	var before:=live
	var old_world:=world_view
	effect=maxf(0,effect-elapsed/1.35)
	shutter=maxf(0,shutter-elapsed/1.3)
	receipt_life=maxf(0,receipt_life-elapsed)
	session.advance(elapsed*SPEEDS[speed])
	_refresh()
	next_payout+=elapsed
	payout_age=maxf(0,payout_age-elapsed)
	pending_income+=maxf(0,live.cash-before.cash)
	if next_payout>=2.0:
		next_payout=0
		payout=pending_income
		pending_income=0
		payout_age=0.88
	if before.level != live.level:
		event_kind="evolve"
		shutter=1
		prior_world=old_world
		popup="发布  "+str(live.model.name)
		page=0
		receipt="发布成功    "+live.model.name+" · "+live.model.meaning.gloss
		receipt_life=5
		effect=1
		_refresh()
	elif not before.job.is_empty() and live.job.is_empty():
		event_kind="research"
		popup="研究完成  ·  智力 "+_n(live.iq)
		receipt="%s完成   ·   智力 %s → %s   ·   释放算力 %s" % [before.job.name,_n(before.iq),_n(live.iq),_n(before.locked)]
		effect=1
		receipt_life=5
		_refresh()

func _refresh() -> void:
	live=session.query()
	var source:Array=live.research if research_tab else live.purchases
	rows=[]
	var focus:Array=["product","signal","reason"] if research_tab else ["stellar" if live.level==9 else "rack",FOCUS_BUYS[int(live.level)],"fee"]
	for key:String in focus:
		for row:Dictionary in source:
			if str(row.id).ends_with("/"+key) and not rows.has(row): rows.append(row)
	for row:Dictionary in source:
		if not rows.has(row): rows.append(row)
	page=clampi(page,0,_pages()-1)
	for i in 3:
		var idx:=page*3+i
		var b:Button=buttons["row"+str(i)]
		b.disabled=idx>=rows.size() or not rows[idx].available
		b.tooltip_text=(str(rows[idx].description)+"  "+_reason(rows[idx])) if idx<rows.size() else ""
	buttons.prev.disabled=page==0
	buttons.next.disabled=page>=_pages()-1
	var quick:=_quick_item()
	buttons.research.disabled=quick.is_empty() or not quick.available
	buttons.evolve.disabled=live.evolution.is_empty() or not live.evolution.available
	var counts:=PackedInt64Array()
	for a:Dictionary in live.agents: counts.append(int(a.count))
	world_view=live.duplicate(false)
	world_view["agents"]=int(live.subscribers-live.humans)
	world_view["agent_counts"]=Array(counts)
	world_view["running"]=not live.job.is_empty()
	world_view["product_learned"]=false
	for study:Dictionary in live.research:
		if str(study.id).ends_with("/product"):
			world_view["product_learned"]=study.learned
			break
	world_view["pulse_kind"]=event_kind
	var racks:=0
	for row:Dictionary in live.purchases:
		if str(row.id).get_slice("/",2) in ["rack","stellar","reserve","lease","sun"]: racks+=int(row.count)
	world_view["racks"]=racks
	world.view=prior_world if shutter>0.5 and not prior_world.is_empty() else world_view
	world.t=clock
	world.pulse=effect
	world.queue_redraw()
	frame.render_target_update_mode=SubViewport.UPDATE_ONCE
	overlay.queue_redraw()
	queue_redraw()

func _item_kind(item:Dictionary) -> String:
	var key:=str(item.id).get_slice("/",2)
	if key.begins_with("agent"): return "agent"
	if key in ["rack","reserve","lease","stellar","sun"]: return "rack"
	if key in ["market","civic","census"]: return "market"
	if key in ["fee","wholesale"]: return "fee"
	return "tool"

func _reason(q:Dictionary) -> String:
	return str(REASONS.get(q.get("reason",""),""))

func _input(event:InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or live.is_empty() or model_menu.visible: return
	match event.keycode:
		KEY_LEFT: _jump(maxi(0,int(live.level)-1))
		KEY_RIGHT: _jump(mini(models.size()-1,int(live.level)+1))
		KEY_1, KEY_2, KEY_3: _order(event.keycode-KEY_1)
		KEY_R: _quick_research()
		KEY_T: _change_speed()
		_: return
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if live.is_empty(): return
	_p(0,0,1152,648,BG)
	_p(0,0,1152,3,MINT.darkened(0.15))
	_header()
	_p(13,86,806,466,Color("#09191e"))
	_p(15,88,802,462,EDGE)
	_status()
	_shop()
	_lab()

func _header() -> void:
	var rank:=int(live.level)
	_p(15,15,4,50,MINT)
	var type_scale:=4 if Type.width(live.model.name,4)<159 else 2
	Type.paint(self,28,16,live.model.name,type_scale,PALE)
	_text(28,66,"%02d / 10    %s  ▾" % [rank+1,live.model.meaning.gloss],13,MINT,158)
	var columns: Array = [
		[199,173,"账户余额",live.cash,PALE],
		[382,177,"订阅收入 / 分",live.revenue,GOLD],
		[567,128,"付费人类",live.humans,PALE],
		[701,165,"付费 Agent",int(live.subscribers-live.humans),LILAC],
		[876,256,"空闲 / 总算力",0,MINT],
	]
	for i in columns.size():
		var col:Array=columns[i]
		var x:int=col[0]
		_p(x-8,17,1,49,EDGE.darkened(0.2))
		_text(x+4,31,col[2],13,SOFT,col[1])
		var value:=_n(floorf(col[3]) if i==0 else col[3])
		if i==1: value="+"+value
		if i==4: value=_n(live.free)+" / "+_n(live.capacity)
		_counter(x+3,40,value,col[1]-6,col[4])
	_p(14,78,1123,1,EDGE)
	_p(15,78,88,2,MINT)

func _status() -> void:
	var message:=str(PLACES[int(live.level)])
	var detail: String
	if receipt_life>0: detail=receipt
	elif live.pending>0: detail="候补 "+_n(live.pending)+(" 人  ·  已暂停，恢复接入" if live.paused else " 人  ·  算力不足，扩容可接入")
	elif live.paused: detail="已暂停新接入，现有订阅继续结算"
	else: detail="营业中   ·   候补 0"
	_p(16,551,800,31,DECK)
	_p(17,552,3,29,GOLD if receipt_life>0 else MINT)
	_text(25,572,message,14,PALE,110,heavy)
	_p(137,556,1,20,EDGE)
	_text(149,572,detail,14,GOLD if receipt_life>0 else (CLAY if live.pending>0 else SOFT),536)
	_plate("admission",Rect2(692,554,124,26),"恢复接入" if live.paused else "暂停新接入",13,DECK.lightened(0.06),SOFT)

func _shop() -> void:
	_p(830,87,309,454,Color("#0e1d22"))
	_p(834,89,303,448,Color("#718481"))
	_p(837,92,297,442,PAPER)
	# Fold & edge of the bound order pad.
	_p(837,92,5,442,Color("#a59375"))
	_p(1130,94,2,437,Color("#a39375"))
	var active:=Rect2(844 if not research_tab else 973,100,121,33)
	_p(845,100,247,34,Color("#bdad90"))
	draw_rect(active,PRINT)
	_text(852,123,"采购单",19,PALE if not research_tab else DIM_INK,105,heavy)
	_text(982,123,"研究单",19,PALE if research_tab else DIM_INK,105,heavy)
	for rivet_y in [102,125]:
		_p(1115,rivet_y,7,3,Color("#796f5d"))
		_p(1115,rivet_y,5,1,Color("#f1e0c0"))
	_p(844,141,278,2,DIM_INK)
	for slot in 3:
		var index:=page*3+slot
		if index<rows.size(): _row(slot,rows[index])
	for x in range(849,1129,9): _p(x,493,5,1,DIM_INK)
	_plate("prev",Rect2(846,499,51,28),"‹",21,Color("#b3a386"),PRINT)
	_plate("next",Rect2(1077,499,51,28),"›",21,Color("#b3a386"),PRINT)
	_text_center(905,519,"第 %d / %d 页" % [page+1,_pages()],13,DIM_INK,165)
	_plate("speed",Rect2(835,548,299,33),"试演速度     ×%d     ▸" % SPEEDS[speed],14,DECK,SOFT)

func _row(slot:int, item:Dictionary) -> void:
	var x:=846
	var y:=ROW_TOP+slot*ROW_H
	var active:bool=item.available
	var id:="row"+str(slot)
	var over:bool=pointer==id or buttons[id].has_focus()
	if active and over: _p(x-2,y-3,285,107,Color("#e6d6b5"))
	var kind:="research" if research_tab else _item_kind(item)
	var tint:=Color("#88afa3") if kind=="rack" else (Color("#bc9cae") if kind in ["research","agent"] else Color("#d9a568"))
	_p(x+1,y+10,42,40,Color("#b1a283"))
	_p(x+3,y+8,40,39,tint)
	Icons.stamp(self,Vector2(x+7,y+14),kind,2,PRINT,Color("#667770"),Color("#efe0bd"))
	_text(x+49,y+26,item.name,19,PRINT,229,heavy)
	var info:=_item_info(item)
	_text(x+49,y+47,info,13,DIM_INK,226)
	_text(x+4,y+79,"[%d]" % (slot+1),13,DIM_INK,35,mono)
	var amount:="¥ "+_n(item.cash)
	var fill:=PRINT if active else Color("#bdaf94")
	var recommended:bool=active and not research_tab and ((kind=="rack" and live.pending>0 and not live.paused and live.pending_reason=="capacity") or (kind=="agent" and item.count==0))
	if recommended: fill=Color("#f0bb72")
	_p(x+49,y+58,226,32,fill)
	_p(x+49,y+89,226,2,Color("#867c66"))
	_text(x+57,y+80,amount,18,PRINT if recommended else (PALE if active else DIM_INK),126,heavy)
	_text_right(x+178,y+79,("开工" if research_tab else "购入") if active else _reason(item),14,PRINT if recommended else (MINT if active else DIM_INK),89,heavy)
	if active and over: _p(x+49,y+58,3,31,GOLD)
	for px in range(x+2,x+277,8): _p(px,y+104,4,1,Color("#ae9f82"))

func _item_info(item:Dictionary) -> String:
	if research_tab: return "锁定 %s 算力 · %s" % [_n(item.capacity),_duration(item.duration)]
	var key:=str(item.id).get_slice("/",2)
	if item.effects.size()==1:
		var op:Dictionary=item.effects[0]
		if op.op=="capacity_packs": return "算力 +"+_n(ceilf(live.pack*op.value))
		if op.op=="multiply" and op.field=="fee": return "每席订阅费 ×"+_n(op.value)
		if op.op=="agent_ratio": return "A%d 派生比例 +%s" % [int(op.generation),_n(op.value)]
	if key=="market": return "招募本代候补用户"
	return str(item.description).get_slice("。",0)

func _lab() -> void:
	_p(0,588,1152,60,Color("#1c2c32"))
	_p(16,590,1119,1,EDGE)
	Icons.stamp(self,Vector2(21,604),"research",2,LILAC,Color("#776581"),PALE)
	_text(54,612,"智力",12,SOFT,98)
	_text(54,634,_n(live.iq),21,LILAC,117,heavy)
	_p(177,600,1,36,EDGE)
	var item:=_quick_item()
	var busy:bool=not live.job.is_empty()
	var name:=str(live.job.name) if busy else str(item.get("name","本代研究已完成"))
	var terms:="研究席  空闲"
	if busy: terms="研究席  运行中   ·   锁定 "+_n(live.locked)+" 算力"
	elif not item.is_empty(): terms+="   ·   ¥"+_n(item.cash)+"   ·   需 "+_n(item.capacity)+" 算力"
	_text(190,611,terms,12,LILAC,292)
	_text(190,634,name,20,PALE,294,heavy)
	var lab_state:="已完成"
	if busy:
		lab_state="剩余  "+_duration(live.job.ends-live.time)
		var progress:float=(live.time-live.job.started)/(live.job.ends-live.job.started)
		_p(191,640,292,3,EDGE)
		_p(191,640,292*clampf(progress,0,1),3,LILAC)
	elif not item.is_empty():
		lab_state="开工  ¥"+_n(item.cash) if item.available else _reason(item)
	_plate("research",Rect2(491,599,176,37),lab_state,15,Color("#5e5367") if not buttons.research.disabled else DECK,LILAC)
	_p(682,599,1,39,EDGE)
	var evo:Dictionary=live.evolution
	var label:="终代 · 持续经营" if evo.is_empty() else "进化   "+str(evo.next.name)
	var gate:=""
	if not evo.is_empty():
		gate="可以发布研究" if evo.available else _reason(evo)
		if evo.reason=="intelligence": gate="需智力 "+_n(evo.min_iq)
		if evo.reason=="cash": gate="需 ¥"+_n(evo.cash)
		if evo.reason=="capacity": gate="需总算力 "+_n(evo.required_capacity)
	var end_color:=GOLD if not evo.is_empty() and evo.available else SOFT
	_plate("evolve",Rect2(695,599,437,37),"",15,DECK,end_color)
	_text(706,624,label,17,end_color,228,heavy)
	_text_right(937,623,gate,13,SOFT,181)

func _plate(id:String, area:Rect2, text:String, pt:int, fill:Color, ink:Color) -> void:
	var hover:bool=(pointer==id or buttons[id].has_focus()) and not buttons[id].disabled
	draw_rect(area,fill.lightened(0.13) if hover else fill)
	draw_rect(Rect2(area.position,Vector2(area.size.x,1)),ink.darkened(0.45))
	if hover: draw_rect(Rect2(area.position,Vector2(3,area.size.y)),GOLD)
	if not text.is_empty(): _text_center(area.position.x,area.get_center().y+pt*.35,text,pt,ink,area.size.x)

func _p(x:float,y:float,w:float,h:float,col:Color) -> void:
	draw_rect(Rect2(x,y,w,h),col)

func _text(x:float, baseline:float, value:String, pt:int, col:Color, w:float, font:Font=null, align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f:=font if font else main_font
	while pt>12 and f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
		pt-=1
	var rendered:=value
	if f.get_string_size(rendered,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
		while rendered.length()>1 and f.get_string_size(rendered+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
			rendered=rendered.left(-1)
		rendered+="…"
	draw_string(f,Vector2(x,baseline),rendered,align,w,pt,col)

func _text_center(x:float,y:float,value:String,pt:int,col:Color,w:float) -> void:
	_text(x,y,value,pt,col,w,null,HORIZONTAL_ALIGNMENT_CENTER)

func _text_right(x:float,y:float,value:String,pt:int,col:Color,w:float,font:Font=null) -> void:
	_text(x,y,value,pt,col,w,font,HORIZONTAL_ALIGNMENT_RIGHT)

func _n(value:float) -> String:
	var units:=[[1e16,"京"],[1e12,"万亿"],[1e8,"亿"],[1e4,"万"]]
	for u:Array in units:
		if absf(value)>=float(u[0]): return _decimal(value/float(u[0]))+str(u[1])
	return _decimal(value)

func _decimal(value:float) -> String:
	var result:="%.2f" % value
	return result.trim_suffix("0").trim_suffix("0").trim_suffix(".")

func _counter(x:int,y:int,value:String,w:int,color:Color) -> void:
	var step:=3
	var chars:=value.length()
	var han:=0
	for ch in value:
		if ch in ["亿","万","京"]: han+=1
	if Type.width(value,step)+han*3>w: step=2
	for i in chars:
		var ch:=value[i]
		if ch in ["亿","万","京"]:
			draw_string(heavy,Vector2(x,y+7*step-1),ch,HORIZONTAL_ALIGNMENT_LEFT,-1,step*6,color)
			x+=step*6+1
		else:
			Type.paint(self,x,y,ch,step,color)
			x+=(3 if ch=="." else (3 if ch==" " else 6))*step

func _on_overlay_draw() -> void:
	if live.is_empty(): return
	if shutter>0:
		var cover:=1.0-absf(2.0*shutter-1.0)
		var h:=roundf(cover*231)
		overlay.draw_rect(Rect2(0,0,800,h),BG)
		overlay.draw_rect(Rect2(0,460-h,800,h),BG)
		if cover>0.66:
			overlay.draw_string(heavy,Vector2(0,225),"发布  "+str(live.model.name),HORIZONTAL_ALIGNMENT_CENTER,800,27,PALE)
		return
	var paying:=effect<=0 and payout_age>0 and payout>0
	if not paying and (effect<=0 or popup.is_empty()): return
	var label:="+ "+_n(payout) if paying else popup
	var ink:=GOLD if paying or event_kind in ["fee","market"] else (LILAC if event_kind in ["agent","research"] else MINT)
	var place:Vector2=TILLS[int(live.level)]*2
	if not paying:
		if event_kind=="research": place=LABS[int(live.level)]*2
		elif live.level==5 and event_kind=="agent": place=Vector2(282,118)*2
		elif live.level==9 and event_kind=="agent": place=Vector2(70,135)*2
		elif live.level==0 and event_kind=="rack": place=Vector2(311,72)*2
	var drift:=1.0-(payout_age/0.88 if paying else effect)
	var font_size:=14 if paying else 18
	var width:=ceilf(heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)+18
	var corner:=Vector2(clampf(place.x-width/2,4,795-width),clampf(place.y-30-drift*15,5,424)).round()
	overlay.draw_rect(Rect2(corner,Vector2(width,font_size+12)),Color("#15242dee"))
	overlay.draw_rect(Rect2(corner,Vector2(3,font_size+12)),ink)
	overlay.draw_string(heavy,corner+Vector2(9,font_size+2),label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,ink)

func _duration(seconds:float) -> String:
	var n:=maxi(0,ceili(seconds))
	if n<60: return "%d秒"%n
	if n<3600: return "%d分%02d秒"%[n/60,n%60]
	return "%d时%02d分"%[n/3600,(n%3600)/60]

func _capture(path:String) -> void:
	if DirAccess.make_dir_recursive_absolute(path)!=OK:
		get_tree().quit(1)
		return
	var images:=0
	for level in models.size():
		if level!=0: _jump(level)
		clock=1.0
		_refresh()
		if level in [5,9]:
			_order(1)
			clock=1.5
			_refresh()
		var stem:="%02d-%s"%[level+1,str(live.model.name).to_lower()]
		if not await _save_frame(path.path_join(stem+".png")): return
		images+=1
		if level==0:
			assert(live.pending==25 and live.cash==840)
			_order(0)
			assert(live.pending==0 and live.humans==65 and live.cash==725)
			clock=1.7
			_refresh()
			if not await _save_frame(path.path_join("01-echo-after.png")): return
			_quick_research()
			assert(live.locked==61)
			_tick(12)
			if not await _save_frame(path.path_join("01-echo-lab.png")): return
			images+=2
	print("Captured %d live Godot frames." % images)
	get_tree().quit()

func _save_frame(path:String) -> bool:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var screenshot:=get_viewport().get_texture().get_image()
	if screenshot.is_empty() or screenshot.save_png(path)!=OK:
		push_error("无法导出原画 "+path)
		get_tree().quit(1)
		return false
	return true

func _capture_shift(path:String) -> void:
	if DirAccess.make_dir_recursive_absolute(path)!=OK:
		get_tree().quit(1)
		return
	for n in 108:
		if n==15: buttons.row0.pressed.emit()
		if n==47:
			buttons.research.pressed.emit()
			_change_speed()
		clock+=0.1
		_tick(0.1)
		if not await _save_frame(path.path_join("%03d.png" % n)): return
	print("Captured ECHO admission, research and completion at 10 frames per second.")
	get_tree().quit()
