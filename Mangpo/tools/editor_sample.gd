extends SceneTree
const Plan=preload("res://editor/plan.gd")
const Connections=preload("res://editor/connections.gd")
const Layout=preload("res://editor/layout.gd")
func _initialize():
	var p=Plan.new()
	var exit=p.by_id[5]
	var before=exit.duplicate()
	exit.a=0.0
	Plan.shift(exit,Plan.anchor(before,-1)+Plan.axis(exit)*exit.l*.5)
	Connections.link(p,exit,before)
	p.data.title="망포역 · 5번 출구 회전"
	var file="res://build/Mangpo-Exit5.station"
	if FileAccess.file_exists(file):
		push_error("Sample already exists, keeping existing file")
		quit(1)
		return
	var err=p.store(file)
	if err!="": push_error(err); quit(1); return
	var doc=Plan.load_file(file)
	var saved=Plan.new(false)
	saved.data=doc
	saved.index()
	var course=Layout.new(saved,true)
	var eye=Vector3(-30.2,8.22,52.5)
	for point in [Vector3(-30.2,8.22,54.55),Vector3(-43.3,8.22,54.55),Vector3(-43.3,12.42,69.55),Vector3(-46.5,12.42,69.55),Vector3(-46.5,12.42,57.0),Vector3(-57.,12.42,57.)]:
		eye=course.move(eye,point-eye)
		print("sample ",eye," goal ",point)
		if eye.distance_to(point)>.03:
			push_error("Edited route blocked")
			quit(1)
			return
	print("saved ",doc.title," connections ",course.warnings)
	quit(0)
