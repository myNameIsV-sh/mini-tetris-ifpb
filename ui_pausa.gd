class_name UiPausa
extends Control

## Tela de pausa (REQ-04): Continuar, Reiniciar, Configurações,
## Menu inicial e Sair do jogo.
## Construída por código, sem depender do editor de cenas.

signal retomar_solicitado
signal reiniciar_solicitado
signal configuracoes_solicitado
signal menu_inicial_solicitado
signal sair_solicitado

var _botao_continuar: Button = null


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
	if _botao_continuar != null:
		_botao_continuar.grab_focus()


func _construir() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.15686275, 0.15686275, 0.15686275, 0.85)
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
	titulo.text = "PAUSA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	vbox.add_child(titulo)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(espaco)

	_botao_continuar = Button.new()
	_botao_continuar.text = "Continuar"
	_botao_continuar.custom_minimum_size = Vector2(170, 30)
	_botao_continuar.pressed.connect(func() -> void: retomar_solicitado.emit())
	vbox.add_child(_botao_continuar)

	var botao_reiniciar := Button.new()
	botao_reiniciar.text = "Reiniciar"
	botao_reiniciar.custom_minimum_size = Vector2(170, 30)
	botao_reiniciar.pressed.connect(func() -> void: reiniciar_solicitado.emit())
	vbox.add_child(botao_reiniciar)

	var botao_config := Button.new()
	botao_config.text = "Configurações"
	botao_config.custom_minimum_size = Vector2(170, 30)
	botao_config.pressed.connect(func() -> void: configuracoes_solicitado.emit())
	vbox.add_child(botao_config)

	var botao_menu := Button.new()
	botao_menu.text = "Menu inicial"
	botao_menu.custom_minimum_size = Vector2(170, 30)
	botao_menu.pressed.connect(func() -> void: menu_inicial_solicitado.emit())
	vbox.add_child(botao_menu)

	var botao_sair := Button.new()
	botao_sair.text = "Sair do jogo"
	botao_sair.custom_minimum_size = Vector2(170, 30)
	botao_sair.pressed.connect(func() -> void: sair_solicitado.emit())
	vbox.add_child(botao_sair)


func _full_rect(no: Control) -> void:
	no.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
