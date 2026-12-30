extends SceneTree
## Fixed eye positions for the edited Mangpo fixture and the two project renderers.
const VIEWS={
	"platform":[Vector3(2.12,1.62,8.03),Vector3(2.39,1.39,-3.42)],
	"stairs":[Vector3(.8,6.96,25.62),Vector3(.8,7.20,29.70)],
	"gate":[Vector3(2.05,7.02,19.5),Vector3(10.,7.42,19.5)],
	"reverse_gate":[Vector3(14.87,7.02,19.5),Vector3(7.,7.42,19.5)],
	"side":[Vector3(8.46,7.02,32.55),Vector3(17.,7.02,32.55)],
	"four_five":[Vector3(-30.2,8.22,52.5),Vector3(-31.4,8.22,62.)],
	"west":[Vector3(8.46,7.02,23.5),Vector3(8.46,7.02,36.)],
	"east":[Vector3(8.46,7.02,-23.5),Vector3(8.46,7.02,-36.)],
	"central":[Vector3(8.46,7.02,4.2),Vector3(8.46,7.02,23.)],
	"passage":[Vector3(8.46,8.22,41.),Vector3(8.46,8.22,52.5)],
	"junction":[Vector3(-19.5,8.22,52.5),Vector3(-31.31,8.22,52.5)],
	"split":[Vector3(-30.2,8.22,39.5),Vector3(-30.2,8.22,27.)],
	"exit":[Vector3(-28.4,7.02,-60.),Vector3(-27.9,7.02,-69.3)],
	"street":[Vector3(-56.3,12.42,55.9),Vector3(-66.,12.42,51.)],
	"outside":[Vector3(-30.2,12.42,-91.),Vector3(-37.,12.42,-71.)]
}
func _initialize():
	run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2: quit(1); return
	var dest=args[1]
	DirAccess.make_dir_recursive_absolute(dest)
	var app=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	app.muted=true
	root.add_child(app)
	for i in 5: await process_frame
	var cam
	if app.has_method("begin_play"):
		app.autosave.stop()
		if not app.load_map(args[0]): quit(1); return
		app.begin_play()
		app.help_strip.hide()
		app.runner.hide()
		cam=app.camera
	else:
		app.maps.remember_path=false
		if not app.maps.open_map(args[0]): quit(1); return
		app.maps.toast.hide()
		app.body.hide()
		cam=app.cam
	app.pointer.set_captured(false)
	app.set_process(false)
	for label in VIEWS:
		cam.position=VIEWS[label][0]
		cam.look_at(VIEWS[label][1])
		cam.fov=68.
		for i in 5: await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		if frame.save_png(dest.path_join(label+".png"))!=OK: quit(1); return
		print(label," ",frame.get_size()," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
