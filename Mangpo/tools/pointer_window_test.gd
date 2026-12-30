extends SceneTree
## Run on an isolated Windows desktop with a real display driver, not --headless.
## godot --main-pack build/StationLab.exe --script <absolute path to this script> -- --pointer-test
## Repeat using build/Mangpo-Station.exe. Verify both the app state and native Godot mode.
var app
var failures=0

func _initialize():
	run.call_deferred()

func frames(n=4):
	for i in n: await process_frame

func verify(label,locked):
	var expected=Input.MOUSE_MODE_CAPTURED if locked else Input.MOUSE_MODE_VISIBLE
	var ok=app.pointer.captured==locked and Input.mouse_mode==expected
	print("PASS " if ok else "FAIL ",label," root focused=",root.has_focus()," logical=",app.pointer.captured," input=",Input.mouse_mode)
	if not ok: failures+=1

func button(index):
	var p=root.get_visible_rect().get_center()
	for press in [true,false]:
		var e=InputEventMouseButton.new()
		e.pressed=press
		e.button_index=index
		e.position=p
		e.global_position=p
		root.push_input(e,true)

func run():
	var editor=ProjectSettings.get_setting("application/run/main_scene").contains("editor.tscn")
	print("Testing ",ProjectSettings.get_setting("application/run/main_scene")," in ",DisplayServer.get_name())
	app=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	app.muted=true
	root.add_child(app)
	await frames(9)
	if editor:
		verify("editor initial",false)
		app.begin_play(5)
		await frames()
	verify("initial play",true)
	var other=Window.new()
	other.visible=false
	other.force_native=true
	other.title="StationLab test window"
	other.size=Vector2i(800,600)
	root.add_child(other)
	for i in 3:
		other.show()
		other.grab_focus()
		await frames(10)
		verify("switch window",false)
		if root.has_focus() or not other.has_focus(): failures+=1
		app.pointer.set_captured(true)
		verify("background capture refused",false)
		other.hide()
		root.grab_focus()
		await frames(9)
		verify("back without click",false)
		button(MOUSE_BUTTON_WHEEL_UP)
		button(MOUSE_BUTTON_RIGHT)
		verify("wheel or right click",false)
		button(MOUSE_BUTTON_LEFT)
		await frames(4)
		verify("left click",true)
	other.queue_free()
	app.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	verify("application focus out",false)
	app.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	verify("application focus in",false)
	button(MOUSE_BUTTON_LEFT)
	await frames(3)
	verify("resume after app switch",true)
	var escape=InputEventKey.new()
	escape.keycode=KEY_ESCAPE
	escape.pressed=true
	root.push_input(escape,true)
	await frames(6)
	verify("Escape",false)
	print("Failures ",failures)
	quit(int(failures>0))
