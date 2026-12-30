extends "res://station/geometry.gd"
## Modular street furnishings, with shared meshes and independently numbered shop atlases.
## The street layout controls placement and visibility of the parent.

const MODELS := {
	"rack": preload("res://city/rack.glb"),
	"lamp": preload("res://city/lamp.glb"),
	"bike": preload("res://city/bike.glb"),
	"tower": preload("res://city/tower.glb"),
	"market": preload("res://city/market.glb")
}
const SIGNS := [
	preload("res://city/shops0.png"),
	preload("res://city/shops1.png"),
	preload("res://city/shops2.png")
]
const FINISH := {
	"wire":["858a8e",.38,.64], "iron":["454c4c",.36,.55],
	"shade":["479692",.24,.26], "plinth":["938e83",.71,.04],
	"mortar":["aea9a0",.77,.0], "rooftrim":["505960",.46,.41],
	"limestone":["cec1a9",.64,.04], "shopglass":["6792a3",.16,.22],
	"navy":["202d3e",.45,.22],
	"mulch":["4e4435",.93,.0], "canopy":["427269",.56,.08]
}
const BIKES := ["245642","243f5d","a73228","c48929","649e9b","302d2c"]
const STONE := ["d7d5cd","c6c6c7","d4cdbe"]
const PANEL := ["8591a0","80959a","746d64"]
static var _library: Dictionary = {}
static var _surfaces: Dictionary = {}
static var _crowns: Dictionary = {}

func build(kind: String) -> void:
	var seed_value := absi(hash(Vector2(root.position.x,root.position.z)))
	var variant := seed_value % 3
	if kind == "tree":
		_tree(variant)
		flush()
		return
	if kind=="market": seed_value=posmod(roundi(root.position.z/21.5)+int(root.position.x>8.),3)
	_add(kind, seed_value)
	if kind == "rack":
		# Front wheels enter the shelter first. Leave one or two spaces vacant.
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value + 643
		for slot in range(8):
			if slot == 2 + variant or (slot == 7 and variant == 1):
				continue
			var bike := _add("bike", rng.randi_range(0,5))
			bike.position = Vector3((slot-3.5)*.622, 0., rng.randf_range(-.095,.002))
			bike.rotation.y = PI + rng.randf_range(-.063,.063)
			bike.scale = Vector3.ONE * rng.randf_range(.916,1.014)

func _add(kind: String, variant: int) -> MeshInstance3D:
	if not _library.has(kind):
		var data: Node = MODELS[kind].instantiate()
		var source: MeshInstance3D = data if data is MeshInstance3D else data.find_children("*","MeshInstance3D")[0]
		_library[kind] = source.mesh
		data.free()
	var model := MeshInstance3D.new()
	model.name = kind
	model.mesh = _library[kind]
	if kind in ["bike","rack"]:
		model.visibility_range_end=48. if kind=="bike" else 73.
		model.visibility_range_end_margin=3.
	for i in model.mesh.get_surface_count():
		var key := model.mesh.surface_get_material(i).resource_name
		model.set_surface_override_material(i,m[key] if m.has(key) else _style(key,variant))
	root.add_child(model)
	return model

func _style(key: String, variant: int = 0) -> Material:
	var idx := 0
	if key == "frame":
		idx = variant % BIKES.size()
	elif key in ["ink","limestone","mortar"]:
		idx = variant % 6
	elif key in ["glow","render","facade"]:
		idx = variant % 3
	var label := key + str(idx)
	if _surfaces.has(label):
		return _surfaces[label]
	if key == "sprays":
		var leaf := ShaderMaterial.new()
		leaf.shader = preload("res://city/sprays.gdshader")
		leaf.set_shader_parameter("leaves",preload("res://city/leaves.jpg"))
		_surfaces[label] = leaf
		return leaf
	var mat := StandardMaterial3D.new()
	mat.resource_name = label
	match key:
		"ink","glow","insert":
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			mat.albedo_texture = SIGNS[idx] if key == "glow" else preload("res://city/windows.png")
			if key == "insert": mat.albedo_texture = preload("res://city/store.png")
			mat.roughness = .49 if key in ["glow","insert"] else .21
			mat.metallic = .025 if key == "glow" else .17
			mat.texture_repeat = false
			if key=="ink": mat.albedo_color=Color(["b3aca0","d5e6ec","f5eada","f7cbac","84c5b6","a8acbd"][idx])
		"bark":
			mat.albedo_texture = preload("res://city/bark.jpg")
			mat.normal_enabled = true
			mat.normal_texture = preload("res://city/bark_normal.png")
			mat.normal_scale = .85
			mat.roughness = .86
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3(1.6,.76,1.6)
		"frame":
			mat.albedo_color = Color(BIKES[idx])
			mat.metallic = .38
			mat.roughness = .27
		"render","facade":
			mat.albedo_color = Color(STONE[idx] if key == "render" else PANEL[idx])
			mat.roughness = .72
		_:
			var style: Array = FINISH[key]
			mat.albedo_color = Color(style[0])
			if key in ["limestone","mortar"]: mat.albedo_color*=Color(["dbbfa6","a5afb8","fafaf9","ac7460","597c77","656472"][idx])
			mat.roughness = style[1]
			mat.metallic = style[2]
			if key == "shade" or key == "shopglass":
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a = .21 if key == "shopglass" else .66
	_surfaces[label] = mat
	return mat

