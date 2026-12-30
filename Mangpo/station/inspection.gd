extends RefCounted
const RAIL=[
	["entry",Vector3(1.13,1.62,1.34),Vector3(4.2,1.31,2.51),55.],
	["platform",Vector3(2.08,1.62,8.41),Vector3(4.73,1.32,.74),62.],
	["threshold",Vector3(3.61,1.61,2.435),Vector3(7.4,1.265,2.555),69.],
	["sill",Vector3(3.93,1.615,2.64),Vector3(4.65,.1,2.46),65.],
	["saloon",Vector3(6.02,1.62,15.9),Vector3(6.02,1.36,-3.2),67.],
	["seating",Vector3(5.49,1.58,11.82),Vector3(7.21,1.08,9.6),69.],
	["window",Vector3(6.85,1.55,12.2),Vector3(4.55,1.3,11.95),63.],
	["gangway",Vector3(6.13,1.6,2.53),Vector3(6.02,1.37,-1.5),68.],
	["divider",Vector3(6.12,1.61,-55.2),Vector3(6.02,1.35,-57.97),71.],
	["nose",Vector3(4.96,1.13,-63.4),Vector3(6.,.83,-59.4),52.],
	["tail",Vector3(6.52,.79,63.69),Vector3(6.,.81,59.4),54.],
	["side",Vector3(8.18,1.22,-58.08),Vector3(7.46,1.28,-56.79),76.]
]
const CITY=[
	["crossing",Vector3(36.,36.,87.),Vector3(-5.,10.8,46.),57.],
	["corner",Vector3(-25.8,12.42,55.9),Vector3(1.,11.8,43.),70.],
	["north",Vector3(-57.3,12.42,54.2),Vector3(-34.,12.6,53.7),64.],
	["five_in",Vector3(-55.1,12.42,55.9),Vector3(-43.25,8.15,55.9),64.],
	["landing5",Vector3(-43.99,8.22,55.85),Vector3(-29.,8.,56.1),63.],
	["passage",Vector3(-38.3,8.22,55.9),Vector3(-31.31,7.94,55.5),69.]
]
func run(scene,path):
	DirAccess.make_dir_recursive_absolute(path)
	var list=(CITY+scene.VIEWS.slice(16,24)) if "map" in path.get_file() else RAIL
	if "release" in path.get_file(): list=RAIL+CITY+scene.VIEWS.slice(16,24)
	for point in list:
		scene.cam.position=point[1]
		scene.cam.look_at(point[2])
		scene.cam.fov=point[3]
		scene.sync_mirror()
		await scene.shot(path.path_join(point[0]+".png"),13 if point==list.front() else 4)
	scene.get_tree().quit()
