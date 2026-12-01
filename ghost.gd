extends RefCounted

const INTERVAL := 6
var frames: Array = []

func capture(tick: int, pose: Transform3D) -> void:
	if tick % INTERVAL != 0:
		return
	var p := pose.origin
	var q := pose.basis.get_rotation_quaternion()
	frames.append([p.x, p.y, p.z, q.x, q.y, q.z, q.w])

static func pose_at(recording: Array, tick: int) -> Transform3D:
	var frame := float(tick) / INTERVAL
	var first := mini(int(frame), recording.size() - 1)
	var last := mini(first + 1, recording.size() - 1)
	var a: Array = recording[first]
	var b: Array = recording[last]
	var fraction := fmod(frame, 1.0)
	var qa := Quaternion(a[3], a[4], a[5], a[6]).normalized()
	var qb := Quaternion(b[3], b[4], b[5], b[6]).normalized()
	var p := Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), fraction)
	return Transform3D(Basis(qa.slerp(qb, fraction)), p)
