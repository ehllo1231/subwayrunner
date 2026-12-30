extends SceneTree
## Captures the actual F6 camera using Godot's fixed-clock Movie Maker.
func _initialize():
	run.call_deferred()
func run():
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.start_tour()
	scene.set_process(false)
	for frame in 24: await process_frame
	scene.set_process(true)
	while scene.tour!=null: await process_frame
	for frame in 36: await process_frame
	print("Tour end ",scene.cam.position)
	quit(0 if scene.cam.position.distance_to(Vector3(-2.24,1.62,-5.38))<.05 else 1)
