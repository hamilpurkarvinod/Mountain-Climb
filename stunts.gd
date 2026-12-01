extends RefCounted

const CHAIN_TICKS := 360
const LANDING_TICKS := 7
const BOOST_DRAIN := 0.43
var score := 0
var chain := 0
var best_chain := 0
var charge := 0.20
var boosting := false
var chain_until := 0
var airtime := 0
var settlement := 0
var air_distance := 0.0
var rotation := 0.0
var drift_ticks := 0
var drift_distance := 0.0
var previous := Basis.IDENTITY

func reset_attempt(pose: Basis) -> void:
	airtime = 0
	settlement = 0
	air_distance = 0.0
	rotation = 0.0
	drift_ticks = 0
	drift_distance = 0.0
	previous = pose.orthonormalized()

func recover(pose: Basis) -> void:
	reset_attempt(pose)
	chain = 0
	chain_until = 0
	charge *= 0.5
	boosting = false

func step(tick: int, wheel_contacts: int, pose: Basis, velocity: Vector3, boost_held: bool, braking: bool, delta: float) -> String:
	if tick >= chain_until:
		chain = 0
	var speed := Vector2(velocity.x, velocity.z).length()
	var airborne := wheel_contacts == 0
	var forward_speed := velocity.dot(-pose.z)
	boosting = boost_held and not braking and not airborne and pose.y.y > 0.50 and forward_speed >= -0.5 and charge > 0.0
	if boosting:
		charge = maxf(0.0, charge - BOOST_DRAIN * delta)
	var message := ""
	if airborne:
		if settlement > 0:
			settlement = 0
		airtime += 1
		air_distance += speed * delta
		var pitch_delta := previous.z.slide(previous.x).signed_angle_to(pose.z.slide(previous.x), previous.x)
		rotation += clampf(pitch_delta, -0.35, 0.35)
		drift_ticks = 0
		drift_distance = 0.0
	elif airtime > 0:
		if pose.y.y < 0.54:
			reset_attempt(pose)
			chain = 0
		elif wheel_contacts >= 2:
			settlement += 1
			if settlement >= LANDING_TICKS:
				if airtime >= 16 and air_distance >= 1.75 and speed >= 2.0:
					var flips := int((absf(rotation) + 0.46) / TAU)
					message = award("Flip landing" if flips > 0 else "Clean landing", airtime * 2 + mini(flips, 3) * 110, 0.17 + airtime * 0.003, tick)
				reset_attempt(pose)
		else:
			settlement = 0
	elif wheel_contacts >= 2 and speed >= 4.4 and forward_speed > speed * 0.55 and absf(velocity.dot(pose.x)) >= 1.8 and pose.y.y > 0.60:
		drift_ticks += 1
		drift_distance += speed * delta
	else:
		if drift_ticks >= 29 and drift_distance >= 3.0 and wheel_contacts >= 2 and speed >= 3.3 and pose.y.y > 0.68:
			message = award("Controlled drift", mini(drift_ticks, 120) * 2, 0.16, tick)
		drift_ticks = 0
		drift_distance = 0.0
	previous = pose.orthonormalized()
	return message

func award(label: String, points: int, energy: float, tick: int) -> String:
	chain = mini(chain + 1, 4)
	best_chain = maxi(best_chain, chain)
	chain_until = tick + CHAIN_TICKS
	var earned := points * chain
	score += earned
	charge = minf(charge + energy, 1.0)
	return "%s  +%d  /  x%d" % [label, earned, chain]

static func bonus_coins(points: int) -> int:
	return clampi(floori(points / 120.0), 0, 10)
