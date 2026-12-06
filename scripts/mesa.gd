extends Node2D
## Etapa 9: três modos (Clássico Triângulo, Velocidade e Tiro ao Alvo) sobre a mesma mesa.
## Arraste o mouse para trás (como na sinuca) e solte para lançar.
## Botão direito arrastando = olhar em volta. Tecla R reinicia.

signal jogada_terminou   ## emitido quando TODAS as bilas pararam depois de um lançamento

## Modo usado quando a cena roda direto (F6). Vindo do menu, vale o modo escolhido lá.
@export_enum("classico", "velocidade", "tiro_ao_alvo") var modo_inicial: String = "classico"
@export var area_jogo: Rect2 = Rect2(0, 0, 2400, 1200)
@export var forca_max: float = 1600.0    ## impulso aplicado com o arrasto no máximo
@export var arrasto_max: float = 200.0   ## tamanho máximo do arrasto, em pixels
@export var apostas_por_lado: int = 6    ## provisório: depois vem da tela de aposta (1 a 6)
@export var quantidade_jogadores: int = 2
@export var jogadores_ia: Array[bool] = [false, true]   ## true = esse jogador é controlado pela IA
@export var pausa_ia: float = 1.2                       ## segundos que a IA espera antes de lançar
@export_file("*.tscn") var cena_menu: String = "res://menu/menu.tscn"   ## destino do botão Voltar ao menu
@export var inicio_disputa: float = 100.0      ## do centro do triângulo até onde se lança na disputa de ordem
@export var distancia_disputa: float = 800.0   ## do ponto de lançamento da disputa até a linha
@export var recuo_inicial: float = 100.0       ## quanto o ponto de partida da PARTIDA fica atrás da linha

# Velocidade
@export var tempo_velocidade: float = 120.0    ## tempo máximo, em segundos
@export var jogadas_desafio: int = 3           ## limite de jogadas na dificuldade Desafio
@export var inicio_velocidade: Vector2 = Vector2(300, 600)
@export var layout_velocidade: PackedVector2Array = PackedVector2Array([
	Vector2(700, 520), Vector2(780, 690), Vector2(1100, 560),
	Vector2(1190, 700), Vector2(1550, 600), Vector2(1650, 480)])   ## onde ficam as bilas a ticar

# Tiro ao Alvo
@export var inicio_tiro: Vector2 = Vector2(1200, 600)   ## posição fixa da bila do jogador
@export var distancia_min_alvo: float = 250.0           ## alvo nunca nasce mais perto que isto
@export var distancia_max_alvo: float = 650.0           ## nem mais longe (precisa ser alcançável)

var cores_jogadores: Array[Color] = [Color.ORANGE, Color.MEDIUM_SPRING_GREEN]
var indices_skins: Array[int] = [0, 1]   ## qual skin (sprite) cada jogador usa
var bilas: Array[Bila] = []              ## todas as bilas em jogo
var bilas_jogadores: Array[Bila] = []    ## uma bila de lançamento por jogador
var posicoes_iniciais: Array[Vector2] = []   ## ponto de partida de cada jogador, atrás da linha
var bilas_alvo: Array[Bila] = []             ## bilas apostadas dentro do triângulo
var posicoes_alvo: Array[Vector2] = []       ## posição original de cada bila alvo
var linha_x: float = 0.0                 ## a linha de lançamento é vertical, nesta posição x
var triangulo: Triangulo
var gerenciador: GerenciadorPartida
var camera: CamaraJogo
var hud: Hud
var modo: String = "classico"
var sem_parar: bool = false             ## Velocidade: pode lançar de novo com a bila ainda andando
var alvo_tiro: Bila                      ## Tiro ao Alvo: o alvo da vez
var regras_velocidade: RegrasVelocidade
var regras_tiro: RegrasTiroAoAlvo
var controlador_ia: ControladorIA
var temporizador_ia: Timer
var arrastando: bool = false
var jogada_ativa: bool = false           ## true do lançamento até todas pararem
var frames_espera: int = 0               ## dá tempo da física começar a mover as bilas
var ponto_inicial: Vector2 = Vector2.ZERO
var ponto_atual: Vector2 = Vector2.ZERO


