class_name GerenciadorPartida
extends Node
## Regras do Clássico Triângulo. Só este script conhece as regras:
## conquistou bila -> joga de novo; errou -> passa a vez;
## acabou o triângulo -> vence quem coletou mais bilas.
## Não sabe nada de física nem de desenho: a mesa avisa o que aconteceu.

signal vez_mudou(indice: int)
signal placar_mudou
signal partida_terminou(vencedor: int)   ## -1 = empate

var quantidade_jogadores: int = 2
var vez_atual: int = 0
var coletadas: Array[int] = []
var conquistas_na_jogada: int = 0
var terminada: bool = false


func iniciar(jogadores: int) -> void:
	quantidade_jogadores = jogadores
	coletadas.clear()
	for i in jogadores:
		coletadas.append(0)
	vez_atual = 0
	conquistas_na_jogada = 0
	terminada = false
	vez_mudou.emit(vez_atual)


func registrar_conquista() -> void:
	## A mesa chama isto quando uma bila alvo sai do triângulo.
	if terminada:
		return
	coletadas[vez_atual] += 1
	conquistas_na_jogada += 1
	placar_mudou.emit()


func finalizar_jogada(bilas_restantes: int) -> void:
	## A mesa chama isto quando todas as bilas pararam.
	if terminada:
		return
	if bilas_restantes <= 0:
		_encerrar()
		return
	if conquistas_na_jogada == 0:
		vez_atual = (vez_atual + 1) % quantidade_jogadores
	conquistas_na_jogada = 0
	vez_mudou.emit(vez_atual)


func _encerrar() -> void:
	terminada = true
	var maior: int = coletadas.max()
	var vencedores: Array[int] = []
	for i in quantidade_jogadores:
		if coletadas[i] == maior:
			vencedores.append(i)
	partida_terminou.emit(vencedores[0] if vencedores.size() == 1 else -1)
