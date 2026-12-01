extends RefCounted

const NAMES := ["Low", "Medium", "High"]
const RESOLUTION := [0.68, 0.84, 1.0]
const DRAW_DISTANCE := [255.0, 375.0, 510.0]
const PARTICLES := [0, 12, 28]

static func choose(settings: Dictionary) -> int:
	if settings.has("quality"):
		return clampi(int(settings.quality), 0, 2)
	if settings.has("high"):
		return 2 if settings.high else 0
	if OS.has_feature("web") or OS.has_feature("mobile"):
		return 0
	return 2 if OS.get_processor_count() >= 8 else 1
