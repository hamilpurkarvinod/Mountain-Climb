extends RefCounted

const HAZARDS := ["rockfall", "vent", "slag", "wash"]
const BRIDGES := ["bridge", "collapse", "wind"]

static func phase(tick: int, offset: int, period: int) -> float:
	return float(posmod(tick + offset, period)) / period

static func sample(feature: String, center: Vector3, right: Vector3, tick: int, offset: int) -> Dictionary:
	var progress := phase(tick, offset, 230 if feature in ["vent", "wash"] else 310)
	match feature:
		"rockfall", "slag":
			var sweep := sin(progress * TAU)
			return {"at": center + right * sweep * 2.7 + Vector3.UP * (0.45 + absf(sweep) * 0.24), "active": true}
		"vent":
			return {"at": center + Vector3.UP * 0.5, "active": progress > 0.43 and progress < 0.69}
		"wash":
			return {"at": center + right * (progress - 0.53) * 12.0 + Vector3.UP * 0.38, "active": progress > 0.35 and progress < 0.72}
	return {"at": center, "active": false}

static func surface(feature: String) -> Vector2:
	match feature:
		"ice": return Vector2(0.34, 0.94)
		"mud": return Vector2(0.62, 0.88)
		"ash": return Vector2(0.68, 0.93)
		"roots": return Vector2(0.81, 1.0)
	return Vector2.ONE
