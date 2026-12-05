class_name Hud
extends CanvasLayer
## HUD numa camada FIXA na tela (não rola com a câmera): placar, vez, avisos,
## tela de resultado e pausa. Só mostra o que a mesa manda e avisa por sinais.

signal reiniciar_pedido
signal menu_pedido

var placar_caixa: HBoxContainer
var placares: Array[Label] = []
var vez: Label
var aviso: Label
var tela: Control              # fundo escurecido com o painel (resultado e pausa)
var titulo: Label
var detalhe: Label
var botao_continuar: Button
var botao_menu: Button
var mostrando_resultado: bool = false
var cor_atual: Color = Color(0, 0, 0, 0)   ## última cor aplicada aos textos do HUD
var menu_disponivel: bool = false   ## a mesa liga quando a cena do menu existir


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS   # a pausa precisa continuar funcionando
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE   # não bloqueia o mouse do jogo
	add_child(raiz)

	placar_caixa = HBoxContainer.new()
	placar_caixa.add_theme_constant_override("separation", 24)
	raiz.add_child(placar_caixa)
	placar_caixa.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)

	vez = _criar_label(raiz, Control.PRESET_TOP_RIGHT, 24, Control.GROW_DIRECTION_BEGIN)
	aviso = _criar_label(raiz, Control.PRESET_CENTER, 48, Control.GROW_DIRECTION_BOTH)
	_criar_tela(raiz)


func _novo_label(tamanho: int) -> Label:
	var rotulo := Label.new()
	rotulo.text = " "
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo.add_theme_constant_override("outline_size", 6)
	return rotulo


func _criar_label(pai: Control, preset: Control.LayoutPreset, tamanho: int,
		crescer: Control.GrowDirection) -> Label:
	var rotulo := _novo_label(tamanho)
	pai.add_child(rotulo)
	rotulo.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 16)
	rotulo.grow_horizontal = crescer
	if preset == Control.PRESET_CENTER:
		rotulo.grow_vertical = Control.GROW_DIRECTION_BOTH
	return rotulo


func _criar_tela(raiz: Control) -> void:
	tela = Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_STOP     # enquanto aberta, o mouse não chega ao jogo
	tela.visible = false
	raiz.add_child(tela)

	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(centro)

	var painel := PanelContainer.new()
	centro.add_child(painel)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 32)
	painel.add_child(margem)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 14)
	margem.add_child(caixa)

	titulo = _novo_label(40)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(titulo)
	detalhe = _novo_label(24)
	detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(detalhe)

	botao_continuar = _criar_botao(caixa, "Continuar", _continuar)
	_criar_botao(caixa, "Reiniciar", func() -> void: reiniciar_pedido.emit())
	botao_menu = _criar_botao(caixa, "Voltar ao menu", func() -> void: menu_pedido.emit())


func _criar_botao(pai: Control, texto: String, ao_clicar: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size = Vector2(280, 48)
	botao.add_theme_font_size_override("font_size", 24)
	botao.pressed.connect(ao_clicar)
	pai.add_child(botao)
	return botao


func atualizar(coletadas: Array[int], vez_atual: int, cores: Array[Color],
		terminada: bool, em_disputa: bool = false) -> void:
	while placares.size() < coletadas.size():
		var rotulo := _novo_label(24)
		placar_caixa.add_child(rotulo)
		placares.append(rotulo)
	for i in coletadas.size():
		placares[i].text = "J%d: %d" % [i + 1, coletadas[i]]
		placares[i].add_theme_color_override("font_color", cores[i])
	vez.visible = not terminada
	if em_disputa:
		vez.text = "Disputa de ordem: Jogador %d" % (vez_atual + 1)
	else:
		vez.text = "Vez: Jogador %d" % (vez_atual + 1)
	vez.add_theme_color_override("font_color", cores[vez_atual])


func atualizar_texto(esquerda: String, direita: String, cor: Color) -> void:
	## Para os modos de um jogador só: dois textos livres (esquerda e direita).
	## Só altera o que mudou, porque mexer em cores e textos toda hora é caro.
	if placares.is_empty():
		var rotulo := _novo_label(24)
		placar_caixa.add_child(rotulo)
		placares.append(rotulo)
	if placares[0].text != esquerda:
		placares[0].text = esquerda
	if vez.text != direita:
		vez.text = direita
	vez.visible = true
	if cor != cor_atual:
		cor_atual = cor
		placares[0].add_theme_color_override("font_color", cor)
		vez.add_theme_color_override("font_color", cor)


func mostrar_aviso(texto: String) -> void:
	aviso.text = texto


func mostrar_resultado(titulo_texto: String, detalhe_texto: String, cor: Color,
		pode_voltar_ao_menu: bool) -> void:
	mostrando_resultado = true
	titulo.text = titulo_texto
	titulo.add_theme_color_override("font_color", cor)
	detalhe.text = detalhe_texto
	botao_continuar.visible = false
	botao_menu.disabled = not pode_voltar_ao_menu
	tela.visible = true


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and evento.keycode == KEY_ESCAPE \
			and not mostrando_resultado:
		if get_tree().paused:
			_continuar()
		else:
			_pausar()


func _pausar() -> void:
	get_tree().paused = true
	titulo.text = "Pausado"
	titulo.remove_theme_color_override("font_color")
	detalhe.text = " "
	botao_continuar.visible = true
	botao_menu.disabled = not menu_disponivel
	tela.visible = true


func _continuar() -> void:
	get_tree().paused = false
	tela.visible = false
