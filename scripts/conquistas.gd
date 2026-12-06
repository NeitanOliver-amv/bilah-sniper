class_name Conquistas
extends RefCounted
## Dados guardados entre sessões, no arquivo user://conquistas.cfg.
## Classe estática, como o GameState: não precisa de nó nem de Autoload.

const ARQUIVO: String = "user://conquistas.cfg"

static var total_bilas: int = 0
static var melhor_tempo: Array[float] = [0.0, 0.0, 0.0]   ## por dificuldade; 0 = ainda sem recorde
static var maior_sequencia: int = 0

static var _carregado: bool = false


static func carregar() -> void:
	if _carregado:
		return
	_carregado = true
	var arquivo := ConfigFile.new()
	if arquivo.load(ARQUIVO) != OK:
		return                                  # primeira vez: ainda não existe arquivo
	total_bilas = int(arquivo.get_value("geral", "total_bilas", 0))
	maior_sequencia = int(arquivo.get_value("tiro_ao_alvo", "maior_sequencia", 0))
	for i in melhor_tempo.size():
		melhor_tempo[i] = float(arquivo.get_value("velocidade", "melhor_tempo_%d" % i, 0.0))


static func salvar() -> void:
	var arquivo := ConfigFile.new()
	arquivo.set_value("geral", "total_bilas", total_bilas)
	arquivo.set_value("tiro_ao_alvo", "maior_sequencia", maior_sequencia)
	for i in melhor_tempo.size():
		arquivo.set_value("velocidade", "melhor_tempo_%d" % i, melhor_tempo[i])
	arquivo.save(ARQUIVO)


static func registrar_bilas(quantidade: int) -> void:
	carregar()
	if quantidade <= 0:
		return
	total_bilas += quantidade
	salvar()


static func registrar_tempo(dificuldade: int, segundos: float) -> bool:
	## Devolve true se for um novo recorde.
	carregar()
	var atual := melhor_tempo[dificuldade]
	if atual > 0.0 and segundos >= atual:
		return false
	melhor_tempo[dificuldade] = segundos
	salvar()
	return true


static func registrar_sequencia(acertos: int) -> bool:
	## Devolve true se for um novo recorde.
	carregar()
	if acertos <= maior_sequencia:
		return false
	maior_sequencia = acertos
	salvar()
	return true


static func zerar() -> void:
	_carregado = true
	total_bilas = 0
	maior_sequencia = 0
	for i in melhor_tempo.size():
		melhor_tempo[i] = 0.0
	salvar()
