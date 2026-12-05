class_name RegrasTiroAoAlvo
extends Node
## Regras do modo Tiro ao Alvo: uma tacada por alvo; acertou, vem outro alvo;
## o primeiro erro encerra a partida. A mesa detecta o acerto e sorteia o alvo.

signal estado_mudou
signal novo_alvo_pedido
signal terminou

var acertos: int = 0
var terminada: bool = false

var _acertou_na_jogada: bool = false


func registrar_acerto() -> void:
	## A mesa chama isto quando a bila do jogador toca o alvo.
	_acertou_na_jogada = true


func finalizar_jogada() -> void:
	## A mesa chama isto quando todas as bilas pararam depois da tacada.
	if terminada:
		return
	if _acertou_na_jogada:
		acertos += 1
		_acertou_na_jogada = false
		estado_mudou.emit()
		novo_alvo_pedido.emit()
	else:
		terminada = true
		terminou.emit()
