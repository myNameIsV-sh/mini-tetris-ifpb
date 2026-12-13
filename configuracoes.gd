class_name Configuracoes

## Configurações persistidas do jogo:
## - volume Master e SFX em tempo real (REQ-12);
## - remapeamento de controles com prevenção de conflitos (REQ-11).
## Grava em user://configuracoes.cfg via ConfigFile; arquivo ausente ou
## corrompido cai nos padrões sem nunca travar a aplicação.
## Uso estático (não é autoload) para ficar disponível nos testes
## headless executados com `--script`.

const CAMINHO: String = "user://configuracoes.cfg"
const BUS_SFX: String = "SFX"
const VOLUME_MINIMO_DB: float = -80.0

## Ações remapeáveis do jogo (REQ-11).
const ACOES: Array[String] = [
	"mover_esquerda", "mover_direita", "mover_baixo", "rotacionar", "pausa"
]

const MAPEAMENTO_PADRAO: Dictionary = {
	"mover_esquerda": KEY_LEFT,
	"mover_direita": KEY_RIGHT,
	"mover_baixo": KEY_DOWN,
	"rotacionar": KEY_UP,
	"pausa": KEY_ESCAPE,
}

const NOMES_ACOES: Dictionary = {
	"mover_esquerda": "Mover Esquerda",
	"mover_direita": "Mover Direita",
	"mover_baixo": "Soft Drop",
	"rotacionar": "Rotacionar",
	"pausa": "Pausa",
}

static var volume_master: float = 1.0
static var volume_sfx: float = 1.0
## ação -> tecla (Key como int)
static var mapeamento: Dictionary = {}

static var _inicializado: bool = false


## Idempotente; chamada no _ready da cena principal antes de qualquer input.
static func inicializar() -> void:
	if _inicializado:
		return
	_inicializado = true
	_carregar()
	_criar_bus_sfx()
	aplicar_volumes()
	aplicar_mapeamento()


static func _carregar() -> void:
	mapeamento.clear()
	for acao in ACOES:
		mapeamento[acao] = MAPEAMENTO_PADRAO[acao]
	volume_master = 1.0
	volume_sfx = 1.0

	var cfg := ConfigFile.new()
	if cfg.load(CAMINHO) != OK:
		# Arquivo ausente ou corrompido -> padrões de fábrica (REQ-11/12).
		return

	volume_master = clampf(float(cfg.get_value("audio", "master", 1.0)), 0.0, 1.0)
	volume_sfx = clampf(float(cfg.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
	for acao in ACOES:
		if cfg.has_section_key("teclas", acao):
			mapeamento[acao] = int(cfg.get_value("teclas", acao))


static func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", volume_master)
	cfg.set_value("audio", "sfx", volume_sfx)
	for acao in ACOES:
		cfg.set_value("teclas", acao, int(mapeamento.get(acao, MAPEAMENTO_PADRAO[acao])))
	var erro := cfg.save(CAMINHO)
	if erro != OK:
		push_warning("Configuracoes: não foi possível salvar (erro %d)." % erro)


# --- Volume (REQ-12) ---

static func definir_volume_master(valor: float) -> void:
	volume_master = clampf(valor, 0.0, 1.0)
	_aplicar_volume_bus(0, volume_master)
	salvar()


static func definir_volume_sfx(valor: float) -> void:
	volume_sfx = clampf(valor, 0.0, 1.0)
	var indice := AudioServer.get_bus_index(BUS_SFX)
	if indice >= 0:
		_aplicar_volume_bus(indice, volume_sfx)
	salvar()


static func aplicar_volumes() -> void:
	_aplicar_volume_bus(0, volume_master)
	var indice := AudioServer.get_bus_index(BUS_SFX)
	if indice >= 0:
		_aplicar_volume_bus(indice, volume_sfx)


static func _aplicar_volume_bus(indice: int, linear: float) -> void:
	var db: float = VOLUME_MINIMO_DB if linear <= 0.0 else linear_to_db(linear)
	AudioServer.set_bus_volume_db(indice, db)


static func _criar_bus_sfx() -> void:
	if AudioServer.get_bus_index(BUS_SFX) != -1:
		return
	AudioServer.add_bus()
	var indice := AudioServer.bus_count - 1
	AudioServer.set_bus_name(indice, BUS_SFX)
	AudioServer.set_bus_send(indice, "Master")


# --- Remapeamento de controles (REQ-11) ---

## Aplica o mapeamento atual no InputMap do motor.
static func aplicar_mapeamento() -> void:
	for acao in ACOES:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		InputMap.action_erase_events(acao)

		var tecla: int = int(mapeamento.get(acao, MAPEAMENTO_PADRAO[acao]))
		var evento := InputEventKey.new()
		evento.keycode = tecla
		evento.physical_keycode = tecla
		InputMap.action_add_event(acao, evento)


## Retorna a ação que já usa a tecla, ou "" se estiver livre.
static func tecla_ja_usada(acao: String, tecla: int) -> String:
	for outra in ACOES:
		if outra != acao and int(mapeamento.get(outra, MAPEAMENTO_PADRAO[outra])) == tecla:
			return outra
	return ""


## Remapeia uma ação e persiste o resultado (TA-11.1 / TA-11.2):
## - OK: aplicado;
## - ERR_INVALID_DATA: ação inexistente;
## - ERR_ALREADY_IN_USE: tecla já usada por outra ação e nada foi
##   alterado; chame de novo com substituir_conflito = true para a
##   substituição confirmada (as duas ações trocam de tecla, de modo que
##   nenhuma fica sem tecla nem com tecla duplicada).
static func remapear(acao: String, tecla: int, substituir_conflito: bool = false) -> Error:
	if acao not in ACOES:
		return ERR_INVALID_DATA

	var conflito := tecla_ja_usada(acao, tecla)
	if not conflito.is_empty():
		if not substituir_conflito:
			return ERR_ALREADY_IN_USE
		var tecla_antiga: int = int(mapeamento.get(acao, MAPEAMENTO_PADRAO[acao]))
		mapeamento[acao] = tecla
		mapeamento[conflito] = tecla_antiga
	else:
		mapeamento[acao] = tecla

	aplicar_mapeamento()
	salvar()
	return OK


## Restaura o mapeamento de fábrica.
static func restaurar_padrao() -> void:
	for acao in ACOES:
		mapeamento[acao] = MAPEAMENTO_PADRAO[acao]
	aplicar_mapeamento()
	salvar()
