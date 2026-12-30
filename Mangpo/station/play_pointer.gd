extends Node
## Only first-person play in the foreground window can own the mouse.
var captured:=false
var _app_active:=true
var _needs_click:=false
var _awaiting_first_focus:=false

func _ready():
	get_window().focus_exited.connect(_release_for_switch)
	get_window().focus_entered.connect(_focus_entered,CONNECT_DEFERRED)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_app_active=false
		_release_for_switch()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_app_active=true

func _exit_tree():
	if captured: set_captured(false)

func _focused()->bool:
	return _app_active and get_window().has_focus()

func _release_for_switch():
	# A delayed file dialog or menu callback must not grab the mouse again.
	_needs_click=true
	set_captured(false)

func _focus_entered():
	if _awaiting_first_focus: set_captured(true)
	else: refresh_free_cursor()

func set_captured(wanted:bool):
	# Godot can deliver the initial window activation after the scene is ready.
	var allowed=wanted and not _needs_click and _app_active
	_awaiting_first_focus=allowed and not get_window().has_focus()
	captured=allowed and not _awaiting_first_focus
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE

func start_play():
	if not _focused(): return
	_needs_click=false
	set_captured(true)

func play_button(event:InputEventMouseButton):
	if event.pressed and event.button_index==MOUSE_BUTTON_LEFT: start_play()

func refresh_free_cursor():
	if captured or not _focused() or Input.get_mouse_button_mask()!=0: return
	# Windows may still have another window's clip rectangle. A repeated VISIBLE
	# is cached by Godot. Both modes below are unconfined and never warp the pointer.
	if DisplayServer.get_name()=="Windows" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
