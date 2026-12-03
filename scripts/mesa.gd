extends Node2D
## Etapa 4: mesa com turnos entre dois jogadores (ambos no mouse).
## Arraste o mouse para trás (como na sinuca) e solte para lançar. Tecla R reinicia.

signal jogada_terminou   ## emitido quando TODAS as bilas pararam depois de um lançamento

@export var area_jogo: Rect2 = Rect2(100, 60, 1080, 600)
@export var forca_max: float = 1600.0    ## impulso aplicado com o arrasto no máximo
@export var arrasto_max: float = 200.0   ## tamanho máximo do arrasto, em pixels
@export var apostas_por_lado: int = 6    ## provisório: depois vem da tela de aposta (1 a 6)
@export var quantidade_jogadores: int = 2

var cores_jogadores: Array[Color] = [Color.ORANGE, Color.LIME_GREEN]
var bilas: Array[Bila] = []              ## todas as bilas em jogo
var bilas_jogadores: Array[Bila] = []    ## uma bila de lançamento por jogador
var triangulo: Triangulo
var gerenciador: GerenciadorPartida
var texto_final: String = ""
var arrastando: bool = false
var jogada_ativa: bool = false           ## true do lançamento até todas pararem
var frames_espera: int = 0               ## dá tempo da física começar a mover as bilas
var ponto_inicial: Vector2 = Vector2.ZERO
var ponto_atual: Vector2 = Vector2.ZERO


func _ready() -> void:
	_criar_paredes(area_jogo)

	triangulo = Triangulo.new()
	triangulo.position = Vector2(850, 360)
	add_child(triangulo)

	for i in quantidade_jogadores:
		var y := 360.0 + (i - (quantidade_jogadores - 1) / 2.0) * 100.0
		bilas_jogadores.append(_criar_bila(Vector2(300, y), cores_jogadores[i]))

	var posicoes := triangulo.posicoes_para_bilas(apostas_por_lado * 2, 16.0)
	for posicao in posicoes:
		_criar_bila(posicao, Color.CORNFLOWER_BLUE)

	gerenciador = GerenciadorPartida.new()
	add_child(gerenciador)
	gerenciador.vez_mudou.connect(func(_indice: int) -> void: queue_redraw())
	gerenciador.placar_mudou.connect(queue_redraw)
	gerenciador.partida_terminou.connect(_ao_partida_terminar)

	triangulo.bila_saiu.connect(_ao_bila_sair_do_triangulo)
	jogada_terminou.connect(_ao_terminar_jogada)
	gerenciador.iniciar(quantidade_jogadores)


func bila_da_vez() -> Bila:
	return bilas_jogadores[gerenciador.vez_atual]


func _criar_bila(posicao: Vector2, cor: Color) -> Bila:
	var bila := Bila.new()
	bila.position = posicao
	bila.cor = cor
	add_child(bila)
	bilas.append(bila)
	bila.parou.connect(_ao_bila_parar.bind(bila))
	return bila


func _criar_paredes(r: Rect2) -> void:
	var e := 40.0  # espessura das paredes
	var lados: Array[Rect2] = [
		Rect2(r.position.x - e, r.position.y - e, r.size.x + 2 * e, e),  # topo
		Rect2(r.position.x - e, r.end.y, r.size.x + 2 * e, e),           # base
		Rect2(r.position.x - e, r.position.y, e, r.size.y),              # esquerda
		Rect2(r.end.x, r.position.y, e, r.size.y),                       # direita
	]
	for lado in lados:
		var corpo := StaticBody2D.new()
		var forma := CollisionShape2D.new()
		var retangulo := RectangleShape2D.new()
		retangulo.size = lado.size
		forma.shape = retangulo
		corpo.position = lado.get_center()
		corpo.add_child(forma)
		add_child(corpo)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and evento.keycode == KEY_R:
		get_tree().reload_current_scene()   # reinicia a partida (atalho de teste)
		return
	if gerenciador.terminada:
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed and not jogada_ativa:
			arrastando = true
			ponto_inicial = get_global_mouse_position()
			ponto_atual = ponto_inicial
		elif not evento.pressed and arrastando:
			arrastando = false
			_lancar()
	elif evento is InputEventMouseMotion and arrastando:
		ponto_atual = get_global_mouse_position()
	queue_redraw()


