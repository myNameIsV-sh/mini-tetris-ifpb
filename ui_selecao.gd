class_name UiSelecao
extends Control

## Tela de seleção de partida (REQ-02): modo A-Type/B-Type, nível inicial
## (0 a 19) e altura de garbage (0 a 5, apenas no B-Type). Os valores são
## validados aqui e emitidos prontos para iniciar a partida.
## Construída por código, sem depender do editor de cenas.

signal partida_confirmada(modo: int, nivel: int, garbage: int)
signal voltar_solicitado

const NIVEL_MIN: int = 0
const NIVEL_MAX: int = 19
const GARBAGE_MIN: int = 0
const GARBAGE_MAX: int = 5

var _modo: int = 0 # 0 = A-TYPE, 1 = B-TYPE
var _nivel: int = 0
var _garbage: int = 0

var _botao_a: Button = null
var _botao_b: Button = null
var _rotulo_nivel: Label = null
var _rotulo_garbage: Label = null
var _linha_garbage: HBoxContainer = null
var _botao_garbage_menos: Button = null
var _botao_garbage_mais: Button = null
var _botao_iniciar: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	var tema := Theme.new()
	tema.default_font_size = 14
	theme = tema

	_construir()
	_aplicar_limites()


func abrir() -> void:
	visible = true
	if _botao_a != null:
		_botao_a.grab_focus()


func fechar() -> void:
	visible = false


## Define os valores exibidos (vêm de Partida; sempre validados).
func definir_parametros(modo_: int, nivel_: int, garbage_: int) -> void:
	_modo = clampi(modo_, 0, 1)
	_nivel = clampi(nivel_, NIVEL_MIN, NIVEL_MAX)
	_garbage = clampi(garbage_, GARBAGE_MIN, GARBAGE_MAX)
	_atualizar()


# --- Interações ---
func _ao_escolher_modo(modo_: int) -> void:
	_modo = modo_
	_atualizar()


func _ajustar_nivel(delta: int) -> void:
	_nivel = clampi(_nivel + delta, NIVEL_MIN, NIVEL_MAX)
	_rotulo_nivel.text = "%02d" % _nivel


func _ajustar_garbage(delta: int) -> void:
	_garbage = clampi(_garbage + delta, GARBAGE_MIN, GARBAGE_MAX)
	_rotulo_garbage.text = "%d" % _garbage


func _ao_iniciar() -> void:
	partida_confirmada.emit(_modo, _nivel, _garbage)


func _ao_voltar() -> void:
	voltar_solicitado.emit()


# --- Atualização visual ---
func _atualizar() -> void:
	_botao_a.button_pressed = _modo == 0
	_botao_b.button_pressed = _modo == 1
	_rotulo_nivel.text = "%02d" % _nivel
	_rotulo_garbage.text = "%d" % _garbage
	_aplicar_limites()


func _aplicar_limites() -> void:
	# TA-02.1: no A-Type a opção de garbage fica desabilitada (valor efetivo 0).
	var habilitado := _modo == 1
	_botao_garbage_menos.disabled = not habilitado
	_botao_garbage_mais.disabled = not habilitado
	_linha_garbage.modulate = Color(1, 1, 1, 1) if habilitado else Color(1, 1, 1, 0.4)
	if not habilitado:
		_garbage = 0
		_rotulo_garbage.text = "0"


# --- Construção da tela ---
func _construir() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.15686275, 0.15686275, 0.15686275, 1)
	add_child(fundo)
	_full_rect(fundo)

	var centro := CenterContainer.new()
	add_child(centro)
	_full_rect(centro)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	centro.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "NOVA PARTIDA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 20)
	vbox.add_child(titulo)

	# --- Modo ---
	var linha_modo := HBoxContainer.new()
	linha_modo.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_modo.add_theme_constant_override("separation", 8)
	vbox.add_child(linha_modo)

	var rotulo_modo := Label.new()
	rotulo_modo.text = "MODO"
	rotulo_modo.custom_minimum_size = Vector2(70, 0)
	linha_modo.add_child(rotulo_modo)

	_botao_a = Button.new()
	_botao_a.text = "A-TYPE"
	_botao_a.toggle_mode = true
	_botao_a.custom_minimum_size = Vector2(78, 0)
	_botao_a.pressed.connect(_ao_escolher_modo.bind(0))
	linha_modo.add_child(_botao_a)

	_botao_b = Button.new()
	_botao_b.text = "B-TYPE"
	_botao_b.toggle_mode = true
	_botao_b.custom_minimum_size = Vector2(78, 0)
	_botao_b.pressed.connect(_ao_escolher_modo.bind(1))
	linha_modo.add_child(_botao_b)

	# --- Nível ---
	var linha_nivel := _criar_linha_ajuste("NÍVEL", _ajustar_nivel)
	vbox.add_child(linha_nivel)

	# --- Garbage (apenas B-Type) ---
	_linha_garbage = _criar_linha_ajuste("GARBAGE", _ajustar_garbage)
	vbox.add_child(_linha_garbage)

	# --- Ações ---
	var linha_acoes := HBoxContainer.new()
	linha_acoes.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_acoes.add_theme_constant_override("separation", 10)
	vbox.add_child(linha_acoes)

	_botao_iniciar = Button.new()
	_botao_iniciar.text = "Iniciar"
	_botao_iniciar.custom_minimum_size = Vector2(110, 30)
	_botao_iniciar.pressed.connect(_ao_iniciar)
	linha_acoes.add_child(_botao_iniciar)

	var botao_voltar := Button.new()
	botao_voltar.text = "Voltar"
	botao_voltar.custom_minimum_size = Vector2(110, 30)
	botao_voltar.pressed.connect(_ao_voltar)
	linha_acoes.add_child(botao_voltar)


func _criar_linha_ajuste(rotulo: String, ao_ajustar: Callable) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 8)

	var texto := Label.new()
	texto.text = rotulo
	texto.custom_minimum_size = Vector2(70, 0)
	linha.add_child(texto)

	var botao_menos := Button.new()
	botao_menos.text = "-"
	botao_menos.custom_minimum_size = Vector2(36, 0)
	botao_menos.pressed.connect(ao_ajustar.bind(-1))
	linha.add_child(botao_menos)

	var rotulo_valor := Label.new()
	rotulo_valor.text = "00"
	rotulo_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_valor.custom_minimum_size = Vector2(40, 0)
	linha.add_child(rotulo_valor)

	var botao_mais := Button.new()
	botao_mais.text = "+"
	botao_mais.custom_minimum_size = Vector2(36, 0)
	botao_mais.pressed.connect(ao_ajustar.bind(1))
	linha.add_child(botao_mais)

	if rotulo == "NÍVEL":
		_rotulo_nivel = rotulo_valor
	else:
		_rotulo_garbage = rotulo_valor
		_botao_garbage_menos = botao_menos
		_botao_garbage_mais = botao_mais

	return linha


func _full_rect(no: Control) -> void:
	no.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
