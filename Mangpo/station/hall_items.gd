extends RefCounted
## Public concourse modules, origin at the centre of the footprint, +Z towards the user.
## Keep serial labels on a separate UV sheet so all gates can share one GLB.
const MODELS := {
	"gate": preload("res://hall/gate.glb"),
	"library": preload("res://hall/library.glb"),
	"booth": preload("res://hall/booth.glb"),
	"ticket": preload("res://hall/ticket.glb"),
	"lockers": preload("res://hall/lockers.glb"),
	"fire": preload("res://hall/fire.glb"),
	"ad": preload("res://hall/ad.glb"),
	"shop": preload("res://hall/shop.glb"),
	"toilet": preload("res://hall/toilet.glb")
}
const ART := preload("res://hall/artwork.png")
const IDS := preload("res://hall/serial.png")
const STYLES := {
	"cell": ["404557", .39, .46],
	"cobalt": ["435fba", .30, .04],
	"navy": ["1a335e", .34, .11],
	"green_led": ["48f99c", .28, .09],
	"ruby": ["f21f23", .19, .14],
	"pane": ["96b8c1", .16, .20]
}
static var _meshes: Dictionary = {}
static var _mat: Dictionary = {}
var _count := 100

func gate(parent: Node3D, m: Dictionary, number: int = 0, bank_size: int = 6) -> MeshInstance3D:
	_count += 1
	# A left-pointing arrow only works when that side has a neighbouring gate.
	# Instances are laid out in increasing Z. Positive yaw makes the front-left
	# direction point along that order. At the back the order is reversed.
	var slot := posmod(_count - 101, bank_size)
	var front_left_is_next := parent.basis.z.x >= 0.
	var closed_front := slot == (bank_size - 1 if front_left_is_next else 0)
	var closed_back := slot == (0 if front_left_is_next else bank_size - 1)
	var finishes := m.duplicate()
	finishes["go_front"] = m.black if closed_front else _finish("glow", 0)
	finishes["go_back"] = m.black if closed_back else _finish("glow", 0)
	finishes["led_front"] = m.dark if closed_front else _finish("green_led", 0)
	finishes["led_back"] = m.dark if closed_back else _finish("green_led", 0)
	return _place(parent, finishes, "gate", number if number > 0 else _count)

func library(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _place(parent, m, "library")

func booth(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _place(parent, m, "booth")

func ticket(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _place(parent, m, "ticket")

func lockers(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _place(parent, m, "lockers")

func fire(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _place(parent, m, "fire")

func ad(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _place(parent, m, "ad")

func shop(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _place(parent, m, "shop")

func toilet(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _place(parent, m, "toilet")

func _finish(key: String, serial: int) -> StandardMaterial3D:
	var id := key + str(serial) if key == "serial" else key
	if _mat.has(id):
		return _mat[id]
	var mat := StandardMaterial3D.new()
	mat.resource_name = id
	if key in ["serial", "ink", "glow"]:
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.texture_repeat = false
		mat.albedo_texture = IDS if key == "serial" else ART
		mat.roughness = .43
		if key == "glow":
			mat.emission_enabled = true
			mat.emission = Color.BLACK
			mat.emission_texture = ART
			mat.emission_energy_multiplier = 1.46
			mat.metallic_specular = .07
			mat.albedo_color = Color(.55, .55, .55)
		elif key == "serial":
			var i := posmod(serial - 1, 64) if serial < 101 else posmod(serial - 101, 64)
			mat.uv1_scale = Vector3(.122, .122, 1.)
			mat.uv1_offset = Vector3((i % 8) * .125 + .0015, floori(i / 8.0) * .125 + .0015, 0.)
	else:
		var style: Array = STYLES[key]
		mat.albedo_color = Color(style[0])
		mat.roughness = style[1]
		mat.metallic = style[2]
		if key == "pane":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = .125
		elif key == "green_led" or key == "ruby":
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 1.12
	_mat[id] = mat
	return mat

func _place(parent: Node3D, m: Dictionary, part: String, number: int = 0) -> MeshInstance3D:
	if not _meshes.has(part):
		var tree: Node = MODELS[part].instantiate()
		var source: MeshInstance3D = tree if tree is MeshInstance3D else tree.find_children("*", "MeshInstance3D")[0]
		_meshes[part] = source.mesh
		tree.free()
	var item := MeshInstance3D.new()
	item.name = part
	item.mesh = _meshes[part]
	for i in item.mesh.get_surface_count():
		var key := item.mesh.surface_get_material(i).resource_name
		item.set_surface_override_material(i, m[key] if m.has(key) else _finish(key, number))
	parent.add_child(item)
	return item
