class_name Areia
extends Node2D
## Fundo de areia do campo. É desenhado UMA vez e fica guardado: o Godot não precisa
## refazer os ~580 pontinhos a cada quadro (antes, a mesa os redesenhava toda hora).

var area: Rect2 = Rect2(0, 0, 2400, 1200)
var pontos: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var quantidade := int(area.get_area() / 5000.0)
	for i in quantidade:
		pontos.append(Vector2(
			rng.randf_range(area.position.x, area.end.x),
			rng.randf_range(area.position.y, area.end.y)))


func _draw() -> void:
	draw_rect(area, Color("#d9c28f"))
	for ponto in pontos:
		draw_rect(Rect2(ponto.x - 3.0, ponto.y - 3.0, 6.0, 6.0), Color("#c4a96f"))
