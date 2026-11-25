extends SceneTree
## Exercise the same event route as the desktop and touch interfaces.

const Opening = preload("res://opening/opening.gd")
const Shots = preload("res://opening/shots.gd")

var failures: Array[String] = []
var desk_actions := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures.append(reason)


func _mouse(pressed: bool, device := 0) -> void:
	var event := InputEventMouseButton.new()
	event.device = device
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = Vector2(25, 25)
	event.pressed = pressed
	root.push_input(event, true)


func _touch(pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = Vector2(25, 25)
	event.pressed = pressed
	root.push_input(event, true)


func _key(code: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	root.push_input(event, true)


func _run() -> void:
	var desk := Button.new()
	desk.size = Vector2(200, 120)
	desk.text = "Desk input target"
	desk.pressed.connect(func() -> void: desk_actions += 1)
	root.add_child(desk)
	desk.grab_focus()

	var opening := Opening.new()
	opening.mount(root, desk, true)
	await process_frame
	_check(opening.find_children("*", "BaseButton", true, false).is_empty(), "The prologue has no buttons")
	_mouse(false)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	opening._process(30.0)
	_check(opening._index == 0 and not opening._completed, "Unmatched release, Esc and elapsed time leave the first shot in place")

	_touch(true)
	_mouse(true, InputEvent.DEVICE_ID_EMULATION)
	_touch(false)
	_mouse(false, InputEvent.DEVICE_ID_EMULATION)
	_check(opening._index == 1, "Mouse emulation must not turn a tap into two pages")
	_key(KEY_SPACE, true)
	await create_timer(0.12).timeout
	_check(opening._hold_progress.value > 0, "Holding Space displays skip progress")
	_key(KEY_SPACE, false)
	_check(opening._index == 1 and not opening._completed and opening._hold_progress.value == 0, "A short press resets progress without turning the page")

	_key(KEY_SPACE, true)
	opening.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	opening._process(1.5)
	opening.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_key(KEY_SPACE, true, true)
	opening._process(1.5)
	_key(KEY_SPACE, false)
	_check(not opening._completed, "Refocusing with Space down must require a fresh press")
	for i in range(2, Shots.SHOTS.size()):
		_mouse(true)
		_mouse(false)
		_check(opening._index == i, "A click advances exactly one shot")
	_mouse(true)
	_check(not opening._completed, "The last mousedown must not reach the desk")
	_mouse(false)
	await process_frame
	await process_frame
	_check(desk.visible and desk.has_focus() and desk_actions == 0, "Finishing restores the desk without activating its focused button")

	opening = Opening.new()
	opening.mount(root, desk, true)
	await process_frame
	_key(KEY_SPACE, true)
	await create_timer(Opening.SKIP_HOLD_SECONDS + 0.18).timeout
	_check(desk.visible, "A continuous hold skips from the first shot")
	_key(KEY_SPACE, true, true)
	_key(KEY_SPACE, false)
	_check(desk_actions == 0, "Space repeat/release after the skip must not activate the restored button")
	for problem in failures:
		printerr(problem)
	if failures.is_empty():
		print("Opening input verified: click, tap, held skip, focus loss, replay and release isolation.")
	quit(0 if failures.is_empty() else 1)
