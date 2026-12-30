extends RefCounted
## Cab ends of the 351x34 set. The local datum is the saloon floor at the
## partition and +Z points towards the coupler. The underframe is car-centred.
const CAB := preload("res://train/cab.glb")
const BOGIE := preload("res://train/bogie.glb")
const UNDER := preload("res://train/under.glb")
const FRONT := preload("res://train/cab_front.png")
const REAR := preload("res://train/cab_rear.png")
const LED := preload("res://train/cab_led.png")
const PALETTE := {
	"body":["d1d3d3",.30,.45,.073], "rim":["c1c6ca",.26,.66,.066],
	"steel":["858d93",.38,.56,.081], "chrome":["f3f4f3",.13,.8,.061],
	"metal":["50565e",.49,.47,.075], "dark":["2a2e33",.63,.32,.058],
	"yellow":["ffcc10",.32,.13,.152], "blue":["144a9b",.26,.19,.13],
	"seal":["171a1e",.67,.02,.012], "graphite":["252c37",.26,.29,.069],
	"tint":["1f343e",.14,.36,.072], "shade":["14222a",.21,.3,.058],
	"interior":["e1dfda",.43,.09,.15], "privacy":["687981",.31,.29,.06],
	"alert":["da3c29",.28,.09,.16]
}
static var common:Dictionary = {}
static var lamps:Dictionary = {}

static func _finish(pool:Shader,key:String) -> ShaderMaterial:
	var data:Array = PALETTE[key]
	var finish := ShaderMaterial.new()
	finish.shader=pool
	finish.set_shader_parameter("grains", preload("res://surfaces/grain.png"))
	finish.set_shader_parameter("tint",Color(data[0]))
	finish.set_shader_parameter("rough",data[1])
	finish.set_shader_parameter("metal",data[2])
	finish.set_shader_parameter("fill",data[3])
	finish.set_shader_parameter("coated",1. if key in ["body","yellow","blue","graphite"] else 0.)
	return finish

static func _surface_shader() -> Shader:
	var finish := Shader.new()
	finish.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grains : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color;
uniform float rough;
uniform float metal;
uniform float coated;
uniform float fill;
varying vec3 p;
varying vec3 local_n;
void vertex() {
	p=VERTEX;
	local_n=NORMAL;
}
void fragment() {
	vec2 q=abs(local_n.y)>.73 ? p.xz : vec2((abs(local_n.x)>.68 ? p.z : p.x),p.y);
	vec3 grain=texture(grains,q*.68).rgb-.5;
	float wash=texture(grains,q*vec2(1.35,.27)).g-.5;
	float low=1.-smoothstep(-.87,.21,p.y);
	float soil=low*clamp(.17+.18*grain.b+.26*wash,.04,.39);
	vec3 paint=tint*COLOR.rgb*(1.+grain.g*.082+wash*.073);
	paint*=1.-vec3(.91,.96,1.)*soil;
	vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
	vec3 r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n));
	float a=pow(max(0.,1.-abs(r.y-.21+.09*r.x)),9.);
	float b=pow(max(0.,1.-abs(r.y-.33-.044*r.x+grain.b*.016)),26.);
	float grazing=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float ambient=.067*a+.079*b+.05*grazing;
	ALBEDO=paint;
	EMISSION=paint*(fill+ambient) + ambient*vec3(.048,.059,.071);
	METALLIC=metal;
	ROUGHNESS=clamp(rough+grain.g*.11+wash*.07+soil*.5,.15,.88);
	CLEARCOAT=.37*coated;
	CLEARCOAT_ROUGHNESS=.24;
}
"""
	return finish

static func _windscreen() -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 n = faceforward(NORMAL, -VIEW, NORMAL);
	vec3 r = normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n));
	float f = pow(1.-clamp(dot(n,VIEW),0.,1.), 3.);
	// The two thin ceiling returns shift across the bowed glass with the eye.
	float h = r.y + .098*r.x;
	float strip = (1.-smoothstep(.008,.022,abs(h-.326))) +
		.51*(1.-smoothstep(.001,.012,abs(h-.366)));
	float light = .15+.57*smoothstep(-.32,.76,r.x);
	float shade = smoothstep(.06,.99,UV.y);
	ALBEDO = mix(vec3(.017,.031,.045),vec3(.039,.075,.091),shade);
	EMISSION = vec3(.022,.038,.049)*(.24+shade+f)+vec3(.123,.147,.158)*light*strip;
	METALLIC = .22;
	ROUGHNESS = .147;
	SPECULAR = .48;
	ALPHA = clamp(.39 + .28*f + .22*strip, .34, .91);
}
"""
	finish.shader=shader
	return finish

