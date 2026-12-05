class_name RegrasVelocidade
extends Node
## Regras do modo Velocidade: ticar todas as bilas antes que o tempo (e, no desafio,
## as jogadas) acabe. Só guarda o estado e as regras; a mesa detecta os toques.

signal estado_mudou
signal terminou(venceu: bool)

var tempo_restante: float = 0.0
var tempo_gasto: float = 0.0
var jogadas_restantes: int = -1   ## -1 = sem limite de jogadas
var total_bilas: int = 0
var ticadas: int = 0
var terminada: bool = false

var _ultimo_segundo: int = -1


func _ready() -> void:
	set_process(false)            # o cronômetro só roda depois de iniciar()


func iniciar(tempo_maximo: float, limite_jogadas: int, bilas: int) -> void:
	tempo_restante = tempo_maximo
	tempo_gasto = 0.0
	jogadas_restantes = limite_jogadas
	total_bilas = bilas
	ticadas = 0
	terminada = false
	set_process(true)
	estado_mudou.emit()


func _process(delta: float) -> void:
	if terminada:
		return
	tempo_gasto += delta
	tempo_restante = maxf(tempo_restante - delta, 0.0)
	var segundo := ceili(tempo_restante)
	if segundo != _ultimo_segundo:        # o HUD só precisa mudar uma vez por segundo
		_ultimo_segundo = segundo
		estado_mudou.emit()
	if tempo_restante <= 0.0:
		_encerrar(false)


func registrar_tique() -> void:
	## A mesa chama isto quando a bila do jogador toca uma bila ainda não ticada.
	if terminada:
		return
	ticadas += 1
	estado_mudou.emit()
	if ticadas >= total_bilas:
		_encerrar(true)


func registrar_lancamento() -> void:
	if terminada or jogadas_restantes < 0:
		return                    # sem limite de jogadas
	jogadas_restantes -= 1
	estado_mudou.emit()


func finalizar_jogada() -> void:
	## A mesa chama isto quando todas as bilas pararam.
	if terminada:
		return
	if jogadas_restantes == 0 and ticadas < total_bilas:
		_encerrar(false)


func _encerrar(venceu: bool) -> void:
	terminada = true
	set_process(false)
	estado_mudou.emit()
	terminou.emit(venceu)
