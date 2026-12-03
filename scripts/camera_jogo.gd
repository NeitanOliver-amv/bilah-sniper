class_name CamaraJogo
extends Camera2D
## Câmera da mesa. Segue a bila da vez (suavizada) e, quando o jogador quer
## olhar em volta, pode ser arrastada com o botão DIREITO do mouse.

@export var velocidade_suavizacao: float = 6.0   ## maior = acompanha mais rápido

var alvo: Node2D = null          ## o que a câmera está seguindo (null = livre)
var pode_arrastar: bool = true   ## a mesa desliga durante a jogada
var arrastando: bool = false


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = velocidade_suavizacao


func definir_limites(area: Rect2) -> void:
	# Impede a câmera de mostrar o que está fora do campo.
	limit_left = int(area.position.x)
	limit_top = int(area.position.y)
	limit_right = int(area.end.x)
	limit_bottom = int(area.end.y)


func seguir(no: Node2D) -> void:
	alvo = no


func _process(_delta: float) -> void:
	if is_instance_valid(alvo):
		global_position = alvo.global_position
		_limitar_posicao()


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_RIGHT:
		arrastando = evento.pressed and pode_arrastar
	elif evento is InputEventMouseMotion and arrastando:
		alvo = null                                   # olhar em volta solta a bila
		global_position -= evento.relative / zoom
		_limitar_posicao()


func _limitar_posicao() -> void:
	var meia_tela := get_viewport_rect().size / zoom / 2.0
	var minimo := Vector2(limit_left, limit_top) + meia_tela
	var maximo := Vector2(limit_right, limit_bottom) - meia_tela
	global_position = global_position.clamp(minimo, maximo)
