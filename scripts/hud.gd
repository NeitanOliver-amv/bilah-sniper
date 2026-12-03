class_name Hud
extends CanvasLayer
## HUD provisório, numa camada FIXA na tela (não rola com a câmera).

var placar: Label
var vez: Label
var final: Label


func _ready() -> void:
	layer = 10
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE   # não bloqueia o mouse do jogo
	add_child(raiz)
	placar = _criar_label(raiz, Control.PRESET_TOP_LEFT, 24, Control.GROW_DIRECTION_END)
	vez = _criar_label(raiz, Control.PRESET_TOP_RIGHT, 24, Control.GROW_DIRECTION_BEGIN)
	final = _criar_label(raiz, Control.PRESET_CENTER, 48, Control.GROW_DIRECTION_BOTH)


func _criar_label(pai: Control, preset: Control.LayoutPreset, tamanho: int,
		crescer: Control.GrowDirection) -> Label:
	var rotulo := Label.new()
	rotulo.text = " "
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo.add_theme_constant_override("outline_size", 6)
	pai.add_child(rotulo)
	rotulo.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 16)
	rotulo.grow_horizontal = crescer
	if preset == Control.PRESET_CENTER:
		rotulo.grow_vertical = Control.GROW_DIRECTION_BOTH
	return rotulo


func atualizar(coletadas: Array[int], vez_atual: int, cores: Array[Color],
		terminada: bool, em_disputa: bool = false) -> void:
	var partes := PackedStringArray()
	for i in coletadas.size():
		partes.append("J%d: %d" % [i + 1, coletadas[i]])
	placar.text = "  ".join(partes)
	vez.visible = not terminada
	if em_disputa:
		vez.text = "Disputa de ordem: Jogador %d" % (vez_atual + 1)
	else:
		vez.text = "Vez: Jogador %d" % (vez_atual + 1)
	vez.add_theme_color_override("font_color", cores[vez_atual])


func mostrar_final(texto: String) -> void:
	final.text = texto
