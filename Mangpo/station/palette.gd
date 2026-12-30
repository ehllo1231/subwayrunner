extends RefCounted

const GRAIN=preload("res://surfaces/grain.png")
const FINISH=preload("res://station/finish.gdshader")
const GLASS=preload("res://station/glass.gdshader")
const ROCK=preload("res://station/granite.gdshader")

func plain(rgb:String,rough:=.52,metal:=.0,emission:=.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(rgb)
	m.roughness=rough
	m.metallic=metal
	if emission>0:
		m.emission_enabled=true
		m.emission=Color(rgb)
		m.emission_energy_multiplier=emission
	return m

func print_mat(file:String,energy:=.0):
	var m=plain("ffffff",.42)
	m.albedo_texture=load("res://surfaces/"+file+".png")
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.texture_repeat=false
	if energy>0:
		m.emission_enabled=true
		m.emission=Color.BLACK
		m.emission_texture=m.albedo_texture
		m.metallic_specular=.0
		m.roughness=.78
		m.emission_energy_multiplier=energy
	return m

func shader(source:Shader,properties:Dictionary):
	var mat=ShaderMaterial.new()
	mat.shader=source
	mat.set_shader_parameter("grains",GRAIN)
	for k in properties:
		mat.set_shader_parameter(k,properties[k])
	return mat

func finish(rgb:String,rough:float,metal:float,brush:=.12):
	return shader(FINISH,{"tint":Color(rgb),"rough":rough,"metal":metal,"brush":brush})

func materials(mirror:Texture2D):
	var m={
		"paint":finish("e5e6e7",.22,.09),"steel":finish("c8c9cc",.26,.74,.94),
		"aluminium":finish("c7c9c9",.36,.41,.82),"rubber":plain("232325",.72),
		"dark":plain("38393d",.48,.23),"lamp":plain("fffdfa",.4,0.,4.5),
		"red":plain("be1e2a",.33,.06,.30),"blue":finish("adc6d8",.24,.12),
		"glass":shader(GLASS,{}),"yellow":finish("ffb52e",.61,.0),
		"gray":plain("83868a",.47,.09),"black":plain("141419",.6),
		"concrete":finish("444340",.89,.0,.51),"panel":finish("bbb9b5",.5,.06),
		"warm":plain("fff6eb",.3,0.,3.7),"slate":plain("59595e",.58,.07),
		"floor":shader(ROCK,{"mirror":mirror,"stone":preload("res://surfaces/terrazzo_tiles_Diffuse.jpg"),
		"orm":preload("res://surfaces/terrazzo_tiles_arm.jpg"),"normals":preload("res://surfaces/terrazzo_tiles_nor_gl.jpg")})
	}
	for s in [-1,1]: m["post"+str(s)]=print_mat("post"+str(s),.16)
	for n in range(5): m["way"+str(n)]=print_mat("way"+str(n),.56)
	return m

