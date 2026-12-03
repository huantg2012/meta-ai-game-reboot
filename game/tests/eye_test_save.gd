extends SceneTree
## Open the portable save through the actual company screen, including entry, orders and reset.
const Main = preload("res://ui/main.gd")
const Game = preload("res://ui/main.tscn")
const Session = preload("res://local/session.gd")
var errors: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok: errors.append(description)

func run() -> void:
	var scratch := DirAccess.create_temp("eye-playtest-save")
	var regular := scratch.get_current_dir().path_join("company")
	var sandbox := scratch.get_current_dir().path_join("eye")
	var normal := Session.new()
	check(normal.open_slot(1,true,Session.ANY_REVISION,regular,true).ok, "open regular company")
	var wallet: float = normal.query().cash
	var rack: Dictionary = normal._economy._purchase_quote("L1/BUY/rack")
	check(not normal.query().unlimited_cash and normal.submit({"type":"purchase","id":rack.id}).ok
		and normal.query().cash == wallet - rack.cash, "ordinary company pays the quoted price")
	var original := _copies(regular)
	var main := _launch(regular,sandbox)
	if main._desk != null:
		_buy_and_research(main)
		main._leave_game(false)
	else:
		check(false,"sandbox save did not open")
	main.free()
	var resume := _launch(regular,sandbox)
	if resume._desk != null:
		check(resume._desk.live.active_totem == "eye" and resume._desk.live.unlimited_cash
			and int(resume._desk.live.compute_installations) == 224 and not resume._desk.live.job.is_empty(),
			"relaunched sandbox retains its purchases, running research, eye and wallet")
		resume._leave_game(false)
		resume._menu_action("new")
		resume._confirm()
		if resume._desk != null:
			check(resume._desk.live.compute_installations == 196 and resume._desk.live.job.is_empty()
				and resume._desk.live.unlimited_cash and resume._desk.live.active_totem == "eye",
				"confirmed title reset restores the starting stock and eye")
	else:
		check(false,"sandbox did not reload")
	resume.free()
	check(_copies(regular) == original,"ordinary rotating saves remain byte-identical")
	_overflowing_price(scratch.get_current_dir().path_join("high-count"))
	await create_timer(0.15).timeout
	for error in errors: push_error(error)
	print("Eye playtest save: %d failure(s)" % errors.size())
	quit(0 if errors.is_empty() else 1)

func _copies(base: String) -> Array:
	return [FileAccess.get_file_as_string(base + ".0.json"),FileAccess.get_file_as_string(base + ".1.json")]

func _overflowing_price(base: String) -> void:
	var session := Session.new()
	if not session.open_slot(1,false,Session.ANY_REVISION,base,true,Main.EYE_TEST_SEED).ok:
		check(false,"could not create high-count test save")
		return
	const RACK := "L4/BUY/rack"
	var economy := session._economy
	var document := economy.export_state()
	document.state.bought[RACK] = 4096
	document.state.unlimited_cash = false
	check(economy.restore(document) and economy._purchase_quote(RACK).reason == "cash", "ordinary wallet rejects an unrepresentable price")
	document.state.unlimited_cash = true
	check(economy.restore(document),"unlimited high-count company restores")
	economy._world.start(economy._world.catalog.gap_grant, economy.snapshot().time)
	var quote := economy._purchase_quote(RACK)
	check(quote.available and quote.get("price_overflow",false) and is_finite(quote.cash), "unlimited high-count shop quote remains actionable and serializable")
	check(session.submit({"type":"purchase","id":RACK,"quote":quote.world_quote}).ok and session.flush() == OK,
		"order 4097 can be placed and saved at the live quote")
	var resume := Session.new()
	if not resume.open_slot(1,false,Session.ANY_REVISION,base,true).ok:
		check(false,"could not reload order 4097")
		return
	var restored := resume._economy.export_state()
	check(restored.state.bought[RACK] == 4097 and restored.state.compute_installations == 200
		and restored.state.unlimited_cash and is_finite(restored.state.cash)
		and restored.world.active[0].baseline.extra_hardware_wait == 0.0,
		"order 4097 adds four machines and saves finite wallet and event data")

func _launch(regular: String, sandbox: String) -> Main:
	var main: Main = Game.instantiate()
	main.eye_test = true
	main.save_path = regular
	main.eye_test_save_path = sandbox
	root.add_child(main)
	return main

func _buy_and_research(main: Main) -> void:
	var desk := main._desk
	check(desk.company_starting() and desk.live.level == 3 and desk.live.active_totem == "eye"
		and desk.live.compute_installations == 196 and desk.live.unlimited_cash, "entry starts L04 assembly from 196 machines")
	desk.set_process(false)
	for frame in 600:
		if not desk.company_starting(): break
		desk._advance_company_setup(1.0/24.0)
	check(not desk.company_starting(),"assembly finishes")
	main._session.set_paused(true)
	desk._refresh()
	var wallet: float = desk.live.cash
	var order := -1
	for i in desk.current_order_count:
		if desk.rows[i].id == "L4/BUY/rack": order = i
	if order < 0:
		check(false,"missing hardware in the shop")
		return
	check(desk.rows[order].cash > wallet,"purchase costs more than the underlying finite ledger")
	# Six orders complete the eye at 220 machines. The seventh starts its outer growth.
	for i in 7:
		desk._order(order)
		check(desk.live.compute_installations == 196 + 4 * (i+1) and desk.live.cash == wallet,
			"purchase %d delivers four machines without a debit" % (i+1))
	desk.buttons.totems.pressed.emit()
	check(desk.totem_menu._balance.text.contains("∞"),"totem menu shows the unlimited wallet")
	desk.totem_menu.dismiss()
	check(main._session.submit({"type":"research","id":"L4/RES/signal"}).ok and main._session.query().cash == wallet,
		"ordinary research starts without a debit")
	check(main._session.submit({"type":"research","id":"L4/RES/reason"}).get("reason") == "slot_busy",
		"an unlimited wallet still respects an occupied laboratory")
	# Event signing and the second payment use independent cash checks.
	var economy := main._session._economy
	economy._world.start(economy._world.catalog.sun_auction, economy.snapshot().time)
	var item: Dictionary = economy._world.state.active[-1]
	check(economy.command({"type":"world_choice","id":item.key,"choice":"2"}).ok
		and economy.command({"type":"world_choice","id":item.key,"choice":"complete"}).ok
		and economy.snapshot().cash == wallet,"event deposit and tail payment accept the unlimited wallet")
