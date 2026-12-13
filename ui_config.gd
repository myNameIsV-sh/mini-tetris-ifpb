class_name UiConfig
extends Control

## Tela de configurações (REQ-11 e REQ-12):
## - sliders de volume Master e SFX aplicados em tempo real;
## - remapeamento das 5 ações do jogo com detecção de conflito.
## Construída por código, sem depender do editor de cenas.

signal fechado

var _sliders: Dictionary = {}
var _porcentagens: Dictionary = {}
var _botoes_acao: Dictionary = {}
var _aviso: Label
var _botao_substituir: Button

var _capturando: String = ""
var _pendente_acao: String = ""
var _pendente_tecla: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	var tema := Theme.new()
	tema.default_font_size = 13
	theme = tema

	_construir()


func abrir() -> void:
	_cancelar_captura()
	_sincronizar()
	visible = true
	var slider: HSlider = _sliders.get("master")
	if slider != null:
		slider.grab_focus()


func fechar() -> void:
	visible = false
	fechado.emit()


func esta_aberto() -> bool:
	return visible


# --- Captura de teclas (REQ-11) ---
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo):
		return

	if _capturando != "":
		get_viewport().set_input_as_handled()
		var tecla: int = event.keycode
		if tecla == KEY_NONE:
			tecla = event.physical_keycode
		if tecla == KEY_ESCAPE:
			# Durante a captura, Esc apenas cancela (não fecha a tela).
			_cancelar_captura()
			_sincronizar()
			return
		_aplicar_remap(tecla)
		return

	if event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fechar()


func _aplicar_remap(tecla: int) -> void:
	var acao := _capturando
	var erro := Configuracoes.remapear(acao, tecla)

	if erro == OK:
		_cancelar_captura()
		_sincronizar()
		return

	if erro == ERR_ALREADY_IN_USE:
		# TA-11.2: avisa o conflito e não permite duplicidade silenciosa.
		var conflito := Configuracoes.tecla_ja_usada(acao, tecla)
		_pendente_acao = acao
		_pendente_tecla = tecla
		_aviso.text = "Tecla já usada por '%s'. Escolha outra ou clique em Substituir." % [
			Configuracoes.NOMES_ACOES.get(conflito, conflito)
		]
		_botao_substituir.visible = true
		return

	_aviso.text = "Não foi possível remapear essa ação."


func _ao_substituir() -> void:
	if _pendente_acao.is_empty():
		return

	if Configuracoes.remapear(_pendente_acao, _pendente_tecla, true) == OK:
		_aviso.text = ""
		_botao_substituir.visible = false
		_pendente_acao = ""
		_pendente_tecla = -1
		_cancelar_captura()
		_sincronizar()


func _ao_clicar_acao(acao: String) -> void:
	_capturando = acao
	_pendente_acao = ""
	_pendente_tecla = -1
	_aviso.text = ""
	_botao_substituir.visible = false
	_sincronizar()


func _cancelar_captura() -> void:
	_capturando = ""


# --- Sincronização visual com a Configuracoes ---
func _sincronizar() -> void:
	var slider_master: HSlider = _sliders.get("master")
	if slider_master != null:
		slider_master.value = Configuracoes.volume_master
	var slider_sfx: HSlider = _sliders.get("sfx")
	if slider_sfx != null:
		slider_sfx.value = Configuracoes.volume_sfx

	for acao in Configuracoes.ACOES:
		var botao: Button = _botoes_acao.get(acao)
		if botao == null:
			continue
		if acao == _capturando:
			botao.text = "Pressione uma tecla..."
		else:
			var tecla: int = int(Configuracoes.mapeamento.get(
				acao, Configuracoes.MAPEAMENTO_PADRAO[acao]
			))
			botao.text = OS.get_keycode_string(tecla)


# --- Construção da tela ---
func _construir() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.72)
	add_child(fundo)
	_full_rect(fundo)

	var centro := CenterContainer.new()
	add_child(centro)
	_full_rect(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(272, 0)
	centro.add_child(painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	painel.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "CONFIGURAÇÕES"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 16)
	vbox.add_child(titulo)

	_criar_linha_volume(vbox, "master", "Master")
	_criar_linha_volume(vbox, "sfx", "SFX")

	var subtitulo := Label.new()
	subtitulo.text = "CONTROLES"
	subtitulo.add_theme_font_size_override("font_size", 13)
	vbox.add_child(subtitulo)

	for acao in Configuracoes.ACOES:
		_criar_linha_acao(vbox, acao)

	# Aviso de conflito + substituição confirmada (TA-11.2).
	var linha_aviso := HBoxContainer.new()
	linha_aviso.add_theme_constant_override("separation", 6)
	vbox.add_child(linha_aviso)

	_aviso = Label.new()
	_aviso.text = ""
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aviso.add_theme_color_override("font_color", Color(1, 0.55, 0.55))
	_aviso.custom_minimum_size = Vector2(0, 46)
	linha_aviso.add_child(_aviso)

	_botao_substituir = Button.new()
	_botao_substituir.text = "Substituir"
	_botao_substituir.visible = false
	_botao_substituir.pressed.connect(_ao_substituir)
	linha_aviso.add_child(_botao_substituir)

	var linha_voltar := HBoxContainer.new()
	linha_voltar.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_voltar.add_theme_constant_override("separation", 8)
	vbox.add_child(linha_voltar)

	var botao_voltar := Button.new()
	botao_voltar.text = "Voltar"
	botao_voltar.pressed.connect(fechar)
	linha_voltar.add_child(botao_voltar)


func _criar_linha_volume(vbox: VBoxContainer, id: String, rotulo: String) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	vbox.add_child(linha)

	var texto := Label.new()
	texto.text = rotulo
	texto.custom_minimum_size = Vector2(48, 0)
	linha.add_child(texto)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(120, 0)
	linha.add_child(slider)

	var porcentagem := Label.new()
	porcentagem.custom_minimum_size = Vector2(42, 0)
	porcentagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(porcentagem)

	# TA-12.1: o valor é aplicado no AudioServer durante o arrasto.
	slider.value_changed.connect(func(valor: float) -> void:
		if id == "master":
			Configuracoes.definir_volume_master(valor)
		else:
			Configuracoes.definir_volume_sfx(valor)
		porcentagem.text = "%d%%" % roundi(valor * 100)
	)

	_sliders[id] = slider
	_porcentagens[id] = porcentagem


func _criar_linha_acao(vbox: VBoxContainer, acao: String) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	vbox.add_child(linha)

	var texto := Label.new()
	texto.text = Configuracoes.NOMES_ACOES.get(acao, acao)
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(texto)

	var botao := Button.new()
	botao.custom_minimum_size = Vector2(128, 0)
	botao.pressed.connect(_ao_clicar_acao.bind(acao))
	linha.add_child(botao)
	_botoes_acao[acao] = botao


func _full_rect(no: Control) -> void:
	no.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
