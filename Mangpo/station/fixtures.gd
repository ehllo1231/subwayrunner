extends RefCounted
## Reusable station furniture. Each GLB is one mesh grouped by material.
## The parent supplies the local station origin and orientation.

const MODELS := {
	"security": preload("res://fixtures/security.glb"),
	"escape": preload("res://fixtures/escape.glb"),
	"cleaner": preload("res://fixtures/cleaner.glb"),
	"bin": preload("res://fixtures/bin.glb"),
	"bench": preload("res://fixtures/bench.glb"),
	"board": preload("res://fixtures/board.glb"),
	"display": preload("res://fixtures/display.glb"),
	"cctv": preload("res://fixtures/cctv.glb"),
	"speaker": preload("res://fixtures/speaker.glb")
}
const INK := {
	"egress": preload("res://fixtures/egress.png"),
	"reverse": preload("res://fixtures/reverse.png"),
	"outlet": preload("res://fixtures/outlet.png"),
	"filter": preload("res://fixtures/filter.png"),
	"airlabel": preload("res://fixtures/airlabel.png"),
	"route": preload("res://fixtures/route.png"),
	"header": preload("res://fixtures/header.png"),
	"grille": preload("res://fixtures/grille.png"),
	"up": preload("res://fixtures/up.png"),
	"down": preload("res://fixtures/down.png")
}
const FINISH := {
	"oat": ["ba906b", .70, .00],
	"paper": ["ded8c8", .70, .00],
	"airled": ["f93338", .39, .08],
	"liner": ["bfc7c8", .22, .10],
	"porcelain": ["dfdfd8", .36, .05],
	"graphite": ["27282a", .35, .36],
	"lens": ["0d1621", .095, .37],
	"ready": ["56bf88", .33, .06]
}
static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}

func bench(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _install(parent, m, "bench")

func board(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _install(parent, m, "board")

func display(parent: Node3D, m: Dictionary, up: bool = true) -> MeshInstance3D:
	return _install(parent, m, "display", up)

func cctv(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _install(parent, m, "cctv")

func speaker(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _install(parent, m, "speaker")

func security(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _install(parent, m, "security")

func escape(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _install(parent, m, "escape")

func cleaner(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _install(parent, m, "cleaner")

func bin(parent: Node3D, m: Dictionary) -> MeshInstance3D:
	return _install(parent, m, "bin")

func _finish(key: String) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.resource_name = key
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.texture_repeat = false
	if key == "wood":
		mat.albedo_texture = preload("res://fixtures/wood.jpg")
		mat.normal_enabled = true
		mat.normal_texture = preload("res://fixtures/wood_normal.png")
		mat.normal_scale = .54
		mat.roughness_texture = preload("res://fixtures/wood_rough.png")
		mat.clearcoat_enabled = true
		mat.clearcoat = .28
		mat.clearcoat_roughness = .31
	elif INK.has(key):
		mat.albedo_texture = INK[key]
		mat.roughness = .38
		if key in ["up", "down", "egress", "reverse"]:
			mat.roughness = .23
			mat.emission_enabled = true
			mat.emission = Color.BLACK
			mat.metallic_specular = .03
			mat.emission_texture = mat.albedo_texture
			mat.emission_energy_multiplier = 1.3 if key in ["egress", "reverse"] else 1.05
			mat.albedo_color = Color(.29,.29,.29)
	else:
		var values: Array = FINISH[key]
		mat.albedo_color = Color(values[0])
		mat.roughness = values[1]
		mat.metallic = values[2]
		if key == "liner":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.albedo_color.a = .24
		if key in ["ready", "airled"]:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
	_materials[key] = mat
	return mat

func _install(parent: Node3D, m: Dictionary, part: String, up: bool = true) -> MeshInstance3D:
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
		if key == "lcd":
			key = "up" if up else "down"
		item.set_surface_override_material(i, m[key] if m.has(key) else _finish(key))
	parent.add_child(item)
	return item
