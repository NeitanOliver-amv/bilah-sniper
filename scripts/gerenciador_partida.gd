class_name GerenciadorPartida
extends Node
## Regras do Clássico Triângulo. Só este script conhece as regras:
## 1) Disputa de ordem: cada jogador lança uma bila em direção à linha;
##    quem para mais perto dela, sem ultrapassar, joga primeiro; quem ultrapassa joga por último.
## 2) Partida: conquistou bila -> joga de novo; errou -> passa a vez;
##    acabou o triângulo -> vence quem coletou mais bilas.
## Não sabe nada de física nem de desenho: a mesa avisa o que aconteceu.
 
enum Fase { ORDEM, PARTIDA }
 
signal vez_mudou(indice: int)
signal placar_mudou
signal ordem_definida(ordem: Array[int])   ## índices dos jogadores, do primeiro ao último
signal partida_terminou(vencedor: int)     ## -1 = empate
 
var quantidade_jogadores: int = 2
var fase: Fase = Fase.ORDEM
var vez_atual: int = 0                      ## índice do jogador que joga agora
var ordem: Array[int] = []
var posicao_na_ordem: int = 0
var coletadas: Array[int] = []
var conquistas_na_jogada: int = 0
var terminada: bool = false
 
var _lancamentos_ordem: int = 0
var _distancias: Array[float] = []
var _ultrapassou: Array[bool] = []
 
 
func iniciar(jogadores: int) -> void:
	quantidade_jogadores = jogadores
	coletadas.clear()
	_distancias.clear()
	_ultrapassou.clear()
	ordem.clear()
	for i in jogadores:
		coletadas.append(0)
		_distancias.append(0.0)
		_ultrapassou.append(false)
	fase = Fase.ORDEM
	vez_atual = 0
	posicao_na_ordem = 0
	conquistas_na_jogada = 0
	_lancamentos_ordem = 0
	terminada = false
	vez_mudou.emit(vez_atual)
 
 
func registrar_lancamento_ordem(distancia: float, passou_da_linha: bool) -> void:
	## A mesa chama isto quando todas as bilas pararam, durante a disputa de ordem.
	if terminada or fase != Fase.ORDEM:
		return
	_distancias[vez_atual] = distancia
	_ultrapassou[vez_atual] = passou_da_linha
	_lancamentos_ordem += 1
	if _lancamentos_ordem < quantidade_jogadores:
		vez_atual = _lancamentos_ordem       # na disputa, cada um lança uma vez, em sequência
		vez_mudou.emit(vez_atual)
		return
	_definir_ordem()
 
 
func registrar_conquista() -> void:
	## A mesa chama isto quando uma bila alvo sai do triângulo.
	if terminada or fase != Fase.PARTIDA:
		return
	coletadas[vez_atual] += 1
	conquistas_na_jogada += 1
	placar_mudou.emit()
 
 
func finalizar_jogada(bilas_restantes: int) -> void:
	## A mesa chama isto quando todas as bilas pararam, durante a partida.
	if terminada or fase != Fase.PARTIDA:
		return
	if bilas_restantes <= 0:
		_encerrar()
		return
	if conquistas_na_jogada == 0:
		posicao_na_ordem = (posicao_na_ordem + 1) % quantidade_jogadores
		vez_atual = ordem[posicao_na_ordem]
	conquistas_na_jogada = 0
	vez_mudou.emit(vez_atual)
 
 
func _definir_ordem() -> void:
	var indices: Array[int] = []
	for i in quantidade_jogadores:
		indices.append(i)
	indices.sort_custom(_antes_na_ordem)
	ordem = indices
	fase = Fase.PARTIDA
	posicao_na_ordem = 0
	vez_atual = ordem[0]
	conquistas_na_jogada = 0
	ordem_definida.emit(ordem)
	vez_mudou.emit(vez_atual)
 
 
func _antes_na_ordem(a: int, b: int) -> bool:
	# Quem não ultrapassou vem antes de quem ultrapassou; entre iguais, o mais perto da linha.
	if _ultrapassou[a] != _ultrapassou[b]:
		return not _ultrapassou[a]
	return _distancias[a] < _distancias[b]
 
 
func _encerrar() -> void:
	terminada = true
	var maior: int = coletadas.max()
	var vencedores: Array[int] = []
	for i in quantidade_jogadores:
		if coletadas[i] == maior:
			vencedores.append(i)
	partida_terminou.emit(vencedores[0] if vencedores.size() == 1 else -1)
 