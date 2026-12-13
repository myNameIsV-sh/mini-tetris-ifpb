class_name Partida

## Estado de sessão da partida (REQ-02, REQ-04 e REQ-05).
## Sobrevive ao reload da cena principal para que "Reiniciar" e
## "Jogar novamente" reiniciem com os mesmos modo, nível e garbage.
## Uso estático (não é autoload) para ficar disponível também nos
## testes headless executados com `--script`.

enum ProximoInicio { MENU, PARTIDA }

## Espelho de Main.ModoJogo (0 = A-TYPE, 1 = B-TYPE) para não criar
## dependência circular com a cena principal.
static var modo: int = 0
static var nivel_inicial: int = 0
static var altura_garbage: int = 0
static var proximo_inicio: int = ProximoInicio.MENU


## Guarda os parâmetros escolhidos na tela de seleção (REQ-02).
static func definir_partida(modo_: int, nivel_: int, garbage_: int) -> void:
	modo = clampi(modo_, 0, 1)
	nivel_inicial = clampi(nivel_, 0, 19)
	altura_garbage = clampi(garbage_, 0, 5)


## Próximo reload da cena inicia uma partida com os parâmetros atuais.
static func reiniciar_para_partida() -> void:
	proximo_inicio = ProximoInicio.PARTIDA


## Próximo reload da cena volta para o menu inicial (REQ-01).
static func reiniciar_para_menu() -> void:
	proximo_inicio = ProximoInicio.MENU
