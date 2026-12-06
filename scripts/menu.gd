extends Control
## Menus e fluxo de telas: Principal -> Modos -> Skin -> Cenário -> Aposta -> Partida.
## Tudo é montado por código: a cena só precisa de um nó Control com este script.

@export_file("*.tscn") var cena_partida: String = "res://scenes/mesa.tscn"

# "disponivel" = pode ser escolhido.
const MODOS: Array[Dictionary] = [
	{"id": "classico", "nome": "Clássico Triângulo", "disponivel": true},
	{"id": "velocidade", "nome": "Velocidade", "disponivel": true},
	{"id": "tiro_ao_alvo", "nome": "Tiro ao Alvo", "disponivel": true},
	{"id": "dano", "nome": "x1 de Dano (bloqueado)", "disponivel": false},
	{"id": "pontuacao", "nome": "Pontuação (bloqueado)", "disponivel": false},
	{"id": "distancia", "nome": "Distância (bloqueado)", "disponivel": false},
]

var centro: CenterContainer
var telas: Dictionary = {}               ## nome da tela -> caixa com os botões dela
var historico: Array[String] = []        ## telas visitadas, para o botão Voltar
var pontos_fundo: PackedVector2Array = PackedVector2Array()
var deslocamento: float = 0.0
var rotulo_aposta: Label
var rotulo_conquistas: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_aplicar_volume(GameState.volume)

	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in 220:
		pontos_fundo.append(Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(0.0, 720.0)))

	centro = CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_montar_telas()
	_ir_para("principal")


func _process(delta: float) -> void:
	deslocamento += delta * 18.0         # o fundo desliza devagar
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#d9c28f"))
	var largura := maxf(size.x, 1.0)
	for ponto in pontos_fundo:
		var x := fposmod(ponto.x + deslocamento, largura)
		draw_rect(Rect2(x - 3.0, ponto.y - 3.0, 6.0, 6.0), Color("#c4a96f"))


# ---------- Montagem das telas ----------

func _montar_telas() -> void:
	var principal := _nova_tela("principal", "Bila Sniper")
	_botao(principal, "Jogar", func() -> void: _ir_para("modos"))
	_botao(principal, "Multiplayer Local (em breve)", Callable(), true)
	_botao(principal, "Conquistas", func() -> void: _ir_para("conquistas"))
	_botao(principal, "Configurações", func() -> void: _ir_para("configuracoes"))

	var modos := _nova_tela("modos", "Modos de jogo")
	for modo in MODOS:
		var id: String = modo["id"]
		var nome: String = modo["nome"]
		var disponivel: bool = modo["disponivel"]
		_botao(modos, nome, _escolher_modo.bind(id), not disponivel)

	var skin := _nova_tela("skin", "Escolha a sua bila")
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	skin.add_child(linha)
	var grupo := ButtonGroup.new()
	for i in GameState.SKINS.size():
		linha.add_child(_botao_skin(i, grupo))
	_botao(skin, "Continuar", func() -> void: _ir_para("cenario"))

	var cenario := _nova_tela("cenario", "Escolha o cenário")
	for i in GameState.CENARIOS.size():
		var nome_cenario: String = GameState.CENARIOS[i]["nome"]
		_botao(cenario, nome_cenario, _escolher_cenario.bind(i))

	var aposta := _nova_tela("aposta", "Aposta de bilas")
	rotulo_aposta = _label(aposta, 28, " ")
	var deslizante_aposta := HSlider.new()
	deslizante_aposta.min_value = 1
	deslizante_aposta.max_value = 6
	deslizante_aposta.step = 1
	deslizante_aposta.value = GameState.aposta
	deslizante_aposta.custom_minimum_size = Vector2(360, 32)
	deslizante_aposta.value_changed.connect(_ao_mudar_aposta)
	aposta.add_child(deslizante_aposta)
	_ao_mudar_aposta(deslizante_aposta.value)
	_botao(aposta, "Começar partida", _iniciar_partida)

	var dificuldade := _nova_tela("dificuldade", "Dificuldade")
	_botao(dificuldade, "Padrão: 2 minutos", _escolher_dificuldade.bind(0))
	_botao(dificuldade, "Desafio: 2 minutos e 3 jogadas", _escolher_dificuldade.bind(1))
	_botao(dificuldade, "Sem parar: 2 minutos, tiros contínuos", _escolher_dificuldade.bind(2))

	var conquistas := _nova_tela("conquistas", "Conquistas")
	rotulo_conquistas = _label(conquistas, 24, " ")
	_atualizar_conquistas()
	_botao(conquistas, "Zerar conquistas", _zerar_conquistas)

	var configuracoes := _nova_tela("configuracoes", "Configurações")
	_label(configuracoes, 24, "Volume")
	var deslizante_volume := HSlider.new()
	deslizante_volume.min_value = 0.0
	deslizante_volume.max_value = 1.0
	deslizante_volume.step = 0.05
	deslizante_volume.value = GameState.volume
	deslizante_volume.custom_minimum_size = Vector2(360, 32)
	deslizante_volume.value_changed.connect(_aplicar_volume)
	configuracoes.add_child(deslizante_volume)

	# Todas as telas, menos a principal, ganham o botão Voltar no fim.
	for nome_tela in telas:
		if nome_tela != "principal":
			_botao(telas[nome_tela], "Voltar", _voltar)


