extends RefCounted
## A 4.95 metre screen-door bay. The platform is in local -X and the track in +X.
## Install wall graphics in a single opaque surface so each label can be read at
## close range without many transparent draw calls or alpha sorting errors.
const OPENED = preload("res://psd/opened.glb")
const PANEL = preload("res://psd/panel.glb")
const PRINT = preload("res://psd/labels.png")
const DISPLAY = preload("res://psd/led.png")
const FRONT := Vector3.LEFT
const ATLAS := Vector2(3072, 2048)

static var _labels: StandardMaterial3D
static var _led: StandardMaterial3D
static var _stripe: StandardMaterial3D
static var _graphics := {}

func _materials() -> void:
	if _labels:
		return
	_labels = StandardMaterial3D.new()
	_labels.albedo_texture = PRINT
	_labels.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_labels.alpha_scissor_threshold = .4
	_labels.roughness = 0.48
	_labels.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_led = StandardMaterial3D.new()
	_led.albedo_texture = DISPLAY
	_led.emission_enabled = true
	_led.emission_texture = DISPLAY
	_led.emission = Color.BLACK
	_led.emission_energy_multiplier = 1.15
	_led.roughness = 0.31
	_stripe = StandardMaterial3D.new()
	_stripe.albedo_color = Color("#f4ae22")
	_stripe.roughness = 0.32

## The train direction (up) and platform side (mirror) vary independently.
## The 3 and 4 sides of the up island both point towards Yeongtong.
func build(parent: Node3D, m: Dictionary, number: String, up: bool, variant: int, mirror: bool = false, opened:=false) -> void:
	_materials()
	var module: Node3D = (OPENED if opened else PANEL).instantiate()
	if variant % 2:
		module.scale.z = -1.0
	parent.add_child(module)
	var body := module as MeshInstance3D
	if body == null:
		body = module.find_children("*", "MeshInstance3D")[0]
	for index in body.mesh.get_surface_count():
		var key := body.mesh.surface_get_material(index).resource_name
		body.set_surface_override_material(index, _stripe if key == "stripe" else m[key])
	var side: int = -1 if mirror else 1
	body.layers=4 if side>0 else 8
	for i in body.mesh.get_surface_count():
		if body.mesh.surface_get_material(i).resource_name!="glass": continue
		var film=MeshInstance3D.new()
		var pane=ArrayMesh.new()
		pane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,body.mesh.surface_get_arrays(i))
		film.mesh=pane
		film.layers=16
		film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		film.material_override=m["mirror"+str(side)]
		body.add_child(film)
	var key_id := "%s_%d_%d_%d" % [number, int(up), variant, int(mirror)] + str(opened)
	if not _graphics.has(key_id):
		_graphics[key_id] = _print_mesh(number, up, variant, mirror, opened)
	var print_layer := MeshInstance3D.new()
	print_layer.layers=body.layers
	print_layer.name = "SafetyPrint"
	print_layer.mesh = _graphics[key_id]
	print_layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(print_layer)


func _print_mesh(number: String, up: bool, variant: int, mirror: bool, opened:bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_labels)
	# Main sill labels and a matching pair of warning stickers.
	for side in [-1, 1]:
		if opened:
			_patch(st, .017, 1.585, 1.167*side, .062, .039, Rect2(2450, 600, 260, 160))
			continue
		_patch(st, .089, 1.47, .161*side, .09, .144, Rect2(2450, 10, 300, 540))
		_patch(st, .089, 1.21, .484*side, .449, .087, Rect2(19, 1068, 742, 132))
		_patch(st, .089, 1.21, .15*side, .099, .099, Rect2(822 if side < 0 else 1022, 1057, 166, 166))
		if variant == 2:
			_patch(st, .089, 1.455, .404*side, .145, .145, Rect2(2810, 10, 220, 220))
		_patch(st, .089, 1.076, .141*side, .133, .065, Rect2(1340, 920, 190, 135))
		for i in number.length():
			var n := '0123456789-'.find(number[i])
			if n >= 0:
				var pos: float = .141*side + (i - (number.length()-1)*.5)*.032
				_patch(st, .087, 1.076, pos, .032, .05, Rect2(15+116*n, 900, 90, 116))
		_patch(st, .017, 1.585, 1.167*side, .062, .039, Rect2(2450, 600, 260, 160))
	# V53 and V60 show four narrow escape leaves alternating with two full panes.
	var wide := 1 if variant % 2 == 0 else -1
	for center in [1.404, 2.118]:
		_patch(st, .079, .971, -center*wide, .53, .046, Rect2(1640, 1280, 1100, 86))
	_patch(st, .079, .971, 1.761*wide, .642, .05, Rect2(1640, 1280, 1100, 86))
	if variant in [0, 2]:
		_patch(st, .017, .855, 1.761*wide, 1.246, .1, Rect2(10, 720, 1560, 140))
		_patch(st, .017, 1.564, 1.761*wide, .496, .723, Rect2(1640, 10, 768, 1120))
	if variant == 1:
		_patch(st, .017, .55, 1.761*wide, .25, .25, Rect2(2450, 810, 340, 340))
	if variant in [0, 3] and not opened:
		_patch(st, .089, 1.726, .163, .156, .247, Rect2(1650, 1380, 404, 640))
	if opened:
		_patch(st, -.019, 2.487, -.925, .201, .108, Rect2(1340, 920, 190, 135))
		for i in number.length():
			var digit := '0123456789-'.find(number[i])
			_patch(st, -.021, 2.487, -.925 + (i - (number.length()-1)*.5)*.048, .048, .075, Rect2(15+116*digit,900,90,116))
	if variant % 2 == 0:
		var route_y := (1250 if mirror else 10) + (0 if up else 350)
		_patch(st, -.018, 2.504, 0, 1.12, .224, Rect2(10, route_y, 1600, 320))
	st.index()
	var mesh := st.commit()
	if variant % 2 == 1:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(_led)
		var led_row := int(mirror)*2 + int(not up)
		_patch(st, -.018, 2.486, 0, .555, .139, Rect2(0, led_row*256, 1024, 256), Vector2(1024, 1024))
		st.index()
		st.commit(mesh)
	return mesh


func _patch(st: SurfaceTool, x: float, y: float, z: float, width: float, height: float, pixels: Rect2, atlas_size: Vector2 = ATLAS) -> void:
	for uv in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
		st.set_normal(FRONT)
		st.set_uv((pixels.position + pixels.size * uv) / atlas_size)
		st.add_vertex(Vector3(x, y+height*(0.5-uv.y), z+width*(uv.x-0.5)))