func _ready() -> void:
	modo = modo_inicial
	# Se a partida veio do menu, usa as escolhas feitas lá (modo, aposta e skins).
	# Rodando a cena direto (F6), vale o que está no Inspetor.
	if GameState.configurada:
		modo = GameState.modo
		apostas_por_lado = GameState.aposta
		indices_skins = [GameState.skin, GameState.skin_do_adversario()]
		cores_jogadores = [GameState.SKINS[indices_skins[0]], GameState.SKINS[indices_skins[1]]]
	_criar_areia()
	_criar_paredes(area_jogo)

	hud = Hud.new()
	add_child(hud)
	hud.menu_disponivel = ResourceLoader.exists(cena_menu)
	hud.reiniciar_pedido.connect(_reiniciar)
	hud.menu_pedido.connect(_voltar_ao_menu)

	camera = CamaraJogo.new()
	add_child(camera)
	camera.definir_limites(area_jogo)
	camera.make_current()

	jogada_terminou.connect(_ao_terminar_jogada)
	match modo:
		"velocidade":
			_preparar_velocidade()
		"tiro_ao_alvo":
			_preparar_tiro()
		_:
			_preparar_classico()


func bila_da_vez() -> Bila:
	if modo == "classico":
		return bilas_jogadores[gerenciador.vez_atual]
	return bilas_jogadores[0]          # nos outros modos só há um jogador


func _posicionar_camera_inicial() -> void:
	camera.global_position = bilas_jogadores[0].position   # começa já na bila, sem deslizar
	camera.reset_smoothing()


func _preparar_classico() -> void:
	triangulo = Triangulo.new()
	triangulo.position = area_jogo.position + Vector2(area_jogo.size.x * 0.8, area_jogo.size.y * 0.5)
	add_child(triangulo)

	# Disposição, da esquerda para a direita: [partida] [linha] ... [disputa] [triângulo]
	# - Na disputa de ordem, todos lançam de perto do triângulo, em direção à linha.
	# - Depois da disputa, todos vão para o ponto de partida, atrás da linha (linha fixa).
	var x_disputa := triangulo.position.x - inicio_disputa
	linha_x = x_disputa - distancia_disputa
	var x_inicial := linha_x - recuo_inicial
	for i in quantidade_jogadores:
		var y := area_jogo.get_center().y + (i - (quantidade_jogadores - 1) / 2.0) * 100.0
		posicoes_iniciais.append(Vector2(x_inicial, y))              # onde a partida começa
		bilas_jogadores.append(_criar_bila(Vector2(x_disputa, y), cores_jogadores[i],
			GameState.textura_skin(indices_skins[i])))

	var posicoes := triangulo.posicoes_para_bilas(apostas_por_lado * 2, 16.0)
	for posicao in posicoes:
		bilas_alvo.append(_criar_bila(posicao, Color.CORNFLOWER_BLUE, GameState.textura_alvo()))
		posicoes_alvo.append(posicao)
	_posicionar_camera_inicial()

	controlador_ia = ControladorIA.new()
	add_child(controlador_ia)
	temporizador_ia = Timer.new()
	temporizador_ia.one_shot = true
	temporizador_ia.timeout.connect(_executar_jogada_ia)
	add_child(temporizador_ia)

	gerenciador = GerenciadorPartida.new()
	add_child(gerenciador)
	gerenciador.vez_mudou.connect(_ao_vez_mudar)
	gerenciador.placar_mudou.connect(_atualizar_hud)
	gerenciador.ordem_definida.connect(_ao_ordem_definida)
	gerenciador.partida_terminou.connect(_ao_partida_terminar)

	triangulo.bila_saiu.connect(_ao_bila_sair_do_triangulo)
	gerenciador.iniciar(quantidade_jogadores)


