extends RefCounted
var app
var dest
func shot(n):
	for i in 5: await app.get_tree().process_frame
	await RenderingServer.frame_post_draw
	print(n," viewport ",app.overlay.size," visible ",app.model.visible_ids.size()," render batches ",app.model.get_child_count())
	app.get_viewport().get_texture().get_image().save_png(dest+"/"+n+".png")

func run(scene,path):
	app=scene
	dest=path
	app.autosave.timeout.disconnect(app._backup)
	await shot("floor-plan")
	app.choose_mode(0)
	await shot("overview")
	app.select_object(5,true)
	await shot("selected")
	app.command("rotate")
	await shot("turned")
	app.begin_play(5)
	app.pointer.set_captured(false)
	await shot("turned-play")
	app.end_play()
	app.command("undo")
	app.autosave.stop()
	app.command("help")
	await shot("help")
	app.dispose(app.dialog)
	app.command("addfloor")
	await shot("floor")
	app.dispose(app.dialog)
	app.begin_play(5)
	app.pointer.set_captured(false)
	await shot("play")
	app.end_play()
	app.choose_mode(2)
	await shot("street")
	app.begin_play(5,Vector2(-60,55.9))
	app.pointer.set_captured(false)
	app.yaw=-PI*.5
	await shot("outside")
	app.end_play()
	app.choose_mode(1)
	await shot("inside")
	app.change_floor(0)
	app.overlay.elevation=.72
	app.overlay.scale_m=52.
	app.overlay.focus=Vector3(8.,0.,14.)
	app.redraw()
	await shot("platform")
	app.begin_play(app.plan.data.items.filter(func(o):return o.k=="platform")[0].id,Vector2(2.3,3.))
	app.pointer.set_captured(false)
	app.yaw=0.
	await shot("walk")
	app.end_play()
	app.change_floor(1)
	app.begin_play(-1,Vector2(8.46,19.5))
	app.pointer.set_captured(false)
	app.yaw=PI*.5
	await shot("gates")
	app.end_play()
	app.choose_mode(0)
	app.select_object(-1)
	app.begin_play()
	app.pointer.set_captured(false)
	await shot("board")
	app.end_play()
	app.select_object(12,true)
	app.command("top")
	await shot("top")
	app.set_tool("passage")
	await shot("drawing")
	app.command("panel")
	await shot("panels")
	app.command("panel")
	await selection_shots()
	app.choose_mode(0)
	app.overlay.reset_view(true)
	await wait(8)
	var samples=[]
	var t=Time.get_ticks_usec()
	for i in 100:
		app.overlay.yaw+=.004
		app.redraw()
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		samples.append((now-t)*.001)
		t=now
	samples.sort()
	print("Orbit ms p50=",samples[49]," p95=",samples[94]," peak=",samples[99]," draws=",app.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	await wait(5)
	print("idle render_target_update_mode ",app.viewport.render_target_update_mode)

func selection_shots():
	app.change_floor(1)
	app.command("select")
	var view=app.overlay
	view.focus=Vector3(2.4,5.4,0)
	view.yaw=1.28
	view.elevation=.99
	view.scale_m=31.
	view.refresh()
	await wait(6)
	var area=Rect2(view.screen(Vector2(2.4,0),5.4),Vector2.ZERO)
	for o in app.plan.data.items:
		if o.k!="pillar" or o.level!=1 or o.x>5. or absf(o.z)>10.: continue
		for pt in view.corners(o): area=area.expand(pt)
	area=area.grow(12)
	view._press(area.position,false,true)
	view._box_to(area.end)
	await shot("marquee")
	view._finish_box(area.end)
	await shot("group")
	var obj=app.plan.by_id[app.selected]
	var pos=view.screen(app.plan.center(obj),app.model.high(obj)+.09)
	view._press(pos,false)
	view._preview(pos+Vector2(49,37),false,false)
	await shot("group-drag")
	view.cancel()
	app.select_object(-1)

func wait(n):
	for i in n: await app.get_tree().process_frame