func _vetor_arrasto() -> Vector2:
	# Direção do tiro = oposta ao arrasto, como puxar o taco para trás.
	return (ponto_inicial - ponto_atual).limit_length(arrasto_max)


func _lancar() -> void:
	var vetor := _vetor_arrasto()
	if vetor.length() < 10.0:
		return  # arrasto muito curto, ignora
	var forca := vetor.length() / arrasto_max * forca_max
	bila_da_vez().lancar(vetor, forca)
	jogada_ativa = true
	frames_espera = 3


func _physics_process(_delta: float) -> void:
	if not jogada_ativa:
		return
	if frames_espera > 0:
		frames_espera -= 1
		return
	for bila in bilas:
		if bila.em_movimento:
			return                       # ainda tem bila andando
	jogada_ativa = false
	jogada_terminou.emit()


func _ao_bila_sair_do_triangulo(bila: Bila) -> void:
	# As bilas dos jogadores podem sair sem ser conquistadas. Só as bilas alvo contam.
	if bilas_jogadores.has(bila) or bila.conquistada or not bilas.has(bila):
		return
	bila.conquistada = true
	gerenciador.registrar_conquista()
	# A bila continua deslizando; ela só some quando parar (veja _ao_bila_parar).
	if not bila.em_movimento:
		_remover_bila(bila)


func _ao_bila_parar(bila: Bila) -> void:
	if bila.conquistada:
		_remover_bila(bila)


func _remover_bila(bila: Bila) -> void:
	if not bilas.has(bila):
		return
	bilas.erase(bila)
	bila.collision_layer = 0   # deixa de colidir enquanto some
	bila.collision_mask = 0
	var tween := create_tween()
	tween.tween_property(bila, "modulate:a", 0.0, 0.3)
	tween.tween_callback(bila.queue_free)


func _contar_bilas_alvo() -> int:
	var total := 0
	for bila in bilas:
		if not bilas_jogadores.has(bila) and not bila.conquistada:
			total += 1
	return total


func _ao_terminar_jogada() -> void:
	gerenciador.finalizar_jogada(_contar_bilas_alvo())


func _ao_partida_terminar(vencedor: int) -> void:
	if vencedor == -1:
		texto_final = "Empate!  (R para reiniciar)"
	else:
		texto_final = "Jogador %d venceu!  (R para reiniciar)" % (vencedor + 1)
	queue_redraw()


func _draw() -> void:
	var fonte := ThemeDB.fallback_font
	draw_rect(area_jogo, Color("#d9c28f"))  # areia provisória

	# Placar à esquerda, vez à direita (provisório; depois vira o HUD de verdade)
	var placar := "  ".join(PackedStringArray(
		Array(range(quantidade_jogadores)).map(
			func(i: int) -> String: return "J%d: %d" % [i + 1, gerenciador.coletadas[i]])))
	draw_string(fonte, Vector2(110, 40), placar,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	if not gerenciador.terminada:
		draw_string(fonte, Vector2(700, 40), "Vez: Jogador %d" % (gerenciador.vez_atual + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, cores_jogadores[gerenciador.vez_atual])

	if arrastando:
		var vetor := _vetor_arrasto()
		var origem := bila_da_vez().position
		draw_line(origem, origem + vetor, Color.WHITE, 3.0)

	if texto_final != "":
		draw_string(fonte, Vector2(area_jogo.position.x, area_jogo.get_center().y),
			texto_final, HORIZONTAL_ALIGNMENT_CENTER, area_jogo.size.x, 48, Color("#3b2a14"))