func _preparar_velocidade() -> void:
	bilas_jogadores.append(_criar_bila(inicio_velocidade, cores_jogadores[0],
		GameState.textura_skin(indices_skins[0])))
	for posicao in layout_velocidade:
		bilas_alvo.append(_criar_bila(posicao, Color.CORNFLOWER_BLUE, GameState.textura_alvo()))
	_posicionar_camera_inicial()

	regras_velocidade = RegrasVelocidade.new()
	add_child(regras_velocidade)
	regras_velocidade.estado_mudou.connect(_atualizar_hud)
	regras_velocidade.terminou.connect(_ao_velocidade_terminar)
	var limite := -1                       # padrão e sem parar: só o tempo
	if GameState.dificuldade == 1:
		limite = jogadas_desafio           # desafio: tempo e jogadas
	sem_parar = GameState.dificuldade == 2
	regras_velocidade.iniciar(tempo_velocidade, limite, bilas_alvo.size())
	camera.seguir(bila_da_vez())


func _preparar_tiro() -> void:
	bilas_jogadores.append(_criar_bila(inicio_tiro, cores_jogadores[0],
		GameState.textura_skin(indices_skins[0])))
	_posicionar_camera_inicial()

	regras_tiro = RegrasTiroAoAlvo.new()
	add_child(regras_tiro)
	regras_tiro.estado_mudou.connect(_atualizar_hud)
	regras_tiro.novo_alvo_pedido.connect(_novo_alvo)
	regras_tiro.terminou.connect(_ao_tiro_terminar)
	_novo_alvo()
	_atualizar_hud()
	camera.seguir(bila_da_vez())


func _criar_areia() -> void:
	# A areia é um nó à parte, desenhado uma única vez (a mesa só redesenha mira e alvo).
	var areia := Areia.new()
	areia.area = area_jogo
	areia.textura = GameState.textura_cenario()          # null = areia de pontinhos
	areia.escala_textura = GameState.escala_cenario()
	areia.show_behind_parent = true      # fica atrás do que a mesa e as bilas desenham
	add_child(areia)


func _criar_bila(posicao: Vector2, cor: Color, textura: Texture2D = null) -> Bila:
	var bila := Bila.new()
	bila.position = posicao
	bila.cor = cor
	if textura != null:
		bila.cor = Color(0, 0, 0, 0)         # com sprite, não precisa do círculo colorido
	add_child(bila)
	if textura != null:
		var sprite := Sprite2D.new()
		sprite.texture = textura
		sprite.scale = Vector2.ONE * (bila.raio * 2.0 / textura.get_width())   # ajusta ao tamanho da bila
		bila.add_child(sprite)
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


func _teleportar(bila: Bila, destino: Vector2) -> void:
	# Move uma bila de física para outro lugar sem que o motor desfaça a mudança.
	PhysicsServer2D.body_set_state(bila.get_rid(),
		PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, destino))
	bila.linear_velocity = Vector2.ZERO


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and evento.keycode == KEY_R:
		get_tree().reload_current_scene()   # reinicia a partida (atalho de teste)
		return
	if _partida_encerrada() or _vez_da_ia():
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed and (not jogada_ativa or sem_parar):
			arrastando = true
			ponto_inicial = get_viewport().get_mouse_position()   # na tela, não no campo
			ponto_atual = ponto_inicial
		elif not evento.pressed and arrastando:
			arrastando = false
			_lancar()
	elif evento is InputEventMouseMotion and arrastando:
		ponto_atual = get_viewport().get_mouse_position()
	queue_redraw()


func _vetor_arrasto() -> Vector2:
	# Direção do tiro = oposta ao arrasto, como puxar o taco para trás.
	return (ponto_inicial - ponto_atual).limit_length(arrasto_max)


func _lancar() -> void:
	var vetor := _vetor_arrasto()
	if vetor.length() < 10.0:
		return  # arrasto muito curto, ignora
	_executar_lancamento(vetor, vetor.length() / arrasto_max * forca_max)


