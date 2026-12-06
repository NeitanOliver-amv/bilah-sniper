class_name GameState
extends RefCounted
## Escolhas do jogador, guardadas entre as telas (menu -> partida).
## Usa variáveis estáticas, então NÃO precisa de Autoload: é só usar GameState.modo etc.

## Cor de cada skin: serve de plano B (se não houver sprite) e de cor do jogador no HUD.
const SKINS: Array[Color] = [Color.ORANGE, Color.MEDIUM_SPRING_GREEN, Color.HOT_PINK,
	Color.CRIMSON, Color.GREEN_YELLOW, Color.MEDIUM_PURPLE, Color.GOLD]
const NOMES_SKINS: Array[String] = ["Laranja", "Menta", "Rosa", "Vermelha", "Limão", "Violeta", "Âmbar"]

const PASTA_ARTE: String = "res://assets/art/"
const CENARIOS: Array[Dictionary] = [
	{"nome": "Areia", "arquivo": "cenario_areia.png", "escala": 1.5},
	{"nome": "Deserto", "arquivo": "cenario_deserto.png", "escala": 1.0},
]

static var configurada: bool = false   ## true quando a partida foi iniciada pelo menu
static var modo: String = "classico"
static var skin: int = 0
static var cenario: int = 0
static var aposta: int = 3
static var dificuldade: int = 0           ## Velocidade: 0 = padrão, 1 = desafio (limite de jogadas), 2 = sem parar
static var volume: float = 1.0


static func skin_do_adversario() -> int:
	return (skin + 1) % SKINS.size()


static func _carregar(arquivo: String) -> Texture2D:
	# Devolve null se o arquivo não existir: o jogo então usa o desenho provisório.
	var caminho := PASTA_ARTE + arquivo
	if ResourceLoader.exists(caminho):
		return load(caminho) as Texture2D
	return null


static func textura_skin(indice: int) -> Texture2D:
	return _carregar("bilas/bila_%d.png" % indice)


static func textura_alvo() -> Texture2D:
	return _carregar("bilas/bila_alvo.png")


static func textura_cenario() -> Texture2D:
	var arquivo: String = CENARIOS[cenario]["arquivo"]
	return _carregar(arquivo)


static func escala_cenario() -> float:
	var escala: float = CENARIOS[cenario]["escala"]
	return escala
