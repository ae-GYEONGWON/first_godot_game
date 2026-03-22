extends Control

var grade: int = 0

func set_grade(g: int) -> void:
	grade = g
	queue_redraw()

func _draw() -> void:
	var data = ObjectData.OBJECTS[grade]
	var center = size / 2.0
	var radius = min(size.x, size.y) / 2.0 * 0.8
	draw_circle(center, radius, data["color"])