func _executar_lancamento(direcao: Vector2, forca: float) -> void:
	# Usado tanto pelo jogador (mouse) quanto pela IA.
	if sem_parar:
		bila_da_vez().linear_velocity = Vector2.ZERO   # o novo tiro substitui o movimento atual
	bila_da_vez().lancar(direcao, forca)
	if modo == "velocidade":
		regras_velocidade.registrar_lancamento()
	jogada_ativa = true
	frames_espera = 3
	camera.pode_arrastar = false      # durante a jogada a câmera só acompanha a bila
	camera.seguir(bila_da_vez())


func _vez_da_ia() -> bool:
	if modo != "classico":
		return false
	return gerenciador.vez_atual < jogadores_ia.size() and jogadores_ia[gerenciador.vez_atual]


func _partida_encerrada() -> bool:
	match modo:
		"velocidade":
			return regras_velocidade.terminada
		"tiro_ao_alvo":
			return regras_tiro.terminada
		_:
			return gerenciador.terminada


func _alvos_em_jogo() -> Array[Bila]:
	var alvos: Array[Bila] = []
	for bila in bilas_alvo:
		# Bilas conquistadas são liberadas da memória: confira se ainda existe antes de usar.
		if is_instance_valid(bila) and bilas.has(bila) and not bila.conquistada:
			alvos.append(bila)
	return alvos


func _executar_jogada_ia() -> void:
	if gerenciador.terminada or jogada_ativa or not _vez_da_ia():
		return
	var impulso := Vector2.ZERO
	if gerenciador.fase == GerenciadorPartida.Fase.ORDEM:
		impulso = controlador_ia.decidir_disputa(bila_da_vez(), linha_x, forca_max)
	else:
		impulso = controlador_ia.decidir_partida(bila_da_vez(), _alvos_em_jogo(), triangulo, forca_max)
	if impulso.length() < 1.0:
		return
	_executar_lancamento(impulso.normalized(), impulso.length())


func _physics_process(_delta: float) -> void:
	if modo == "tiro_ao_alvo" or arrastando:
		queue_redraw()           # o círculo do alvo e a mira acompanham a bila
	if not jogada_ativa:
		return
	_checar_toques()
	if frames_espera > 0:
		frames_espera -= 1
		return
	if modo == "velocidade":
		if bila_da_vez().em_movimento:
			return                       # só espera a bila do jogador; sem travas no modo velocidade
	else:
		for bila in bilas:
			if bila.em_movimento:
				return                   # ainda tem bila andando
	jogada_ativa = false
	jogada_terminou.emit()


func _ao_bila_sair_do_triangulo(bila: Bila) -> void:
	# As bilas dos jogadores podem sair sem ser conquistadas. Só as bilas alvo contam.
	if bilas_jogadores.has(bila) or bila.conquistada or not bilas.has(bila):
		return
	if gerenciador.fase == GerenciadorPartida.Fase.ORDEM:
		return   # na disputa não há conquista; a bila será recolocada ao fim dela
	bila.conquistada = true
	gerenciador.registrar_conquista()
	# A bila continua deslizando; ela só some quando parar (veja _ao_bila_parar).
	if not bila.em_movimento:
		_remover_bila(bila)


func _ao_bila_parar(bila: Bila) -> void:
	if bila.conquistada:
		_remover_bila(bila)


func _remover_bila(bila: Bila, duracao: float = 0.3) -> void:
	if not bilas.has(bila):
		return
	bilas.erase(bila)
	bila.collision_layer = 0   # deixa de colidir enquanto some
	bila.collision_mask = 0
	var tween := create_tween()
	tween.tween_property(bila, "modulate:a", 0.0, duracao)
	tween.tween_callback(bila.queue_free)


func _contar_bilas_alvo() -> int:
	var total := 0
	for bila in bilas:
		if not bilas_jogadores.has(bila) and not bila.conquistada:
			total += 1
	return total


