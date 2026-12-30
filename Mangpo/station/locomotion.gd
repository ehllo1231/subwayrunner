extends RefCounted
## Metres, radians, seconds. The walker tracks the eye at standing height.
## Never pass camera offsets or the airborne position back into floor selection.
const Walk = preload("res://station/walk.gd")
const WALK := 1.76
const RUN := 6.05
const Settings = preload("res://station/movement_settings.gd")
var tuning: Dictionary
var _gravity := 16.8
var _load_duration := .065
const MAX_STEP := 1. / 120.
signal footfall(pos:Vector3, left:bool, speed:float, impact:float)
signal takeoff(speed:float)

var anchor := Vector3.ZERO
var velocity := Vector3.ZERO
var speed := 0.
var phase := PI * .52
var stride := .775
var moving := 0.
var sprint := 0.
var running_input := false
var stairs := 0.
var lean := 0.
var air := 0.
var vy := 0.
var height := 0.
var dip := 0.
var airborne := false
var _time := 0.
var _press := 0.
var _load := 0.
var _slope_rate := 0.
var _flight_v := 0.
var _nod := 0.
var _impact := 0.
var _spring_v := 0.
var _sway := Vector3.ZERO
var _floor_lag := 0.
var _step_cooldown := 0.

func _init(eye:Vector3, settings=null):
	tuning = settings.values if settings!=null else Settings.new().values
	anchor = eye

func request_jump():
	if _load <= 0.: _press = tuning.buffer_ms*.001 if airborne else .01

func advance(walker, delta:float, input:Vector3, yaw:float, running:bool):
	running_input = running
	var basis := Basis(Vector3.UP, yaw)
	var axis := input.limit_length()
	var lateral := axis.x * axis.x
	var reverse := maxf(0., axis.z)
	var direction := basis * axis
	var pace:float = tuning.run * (1. - .23*lateral - .40*reverse) if running else tuning.walk * (1. - .105*lateral - .20*reverse)
	var dt := clampf(delta, 0., .15)
	var steps := maxi(1, ceili(dt / MAX_STEP))
	for i in steps:
		_tick(walker, dt / steps, direction, pace, basis)