func _limb(a: Vector3, b: Vector3, r: float, taper: float) -> void:
	cyl((a+b)*.5,r,a.distance_to(b),_style("bark"),16 if r >= .12 else 9,Basis(Quaternion(Vector3.UP,a.direction_to(b))),taper)

func _tree(variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1541 + 337 * variant
	box(Vector3(0,.006,0),Vector3(1.235,.014,1.235),_style("mulch"))
	for d in [-1,1]:
		for yaw in [0., PI*.5]:
			var b := Basis(Vector3.UP,yaw)
			box(b*Vector3(.601*d,.018,0),Vector3(.054,.042,1.258),_style("iron"),b)
			for i in range(6):
				box(b*Vector3(.359*d,.013,(i-2.5)*.194),Vector3(.443,.019,.021),_style("iron"),b)
	var fork := Vector3(rng.randf_range(-.136,.14),1.78+variant*.09,.093)
	_limb(Vector3.ZERO,Vector3.UP*.342,.197,.64)
	var bend := fork*.53+Vector3(.049,.0,-.071)
	_limb(Vector3.UP*.31,bend,.143,.86)
	_limb(bend-Vector3.UP*.043,fork+Vector3.UP*.472,.131,.63)
	var foliage := SurfaceTool.new()
	var bake := not _crowns.has(variant)
	if bake:
		foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(9):
		var angle := 2.401*j
		var radial := Vector3(cos(angle),0,sin(angle))
		var base := fork+Vector3.UP*(-.133+.071*j)
		var tip := fork + radial * rng.randf_range(.88,1.67) + Vector3.UP * (1.40+.257*j)
		var knee := base.lerp(tip,.53) + radial.rotated(Vector3.UP,.679)*rng.randf_range(-.241,.117)
		_limb(base,knee,.066,.68)
		_limb(knee,tip,.049,.54)
		for k in range(5):
			var end := tip + radial.rotated(Vector3.UP,rng.randf_range(-1.54,1.54)) * rng.randf_range(.33,.97) + Vector3.UP*rng.randf_range(.52,1.195)
			_limb(tip,end,.034,.44)
			if bake:
				_sprays(foliage, end, j, k, variant)
	if bake:
		_crowns[variant] = foliage.commit()
	put(_crowns[variant],_style("sprays"),Vector3.ZERO)

func _sprays(st: SurfaceTool, at: Vector3, j: int, k: int, variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 104729 + variant*991 + j*113 + k*11
	for i in range(21):
		var n := Vector3(cos(i*2.41),rng.randf_range(-1.,1.),sin(i*2.41)).normalized()
		var centre := at + n * rng.randf_range(.26,.86)
		var u := Vector3.UP.cross(n).normalized().rotated(n,rng.randf_range(-1.42,1.42))
		var v := n.cross(u)
		var tone := rng.randf_range(.83,1.55)
		var span := rng.randf_range(.55,1.03)
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			st.set_normal((n+Vector3.UP*.75).normalized())
			st.set_color(Color(tone*.71,tone*.97,tone*.69))
			st.set_uv(uv)
			st.add_vertex(centre+(u*(uv.x-.5)+v*(uv.y-.5))*span)
