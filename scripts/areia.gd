class_name Areia
extends Node2D
## Fundo do campo. É desenhado UMA vez e fica guardado: o Godot não precisa refazê-lo a cada quadro.
## Se houver textura, ela é repetida por todo o campo; se não, desenha a areia de pontinhos.

var area: Rect2 = Rect2(0, 0, 2400, 1200)
var textura: Texture2D = null          ## textura repetível do cenário (opcional)
var escala_textura: float = 1.0        ## 1.5 = cada repetição aparece 50% maior
var pontos: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	if textura != null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var quantidade := int(area.get_area() / 5000.0)
	for i in quantidade:
		pontos.append(Vector2(
			rng.randf_range(area.position.x, area.end.x),
			rng.randf_range(area.position.y, area.end.y)))


func _draw() -> void:
	if textura != null:
		# A escala é aplicada ao desenho; o retângulo é dividido por ela para ainda cobrir o campo todo.
		draw_set_transform(area.position, 0.0, Vector2.ONE * escala_textura)
		draw_texture_rect(textura, Rect2(Vector2.ZERO, area.size / escala_textura), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	draw_rect(area, Color("#d9c28f"))
	for ponto in pontos:
		draw_rect(Rect2(ponto.x - 3.0, ponto.y - 3.0, 6.0, 6.0), Color("#c4a96f"))