func _tick(walker, dt:float, direction:Vector3, pace:float, basis:Basis):
	if dt <= 0.: return
	_time += dt
	_step_cooldown = maxf(0., _step_cooldown - dt)
	if _press > 0. and not airborne:
		_load_duration = maxf(.0001, tuning.load_ms*.001)
		_load = _load_duration
		_press = 0.
	_press = maxf(0., _press - dt)

	var incline := absf(stairs)
	var uphill := stairs > 0.
	var climb_cost := lerpf(.28, .49 if uphill else .42, (1. if running_input else 0.))
	var grade := lerpf(1., (1. - climb_cost)*tuning.stairs*.01, incline)
	var target := direction * pace * grade
	var previous := velocity
	if airborne:
		# Preserve takeoff momentum with limited steering, even on a quick mouse turn.
		if not direction.is_zero_approx():
			velocity = velocity.move_toward(target, tuning.steer * dt)
	else:
		var accel:float = tuning.run_accel if running_input else tuning.walk_accel
		if direction.is_zero_approx():
			accel = lerpf(15.8, 24.5, smoothstep(WALK, RUN, speed))*tuning.brake*.01
		elif direction.dot(velocity) < 0.:
			accel = 28.*tuning.brake*.01
		elif target.length_squared() < velocity.length_squared():
			accel = 16.6*tuning.brake*.01
		elif speed > tuning.walk:
			accel += 13. * (1. - velocity.normalized().dot(direction))
		velocity = velocity.move_toward(target, accel * dt)

	var before := anchor
	anchor = walker.move(before, velocity * dt)
	var displacement := anchor - before
	var rise := displacement.y
	displacement.y = 0.
	# Only cancel the blocked component. Preserve the other axis along a rail.
	if absf(displacement.x - velocity.x * dt) > .000025:
		velocity.x = 0.
		if direction.z == 0. and not airborne: velocity.z = move_toward(velocity.z, 0., 15.*dt)
	if absf(displacement.z - velocity.z * dt) > .000025:
		velocity.z = 0.
		if direction.x == 0. and not airborne: velocity.x = move_toward(velocity.x, 0., 15.*dt)
	speed = velocity.length()
	var distance := displacement.length()
	var slope := clampf(rise / maxf(.0001, distance) * 2., -1., 1.)
	stairs = lerpf(stairs, slope, 1. - exp(-14.*dt))
	_slope_rate = lerpf(_slope_rate, rise / dt, 1. - exp(-16.*dt))
	# Smooth the transition across the first and last tread without changing collision.
	_floor_lag = clampf((_floor_lag - rise) * exp(-21.*dt), -.078, .078)
	var dv := basis.inverse() * (velocity - previous) / dt
	var side := velocity.dot(basis.x)
	var forward := -velocity.dot(basis.z)
	lean = lerpf(lean, clampf(dv.x * .045 + side * .11, -1., 1.), 1. - exp(-9.*dt))
	_nod = lerpf(_nod, clampf(dv.z * .046, -1., 1.), 1. - exp(-11.*dt))
	moving = move_toward(moving, smoothstep(.05, minf(1.18, tuning.walk*.72*grade), speed), dt * (7. if speed > .5 else 5.))
	var ratio := smoothstep(.24, .98, speed / maxf(.001,pace * grade)) if running_input else 0.
	var exertion := smoothstep(0., .98, ratio)
	sprint = lerpf(sprint, exertion, 1. - exp(-8.*dt))

	# A damped compression and rebound is driven by vertical speed relative to the tread.
	_spring_v += (-328. * _impact - 25. * _spring_v) * dt
	_impact += _spring_v * dt
	if airborne:
		# Turn the leading leg toward its next plant during flight. A hard
		# phase reset at touchdown would suddenly swap both arms and knees.
		var contact_phase := roundf(phase/PI)*PI
		phase = fposmod(lerpf(phase, contact_phase, 1. - exp(-8.*dt)), TAU)
		height += (vy - .5 * _gravity * dt) * dt - rise
		vy -= _gravity * dt
		if height>.50 or (anchor.y<2. and anchor.x>3.15 and anchor.x<8.2):
			var limit:float=walker.jump_room(anchor)
			if height>limit:
				height=limit
				vy=minf(0.,vy)
		if height <= 0.:
			var force := clampf((_slope_rate - vy) / 6.25, .22, 1.)
			airborne = false
			height = 0.
			vy = 0.
			_spring_v = (3.55 * force + .67) * tuning.landing * .01
			_step_cooldown = .138
			phase = 0. if cos(phase) >= 0. else PI
			footfall.emit(anchor - Vector3.UP * Walk.EYE, phase == 0., speed, force)
	else:
		if _load > 0.:
			_load = maxf(0., _load - dt)
			if _load == 0.:
				airborne = true
				takeoff.emit(speed)
				_gravity = tuning.gravity
				vy = sqrt(2.*_gravity*tuning.height) + clampf(_slope_rate, -1.56, 1.16)
		# Advance only by distance the walker actually covered. No steps against a wall.
		var walk_length := clampf(.775 + .179*(tuning.walk-WALK), .53, 1.34)
		var run_length := clampf(1.68 + .145*(tuning.run-RUN), 1.16, 2.10)
		var normal := lerpf(walk_length,run_length,sprint)
		var tread := lerpf(.47, .855, sprint)
		var length_gain := lerpf(1.,tuning.stride*.01,sprint)
		stride = maxf(speed/5.15,lerpf(normal,tread,incline)*length_gain)
		var last := phase
		phase = fposmod(phase + PI * distance / stride, TAU)
		if (phase < last or (last < PI and phase >= PI)) and speed > .38 and _step_cooldown <= 0.:
			footfall.emit(anchor - Vector3.UP * Walk.EYE, phase < PI, speed, 0.)
			_step_cooldown = .092
	air = move_toward(air, 1. if airborne else 0., dt * (9. if airborne else 7.))
	# Keep the speed at touchdown until the airborne pose has faded out.
	# The simulation stops immediately, but the wrists and head follow through.
	if airborne: _flight_v = vy
	elif air<=0.: _flight_v = 0.
	var preload_dip := .051 * smoothstep(0., 1., 1. - _load/_load_duration) if _load > 0. else 0.
	dip = _impact + maxf(preload_dip, .05 * (1. - air) if airborne else 0.)
	var gait := moving * (1. - air)
	var vertical := (-cos(2.*phase - .40) + .16*sin(4.*phase)) * lerpf(.016, .027, sprint)
	var lateral := sin(phase - .28) * lerpf(.019, .028, sprint)
	var breath := .0032 * breathing()
	var sway := Vector3(lateral * gait + .023*lean, vertical*gait + breath, -.012*forward/RUN - .023*_nod)
	_sway = _sway.lerp(sway, 1. - exp(-35.*dt))

func breathing() -> float:
	# A shorter inhale followed by a longer relaxed exhale, shared with the chest.
	var a := 1.48*_time
	return (sin(a)+.105*sin(2.*a)) * (1.-moving) * (1.-air) * tuning.breath*.01

func camera_position(yaw:float, reduced:bool) -> Vector3:
	var eye := anchor + Vector3.UP * height
	if reduced: return eye
	return eye + (Basis(Vector3.UP, yaw) * _sway + Vector3.UP * (_floor_lag - dip)) * (tuning.shake*.01)

func camera_rotation(yaw:float, pitch:float, reduced:bool) -> Vector3:
	if reduced: return Vector3(pitch, yaw, 0.)
	var gait := moving * (1. - air)
	var nod := -.010*_nod - .14*dip + .0032*gait*sin(2.*phase-.82) + .0021*_flight_v*air
	var roll := -.024*lean + (.003 + .0035*sprint)*gait*sin(phase-.63)
	return Vector3(clampf(pitch+nod*tuning.shake*.01, -1.555, 1.555), yaw, roll*tuning.shake*.01)

func pose(yaw:float, pitch:float) -> Dictionary:
	return {
		"pos":anchor + Vector3.UP * (height - Walk.EYE), "ground_y":anchor.y - Walk.EYE,
		"yaw":yaw, "pitch":pitch, "local":Basis(Vector3.UP,yaw).inverse()*velocity,
		"breathing":breathing(), "arm_gain":tuning.arm*.01, "bracing":_nod,
		"velocity":velocity, "speed":speed, "phase":phase, "stride":stride, "moving":moving,
		"sprint":sprint, "stairs":stairs, "air":air, "vy":_flight_v, "dip":dip, "lean":lean
	}
