extends Node
## Only first-person play in the foreground window can own the mouse.
const RT_PRESS=.5
const RT_RELEASE=.35
var captured:=false
var _app_active:=true
var _needs_click:=false
var _awaiting_first_focus:=false
var pad_device:=-1
var pad_left:=Vector2.ZERO
var pad_right:=Vector2.ZERO
var pad_run:=false
var _pad_jump:=false

func clear_pad():
	pad_device=-1
	pad_left=Vector2.ZERO
	pad_right=Vector2.ZERO
	pad_run=false
	_pad_jump=false

static func stick(raw:Vector2)->Vector2:
	const DEAD=.18
	var amount=clampf((raw.length()-DEAD)/(1.-DEAD),0.,1.)
	return raw.normalized()*amount

func pad_move()->Vector3:
	var v=stick(pad_left)
	return Vector3(v.x,0.,v.y)

func pad_look(delta:float,sensitivity:float)->Vector2:
	var v=stick(pad_right)
	return v*Vector2(3.2,2.3)*v.length()*minf(delta,.1)*sensitivity*.01

# A single active controller supplies both sticks. Jump on a fresh A press.
func read_pad(event:InputEvent)->bool:
	if not captured:
		if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]:
			start_play()
			# Consume the press used to resume until the player releases A.
			if captured and event.button_index==JOY_BUTTON_A:
				pad_device=event.device
				_pad_jump=true
		return false
	if event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_TRIGGER_RIGHT:
			if event.device!=pad_device and event.axis_value<RT_PRESS: return false
		else:
			if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]: return false
			if event.device!=pad_device and absf(event.axis_value)<.18: return false
	elif event is InputEventJoypadButton:
		if event.button_index!=JOY_BUTTON_A: return false
		if event.device!=pad_device and not event.pressed: return false
	else: return false
	if event.device!=pad_device:
		clear_pad()
		pad_device=event.device
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_LEFT_X: pad_left.x=event.axis_value
			JOY_AXIS_LEFT_Y: pad_left.y=event.axis_value
			JOY_AXIS_RIGHT_X: pad_right.x=event.axis_value
			JOY_AXIS_RIGHT_Y: pad_right.y=event.axis_value
			JOY_AXIS_TRIGGER_RIGHT:
				# Separate thresholds prevent jitter near half travel from toggling sprint.
				if event.axis_value>=RT_PRESS: pad_run=true
				elif event.axis_value<=RT_RELEASE: pad_run=false
	else:
		var jump=event.pressed and not _pad_jump
		_pad_jump=event.pressed
		return jump
	return false

func _ready():
	Input.joy_connection_changed.connect(_pad_connection)
	get_window().focus_exited.connect(_release_for_switch)
	get_window().focus_entered.connect(_focus_entered,CONNECT_DEFERRED)

func _pad_connection(device:int,connected:bool):
	if device==pad_device and not connected: clear_pad()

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
	if not captured: clear_pad()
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
