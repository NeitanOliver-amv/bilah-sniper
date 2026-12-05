class_name GameState
extends RefCounted
## Escolhas do jogador, guardadas entre as telas (menu -> partida).
## Usa variáveis estáticas, então NÃO precisa de Autoload: é só usar GameState.modo etc.
 
const SKINS: Array[Color] = [Color.ORANGE, Color.LIME_GREEN, Color.HOT_PINK,
	Color.MEDIUM_PURPLE, Color.GOLD]
const NOMES_SKINS: Array[String] = ["Laranja", "Verde", "Rosa", "Roxa", "Dourada"]
 
static var configurada: bool = false   ## true quando a partida foi iniciada pelo menu
static var modo: String = "classico"
static var skin: int = 0
static var cenario: int = 0
static var aposta: int = 3
static var dificuldade: int = 0           ## Velocidade: 0 = padrão, 1 = desafio (limite de jogadas), 2 = sem parar
static var volume: float = 1.0
 
 
static func skin_do_adversario() -> int:
	return (skin + 1) % SKINS.size()
 