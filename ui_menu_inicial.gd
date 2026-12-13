class_name UiMenuInicial
extends Control

## Tela inicial (REQ-01): botões Iniciar, Configurações e Sair.
## Nenhuma partida é iniciada a partir daqui; o jogo fica em espera.
## Construída por código, sem depender do editor de cenas.

signal iniciar_solicitado
signal configuracoes_solicitado
signal sair_solicitado

var _botao_iniciar: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	var tema := Theme.new()
	tema.default_font_size = 16
	theme = tema

	_construir()


func abrir() -> void:
	visible = true
	devolver_foco()


func fechar() -> void:
	visible = false


func devolver_foco() -> void:
	if _botao_iniciar != null:
		_botao_iniciar.grab_focus()


func _construir() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.15686275, 0.15686275, 0.15686275, 1)
	add_child(fundo)
	_full_rect(fundo)

	var centro := CenterContainer.new()
	add_child(centro)
	_full_rect(centro)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "MINI TETRIS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	vbox.add_child(titulo)

	var subtitulo := Label.new()
	subtitulo.text = "estudo de caso: Tetris (NES)"
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", 12)
	subtitulo.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	vbox.add_child(subtitulo)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 16)
	vbox.add_child(espaco)

	_botao_iniciar = Button.new()
	_botao_iniciar.text = "Iniciar"
	_botao_iniciar.custom_minimum_size = Vector2(170, 30)
	_botao_iniciar.pressed.connect(func() -> void: iniciar_solicitado.emit())
	vbox.add_child(_botao_iniciar)

	var botao_config := Button.new()
	botao_config.text = "Configurações"
	botao_config.custom_minimum_size = Vector2(170, 30)
	botao_config.pressed.connect(func() -> void: configuracoes_solicitado.emit())
	vbox.add_child(botao_config)

	var botao_sair := Button.new()
	botao_sair.text = "Sair"
	botao_sair.custom_minimum_size = Vector2(170, 30)
	botao_sair.pressed.connect(func() -> void: sair_solicitado.emit())
	vbox.add_child(botao_sair)


func _full_rect(no: Control) -> void:
	no.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