static func _paint(tone:String, rough:float, metal:float, power:float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tone)
	m.roughness = rough
	m.metallic = metal
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if power>0.:
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=power
	return m

static func _ink(tex:Texture2D, energy:float, paper:bool) -> StandardMaterial3D:
	var m := _paint("ffffff", .38, 0., 0.)
	m.vertex_color_use_as_albedo=false
	m.albedo_texture=tex
	m.emission_enabled=true
	m.emission=Color.BLACK
	m.emission_texture=tex
	m.emission_energy_multiplier=energy
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.texture_repeat=false
	if paper:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=.42
	else:
		m.metallic_specular=.06
	return m

static func _materials():
	if not common.is_empty():
		return
	for key in PALETTE:
		var info:Array = PALETTE[key]
		common[key]=_paint(info[0],info[1],info[2],info[3])
	common.wind=_windscreen()
	common.led=_ink(LED,4.25,false)
	var surface := _surface_shader()
	for key in ["body","blue","yellow","graphite","rim","metal","steel"]:
		common[key]=_finish(surface,key)
	for front in [true,false]:
		var mats := common.duplicate()
		mats.plaque=_ink(FRONT if front else REAR,.19,true)
		mats.head=_paint("fff3d2",.17,.11,4.6) if front else _paint("88949a",.2,.53,.05)
		mats.filament=_paint("fffceb",.19,.05,9.6) if front else _paint("bec4c7",.19,.56,.09)
		mats.tail=_paint("76161e",.23,.12,.09) if front else _paint("ff2615",.18,.05,5.4)
		lamps[front]=mats

static func _mount(parent:Node3D, asset:PackedScene, mats:Dictionary, at:float, radius:float):
	var node := asset.instantiate() as Node3D
	node.position.z=at
	parent.add_child(node)
	var parts := node.find_children("*","MeshInstance3D",true,false)
	if node is MeshInstance3D:
		parts.append(node)
	for item:MeshInstance3D in parts:
		item.layers=4
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		if radius>0.:
			item.visibility_range_end=radius
			item.visibility_range_end_margin=5.
		for i in item.mesh.get_surface_count():
			var key := item.mesh.surface_get_material(i).resource_name
			item.set_surface_override_material(i,mats[key])

func cab(parent:Node3D, front:bool):
	_materials()
	_mount(parent,CAB,lamps[front],0.,0.)
	# Light returning from the platform end only acts on the running stock.
	var spill := OmniLight3D.new()
	spill.name="PortalReturn"
	spill.position=Vector3(-1.27,2.79,3.39)
	spill.light_color=Color("e8f1ff")
	spill.light_energy=.92
	spill.light_specular=.61
	spill.omni_range=5.62
	spill.omni_attenuation=.84
	spill.light_cull_mask=4
	parent.add_child(spill)
	for side in [-1.,1.]:
		if front:
			var lamp := SpotLight3D.new()
			lamp.name="HeadlightL" if side<0 else "HeadlightR"
			lamp.position=Vector3(side*.931,.51,1.692)
			lamp.rotation=Vector3(-.109,PI+.051*side,0.)
			lamp.light_color=Color("fff0d5")
			lamp.light_energy=3.8
			lamp.spot_range=19.
			lamp.spot_angle=27.
			lamp.spot_attenuation=1.44
			lamp.spot_angle_attenuation=1.23
			lamp.light_cull_mask=1|2|4|8|16|64
			parent.add_child(lamp)
		var halo := OmniLight3D.new()
		halo.name="LensBounceL" if side<0 else "LensBounceR"
		halo.position=Vector3(side*(.96 if front else 1.06),.51 if front else .697,1.693)
		halo.light_color=Color("fff0dc") if front else Color("ff3021")
		halo.light_energy=.093 if front else .052
		halo.omni_range=.643
		halo.light_cull_mask=1|2|4|8|16|64
		parent.add_child(halo)

func gear(parent:Node3D):
	_materials()
	_mount(parent,UNDER,common,0.,53.)
	for z in [-6.50,6.50]:
		_mount(parent,BOGIE,common,z,67.)
