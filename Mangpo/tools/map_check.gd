extends SceneTree
# Load a saved map read-only and report the same endpoint checks as StationLab.
const P=preload("res://editor/plan.gd")
const Links=preload("res://editor/connections.gd")
const L=preload("res://editor/layout.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:
		printerr("Pass a .station file after --")
		quit(1)
		return
	var doc=P.load_file(args[0])
	if doc is String:
		printerr(doc)
		quit(1)
		return
	var p=P.new(false)
	p.data=doc
	p.index()
	var repaired=Links.repair_docks(p)
	var layout=L.new(p,true)
	var pose=layout.start_pose()
	print(p.data.title," / ",p.data.items.size()," items / spawn ",pose.eye," / repaired docks ",repaired," / warnings ",layout.warnings.size())
	for issue in layout.warnings:
		var o=p.by_id[issue[0]]
		print(o.n,"  ",issue[1],"  bottom ",P.anchor(o,-1)," / ",p.y(o)," m   top ",P.anchor(o,1)," / ",p.top(o)," m")
	quit(0 if pose.eye.is_finite() else 1)