func _ao_terminar_jogada() -> void:
	camera.pode_arrastar = true
	if modo == "velocidade":
		regras_velocidade.finalizar_jogada()
		return
	if modo == "tiro_ao_alvo":
		regras_tiro.finalizar_jogada()
		return
	if gerenciador.fase == GerenciadorPartida.Fase.ORDEM:
		# Mede onde a bila parou em relação à linha. Ultrapassar = passar da linha
		# (a bila foi lançada para a esquerda, em direção a ela).
		var bila := bila_da_vez()
		gerenciador.registrar_lancamento_ordem(
			absf(bila.position.x - linha_x), bila.position.x < linha_x)
	else:
		gerenciador.finalizar_jogada(_contar_bilas_alvo())


func _ao_ordem_definida(nova_ordem: Array[int]) -> void:
	# Terminou a disputa: os jogadores vão para o ponto de partida, atrás da linha.
	for i in quantidade_jogadores:
		_teleportar(bilas_jogadores[i], posicoes_iniciais[i])
	# E as bilas do triângulo voltam ao lugar, caso a disputa tenha mexido nelas.
	for i in bilas_alvo.size():
		if is_instance_valid(bilas_alvo[i]) and bilas.has(bilas_alvo[i]):
			_teleportar(bilas_alvo[i], posicoes_alvo[i])
	var nomes := PackedStringArray()
	for indice in nova_ordem:
		nomes.append("J%d" % (indice + 1))
	hud.mostrar_aviso("Ordem: " + " → ".join(nomes))
	queue_redraw()
	await get_tree().create_timer(2.5).timeout
	if not gerenciador.terminada:
		hud.mostrar_aviso(" ")


func _ao_vez_mudar(_indice: int) -> void:
	camera.seguir(bila_da_vez())     # a câmera vai até a bila de quem joga
	_atualizar_hud()
	if _vez_da_ia() and not gerenciador.terminada:
		temporizador_ia.start(pausa_ia)


func _atualizar_hud() -> void:
	match modo:
		"velocidade":
			var texto_tempo := "Tempo: " + _formatar_tempo(regras_velocidade.tempo_restante)
			if regras_velocidade.jogadas_restantes >= 0:
				texto_tempo += "   Jogadas: %d" % regras_velocidade.jogadas_restantes
			hud.atualizar_texto("Ticadas: %d/%d" % [regras_velocidade.ticadas, regras_velocidade.total_bilas],
				texto_tempo, cores_jogadores[0])
		"tiro_ao_alvo":
			hud.atualizar_texto("Acertos: %d" % regras_tiro.acertos, "Tiro ao Alvo", cores_jogadores[0])
		_:
			hud.atualizar(gerenciador.coletadas, gerenciador.vez_atual, cores_jogadores,
				gerenciador.terminada, gerenciador.fase == GerenciadorPartida.Fase.ORDEM)


func _ao_partida_terminar(vencedor: int) -> void:
	Conquistas.registrar_bilas(gerenciador.coletadas[0])   # bilas do Jogador 1 vão para o total
	var partes := PackedStringArray()
	for i in quantidade_jogadores:
		partes.append("J%d: %d bilas" % [i + 1, gerenciador.coletadas[i]])
	var detalhe := "  ·  ".join(partes)
	var tem_menu := ResourceLoader.exists(cena_menu)
	if vencedor == -1:
		hud.mostrar_resultado("Empate!", detalhe, Color.WHITE, tem_menu)
	else:
		hud.mostrar_resultado("Jogador %d venceu!" % (vencedor + 1), detalhe,
			cores_jogadores[vencedor], tem_menu)
	_atualizar_hud()


func _formatar_tempo(segundos: float) -> String:
	var total := int(ceil(segundos))
	return "%d:%02d" % [floori(total / 60.0), total % 60]


