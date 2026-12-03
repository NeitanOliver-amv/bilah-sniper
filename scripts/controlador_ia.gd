class_name ControladorIA
extends Node
## Decide como a IA lança. Só calcula o impulso (direção e força); quem lança é a mesa.
## O contrato é o mesmo do jogador: no fim sai um Vector2, com direção e força.

@export var erro_angulo_graus: float = 3.0   ## erro máximo na direção
@export var erro_forca: float = 0.08         ## erro máximo na força (0.08 = 8% a mais ou a menos)

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()


func decidir_disputa(bila: Bila, linha_x: float, forca_max: float) -> Vector2:
	## Lança para a esquerda e tenta parar um pouco ANTES da linha, sem ultrapassá-la.
	var folga := rng.randf_range(10.0, 60.0)
	var distancia := maxf(bila.position.x - linha_x - folga, 20.0)
	return _com_erro(Vector2.LEFT, _forca_para_distancia(bila, distancia), forca_max)


func decidir_partida(bila: Bila, alvos: Array[Bila], triangulo: Triangulo,
		forca_max: float) -> Vector2:
	## Escolhe o alvo mais fácil de empurrar para fora do triângulo e mira nele.
	## Método da "bila fantasma": para o alvo sair pelo lado mais próximo, a bila
	## precisa encostar nele pelo lado oposto à saída.
	if alvos.is_empty():
		return Vector2.ZERO
	var origem := bila.position
	var raio := bila.raio
	var melhor_direcao := Vector2.ZERO
	var melhor_distancia := 0.0
	var melhor_custo := INF

	for alvo in alvos:
		var saida := _ponto_mais_proximo_da_borda(triangulo, alvo.position)
		var para_fora := saida - alvo.position
		var distancia_borda := para_fora.length()
		if distancia_borda < 0.001:
			continue
		var normal := para_fora / distancia_borda                  # direção em que o alvo deve sair
		var fantasma := alvo.position - normal * (raio * 2.0)      # onde a bila precisa encostar
		var trajeto := fantasma - origem
		var distancia := trajeto.length()
		if distancia < 1.0:
			continue
		var corte := trajeto.normalized().dot(normal)              # 1 = batida reta, 0 = muito torta
		if corte < 0.4:
			continue
		var custo := distancia + (1.0 - corte) * 300.0
		for outro in alvos:                                        # penaliza se tem bila no caminho
			if outro == alvo:
				continue
			var ponto := Geometry2D.get_closest_point_to_segment(outro.position, origem, fantasma)
			if ponto.distance_to(outro.position) < raio * 2.0:
				custo += 400.0
		if custo < melhor_custo:
			melhor_custo = custo
			melhor_direcao = trajeto.normalized()
			# Chegar até o alvo e ainda empurrá-lo para fora (borda + raio + folga).
			melhor_distancia = distancia + distancia_borda + raio + 10.0

	if melhor_custo == INF:
		# Nenhum alvo com bom ângulo: acerta o mais próximo em cheio.
		var mais_perto: Bila = alvos[0]
		for alvo in alvos:
			if alvo.position.distance_to(origem) < mais_perto.position.distance_to(origem):
				mais_perto = alvo
		melhor_direcao = (mais_perto.position - origem).normalized()
		melhor_distancia = origem.distance_to(mais_perto.position) + 120.0

	return _com_erro(melhor_direcao, _forca_para_distancia(bila, melhor_distancia), forca_max)


func _forca_para_distancia(bila: Bila, distancia: float) -> float:
	# Sem colisões, a bila percorre aproximadamente: impulso / (massa * atrito total).
	var atrito_padrao: float = ProjectSettings.get_setting("physics/2d/default_linear_damp", 0.1)
	return distancia * bila.mass * (bila.linear_damp + atrito_padrao)


func _com_erro(direcao: Vector2, forca: float, forca_max: float) -> Vector2:
	var erro_angulo := deg_to_rad(rng.randf_range(-erro_angulo_graus, erro_angulo_graus))
	var fator := 1.0 + rng.randf_range(-erro_forca, erro_forca)
	return direcao.rotated(erro_angulo).normalized() * minf(forca * fator, forca_max)


func _ponto_mais_proximo_da_borda(triangulo: Triangulo, ponto: Vector2) -> Vector2:
	var melhor := Vector2.ZERO
	var menor := INF
	var total := triangulo.pontos.size()
	for i in total:
		var a := triangulo.pontos[i] + triangulo.global_position
		var b := triangulo.pontos[(i + 1) % total] + triangulo.global_position
		var candidato := Geometry2D.get_closest_point_to_segment(ponto, a, b)
		var distancia := ponto.distance_to(candidato)
		if distancia < menor:
			menor = distancia
			melhor = candidato
	return melhor