func _nova_tela(nome: String, titulo_texto: String) -> VBoxContainer:
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 14)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.visible = false
	_label(caixa, 48, titulo_texto)
	centro.add_child(caixa)
	telas[nome] = caixa
	return caixa


func _label(pai: Control, tamanho: int, texto: String) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo.add_theme_constant_override("outline_size", 6)
	pai.add_child(rotulo)
	return rotulo


func _botao(pai: Control, texto: String, ao_clicar: Callable = Callable(),
		bloqueado: bool = false) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size = Vector2(360, 52)
	botao.add_theme_font_size_override("font_size", 24)
	botao.disabled = bloqueado
	if ao_clicar.is_valid():
		botao.pressed.connect(ao_clicar)
	pai.add_child(botao)
	return botao


func _botao_skin(indice: int, grupo: ButtonGroup) -> Button:
	var botao := Button.new()
	botao.toggle_mode = true
	botao.button_group = grupo
	botao.button_pressed = (indice == GameState.skin)
	botao.custom_minimum_size = Vector2(90, 90)
	botao.tooltip_text = GameState.NOMES_SKINS[indice]
	var cor := GameState.SKINS[indice]
	var textura := GameState.textura_skin(indice)
	if textura != null:
		cor = Color(0, 0, 0, 0)                       # com sprite, o fundo do botão é transparente
		botao.icon = textura
		botao.expand_icon = true
		botao.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		botao.add_theme_constant_override("icon_max_width", 76)
	botao.add_theme_stylebox_override("normal", _estilo_skin(cor, 0))
	botao.add_theme_stylebox_override("hover", _estilo_skin(cor, 0))
	botao.add_theme_stylebox_override("pressed", _estilo_skin(cor, 6))   # selecionada: borda branca
	botao.add_theme_stylebox_override("hover_pressed", _estilo_skin(cor, 6))
	botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	botao.pressed.connect(func() -> void: GameState.skin = indice)
	return botao


func _estilo_skin(cor: Color, borda: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(45)     # círculo, como uma bila
	estilo.set_border_width_all(borda)
	estilo.border_color = Color.WHITE
	return estilo


# ---------- Navegação ----------

func _ir_para(nome: String) -> void:
	if not historico.is_empty():
		telas[historico.back()].visible = false
	historico.append(nome)
	telas[nome].visible = true


func _voltar() -> void:
	if historico.size() <= 1:
		return
	telas[historico.pop_back()].visible = false
	telas[historico.back()].visible = true


func _escolher_modo(id: String) -> void:
	GameState.modo = id
	_ir_para("skin")


func _escolher_cenario(indice: int) -> void:
	GameState.cenario = indice
	match GameState.modo:
		"classico":
			_ir_para("aposta")            # só o Clássico tem aposta
		"velocidade":
			_ir_para("dificuldade")       # só o Velocidade tem dificuldade
		_:
			_iniciar_partida()


func _escolher_dificuldade(nivel: int) -> void:
	GameState.dificuldade = nivel
	_iniciar_partida()


func _atualizar_conquistas() -> void:
	Conquistas.carregar()
	var nomes := ["Padrão", "Desafio", "Sem parar"]
	var linhas := PackedStringArray()
	linhas.append("Total de bilas conquistadas: %d" % Conquistas.total_bilas)
	linhas.append("")
	linhas.append("Melhor tempo no Velocidade")
	for i in nomes.size():
		var tempo := Conquistas.melhor_tempo[i]
		var texto := "—"
		if tempo > 0.0:
			texto = "%.1f s" % tempo
		linhas.append("%s: %s" % [nomes[i], texto])
	linhas.append("")
	linhas.append("Maior sequência no Tiro ao Alvo: %d" % Conquistas.maior_sequencia)
	rotulo_conquistas.text = "\n".join(linhas)


func _zerar_conquistas() -> void:
	Conquistas.zerar()
	_atualizar_conquistas()


func _ao_mudar_aposta(valor: float) -> void:
	GameState.aposta = int(valor)
	rotulo_aposta.text = "Cada lado aposta: %d bila(s)" % int(valor)


func _aplicar_volume(valor: float) -> void:
	GameState.volume = valor
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(valor, 0.0001)))


func _iniciar_partida() -> void:
	if not ResourceLoader.exists(cena_partida):
		push_warning("Cena da partida não encontrada: " + cena_partida)
		return
	GameState.configurada = true
	get_tree().change_scene_to_file(cena_partida)