func _checar_toques() -> void:
	# "Ticar" = a bila do jogador encostar em outra. Medimos pela distância entre os centros.
	var bila := bila_da_vez()
	var distancia_toque := bila.raio * 2.0 + 2.0
	if modo == "velocidade":
		for alvo in bilas_alvo.duplicate():
			if bila.position.distance_to(alvo.position) <= distancia_toque:
				bilas_alvo.erase(alvo)
				_remover_bila(alvo, 0.1)                  # a bila ticada some na hora
				regras_velocidade.registrar_tique()
	elif modo == "tiro_ao_alvo":
		if is_instance_valid(alvo_tiro) and bila.position.distance_to(alvo_tiro.position) <= distancia_toque:
			regras_tiro.registrar_acerto()


func _novo_alvo() -> void:
	# Tiro ao Alvo: o alvo antigo some, a bila do jogador volta ao início e nasce outro alvo.
	if alvo_tiro != null and is_instance_valid(alvo_tiro):
		_remover_bila(alvo_tiro)
		_teleportar(bila_da_vez(), inicio_tiro)
	alvo_tiro = _criar_bila(_sortear_posicao_alvo(), Color.CORNFLOWER_BLUE, GameState.textura_alvo())
	camera.seguir(bila_da_vez())
	queue_redraw()


func _sortear_posicao_alvo() -> Vector2:
	# Dentro do campo (com margem das paredes), nem perto demais nem longe demais da bila.
	var area_segura := area_jogo.grow(-80.0)
	for tentativa in 60:
		var direcao := Vector2.RIGHT.rotated(randf() * TAU)
		var posicao := inicio_tiro + direcao * randf_range(distancia_min_alvo, distancia_max_alvo)
		if area_segura.has_point(posicao):
			return posicao
	return inicio_tiro + Vector2(distancia_min_alvo, 0.0)    # plano B, caso nada sirva


func _ao_velocidade_terminar(venceu: bool) -> void:
	var tem_menu := ResourceLoader.exists(cena_menu)
	if venceu:
		var recorde := Conquistas.registrar_tempo(GameState.dificuldade, regras_velocidade.tempo_gasto)
		var detalhe := "Tempo gasto: %.1f s" % regras_velocidade.tempo_gasto
		if recorde:
			detalhe += "\nNovo recorde!"
		hud.mostrar_resultado("Vitória!", detalhe, Color.LIME_GREEN, tem_menu)
	else:
		var motivo := "Tempo esgotado!"
		if regras_velocidade.jogadas_restantes == 0:
			motivo = "Acabaram as jogadas!"
		hud.mostrar_resultado(motivo, "Bilas ticadas: %d de %d" % [
			regras_velocidade.ticadas, regras_velocidade.total_bilas], Color.TOMATO, tem_menu)
	_atualizar_hud()


func _ao_tiro_terminar() -> void:
	var detalhe := "Acertos seguidos: %d" % regras_tiro.acertos
	if Conquistas.registrar_sequencia(regras_tiro.acertos):
		detalhe += "\nNovo recorde!"
	hud.mostrar_resultado("Fim de jogo", detalhe, Color.WHITE, ResourceLoader.exists(cena_menu))
	_atualizar_hud()


func _reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _voltar_ao_menu() -> void:
	if not ResourceLoader.exists(cena_menu):
		return                       # o menu será criado na etapa 8
	get_tree().paused = false
	get_tree().change_scene_to_file(cena_menu)


func _draw() -> void:
	if modo == "classico":
		# A linha de lançamento é fixa e fica visível o jogo inteiro.
		draw_line(Vector2(linha_x, area_jogo.position.y), Vector2(linha_x, area_jogo.end.y),
			Color("#5a4630"), 6.0)
	if modo == "tiro_ao_alvo" and is_instance_valid(alvo_tiro):
		draw_arc(alvo_tiro.position, alvo_tiro.raio + 10.0, 0.0, TAU, 48, Color.CRIMSON, 4.0)
	if arrastando:
		var vetor := _vetor_arrasto()
		var origem := bila_da_vez().position
		draw_line(origem, origem + vetor, Color.WHITE, 3.0)
