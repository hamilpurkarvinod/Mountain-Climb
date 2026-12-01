extends Control

var speed := 0
var boost_percent := 20
var boost_active := false

func readout(value: int, boost: float, active: bool) -> void:
	var percent := roundi(clampf(boost, 0.0, 1.0) * 100)
	if speed != value or boost_percent != percent or boost_active != active:
		speed = value
		boost_percent = percent
		boost_active = active
		queue_redraw()

func _draw() -> void:
	var outline := PackedVector2Array([Vector2(12,0),Vector2(size.x-12,0),Vector2(size.x,12),Vector2(size.x,size.y-12),Vector2(size.x-12,size.y),Vector2(12,size.y),Vector2(0,size.y-12),Vector2(0,12)])
	draw_colored_polygon(outline, Color("293654"))
	outline.append(outline[0])
	draw_polyline(outline, Color("fff4d7"), 2.0, true)
	var words := "%d km/h" % speed
	var font := get_theme_default_font()
	var text_width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	draw_string(font, Vector2((size.x - text_width) * 0.5, 27), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("fff4d7"))
	var boost_words := "BOOST %d%%" % boost_percent
	var boost_width := font.get_string_size(boost_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var boost_color := Color("ffc854") if boost_active else Color("68d9bc")
	draw_string(font, Vector2((size.x - boost_width) * 0.5, size.y - 16.0), boost_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, boost_color)
	draw_rect(Rect2(16.0, size.y - 11.0, size.x - 32.0, 4.0), Color("495674"))
	draw_rect(Rect2(16.0, size.y - 11.0, (size.x - 32.0) * boost_percent / 100.0, 4.0), boost_color)
