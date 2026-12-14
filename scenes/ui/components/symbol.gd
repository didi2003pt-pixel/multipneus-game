extends Control

# Line icons share a 24-unit grid so labels and buttons scale together.
const LINES := {
	"play": [[7,4,20,12,7,20,7,4]],
	"pause": [[8,5,8,19],[16,5,16,19]],
	"plus": [[12,4,12,20],[4,12,20,12]],
	"arrow": [[3,12,21,12],[14,5,21,12,14,19]],
	"back": [[21,12,3,12],[10,5,3,12,10,19]],
	"exit": [[10,4,4,4,4,20,10,20],[10,12,22,12],[16,6,22,12,16,18]],
	"save": [[4,3,16,3,21,8,21,21,4,21,4,3],[8,3,8,9,16,9,16,3],[8,21,8,14,17,14,17,21]],
	"tune": [[3,5,7,5],[11,5,21,5],[3,12,14,12],[18,12,21,12],[3,19,6,19],[10,19,21,19],[9,3,9,7],[16,10,16,14],[8,17,8,21]],
	"info": [[12,11,12,17],[12,7,12,7.5]],
	"clock": [[12,6,12,12,16,14]],
	"check": [[4,12,9,17,20,6]],
	"cross": [[5,5,19,19],[19,5,5,19]],
	"notes": [[8,5,4,5,4,22,20,22,20,5,16,5],[8,3,16,3,16,7,8,7,8,3],[8,12,16,12],[8,17,14,17]],
	"compass": [[3,11,21,3,13,21,11,13,3,11]],
	"menu": [[3,5,21,5],[3,12,21,12],[3,19,21,19]],
	"person": [[4,21,4,19,6,15,9,14,15,14,18,15,20,19,20,21,4,21]],
	"pc": [[2,4,22,4,22,17,2,17,2,4],[12,17,12,21],[8,21,16,21]],
	"star": [[12,2,15,9,22,9,16.5,14,18,21,12,17,6,21,7.5,14,2,9,9,9,12,2]]
}

var kind: String
var ink: Color

func _init(symbol: String, color: Color = Color.WHITE, pixels: int = 26) -> void:
	kind = symbol
	ink = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(pixels,pixels)

func _draw() -> void:
	var scale_factor := minf(size.x, size.y) / 24
	draw_set_transform((size - Vector2.ONE * 24 * scale_factor) * 0.5, 0, Vector2.ONE * scale_factor)
	for path: Array in LINES.get(kind, []):
		var points := PackedVector2Array()
		for i in range(0,path.size(),2):
			points.append(Vector2(path[i],path[i+1]))
		draw_polyline(points, ink, 2.2, true)
		for p in points:
			draw_circle(p, 1.1, ink, true, -1, true)
	if kind in ["info","clock","wheel"]:
		draw_circle(Vector2(12,12), 9.5, ink, false, 2, true)
	if kind == "wheel":
		draw_circle(Vector2(12,12), 6, ink, false, 1.5, true)
		for i in 5:
			draw_line(Vector2(12,12), Vector2(12,12)+Vector2.UP.rotated(i*TAU/5)*6, ink, 1.5, true)
	elif kind == "person":
		draw_circle(Vector2(12,7), 4, ink, false, 2.1, true)

