class_name UiRecordes
extends Control

## UI da persistência de recordes (REQ-05/REQ-13):
## - overlay de fim de jogo (GAME OVER ou VITÓRIA) com resumo, campo de
##   nome, salvamento, "Jogar novamente", "Menu inicial" e recordes;
## - tela de recordes (TOP 5) acessível pelo botão ou pela tecla F1.

signal reinicio_solicitado
signal menu_inicial_solicitado

var drop_timer: Timer = null
var jogo_encerrado: bool = false

var _pontuacao: int = 0
var _linhas: int = 0
var _nivel: int = 0

var _caixa_game_over: Control
var _caixa_recordes: Control
var _campo_nome: LineEdit
var _botao_salvar: Button
var _aviso: Label
var _confirmacao: Label
var _titulo: Label
var _resumo: Label
var _lista: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tema := Theme.new()
	tema.default_font_size = 14
	theme = tema

	_construir_game_over()
	# Construído por último para renderizar acima do Game Over.
	_construir_recordes()


func definir_timer_queda(timer: Timer) -> void:
	drop_timer = timer


func esta_aberto() -> bool:
	return _caixa_recordes.visible


func mostrar_game_over(pontuacao: int, linhas: int, nivel: int, modo: int) -> void:
	# Derrota (fim de jogo por bloqueio do tabuleiro).
	_mostrar_fim("GAME OVER", pontuacao, linhas, nivel, modo)


func mostrar_vitoria(pontuacao: int, linhas: int, nivel: int, modo: int) -> void:
	# Vitória (B-Type com 25 linhas limpas).
	_mostrar_fim("VITÓRIA", pontuacao, linhas, nivel, modo)


func _mostrar_fim(titulo: String, pontuacao: int, linhas: int, nivel: int, modo: int) -> void:
	_pontuacao = pontuacao
	_linhas = linhas
	_nivel = nivel
	jogo_encerrado = true

	_titulo.text = titulo
	_campo_nome.text = ""
	_aviso.text = ""
	_confirmacao.text = ""
	_botao_salvar.disabled = false
	_resumo.text = "Modo: %s\nNível: %02d\nLinhas: %03d\nPontuação: %s" % [
		"A-TYPE" if modo == 0 else "B-TYPE",
		_nivel, _linhas, Recordes.formatar_pontuacao(_pontuacao)
	]

	_caixa_game_over.visible = true
	_campo_nome.grab_focus()


func fechar_fim() -> void:
	# Fecha o fim de jogo (ex.: voltar ao menu inicial sem recarregar).
	_caixa_game_over.visible = false
	jogo_encerrado = false


func abrir_recordes() -> void:
	_atualizar_lista()
	_caixa_recordes.visible = true
	if not jogo_encerrado and drop_timer != null:
		drop_timer.paused = true


func fechar_recordes() -> void:
	_caixa_recordes.visible = false
	if not jogo_encerrado and drop_timer != null:
		drop_timer.paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		if _caixa_recordes.visible:
			fechar_recordes()
		else:
			abrir_recordes()
		get_viewport().set_input_as_handled()


func _salvar() -> void:
	var erro := Recordes.salvar_registro(_campo_nome.text, _pontuacao, _linhas, _nivel)

	if erro == ERR_INVALID_DATA:
		# TA-13.2: nome vazio/apenas espaços não é gravado.
		_aviso.text = "Informe um nome para salvar o recorde."
		_confirmacao.text = ""
		_campo_nome.grab_focus()
		return

	if erro != OK:
		_aviso.text = "Não foi possível salvar o recorde."
		_confirmacao.text = ""
		return

	_aviso.text = ""
	_confirmacao.text = "Recorde salvo!"
	_botao_salvar.disabled = true


func _ao_submeter_nome(_texto: String) -> void:
	_salvar()


func _atualizar_lista() -> void:
	for filho in _lista.get_children():
		filho.free()

	var registros := Recordes.carregar()
	if registros.is_empty():
		var vazio := Label.new()
		vazio.text = "Nenhum recorde salvo."
		vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lista.add_child(vazio)
		return

	for i in range(registros.size()):
		var linha := Label.new()
		linha.text = "%d. %s" % [i + 1, Recordes.formatar(registros[i])]
		linha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lista.add_child(linha)


func _construir_game_over() -> void:
	_caixa_game_over = _criar_caixa(Color(0, 0, 0, 0.72))
	_caixa_game_over.name = "CaixaGameOver"

	var centro := CenterContainer.new()
	_caixa_game_over.add_child(centro)
	_full_rect(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(250, 0)
	centro.add_child(painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	painel.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "GAME OVER"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 18)
	vbox.add_child(titulo)
	_titulo = titulo

	_resumo = Label.new()
	_resumo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_resumo)

	var linha_nome := HBoxContainer.new()
	linha_nome.add_theme_constant_override("separation", 6)
	vbox.add_child(linha_nome)

	_campo_nome = LineEdit.new()
	_campo_nome.placeholder_text = "Seu nome"
	_campo_nome.max_length = 16
	_campo_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_campo_nome.text_submitted.connect(_ao_submeter_nome)
	linha_nome.add_child(_campo_nome)

	_botao_salvar = Button.new()
	_botao_salvar.text = "Salvar"
	_botao_salvar.pressed.connect(_salvar)
	linha_nome.add_child(_botao_salvar)

	_aviso = Label.new()
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_color_override("font_color", Color(1, 0.5, 0.5))
	_aviso.custom_minimum_size = Vector2(0, 18)
	vbox.add_child(_aviso)

	_confirmacao = Label.new()
	_confirmacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirmacao.add_theme_color_override("font_color", Color(0.55, 1, 0.55))
	_confirmacao.custom_minimum_size = Vector2(0, 18)
	vbox.add_child(_confirmacao)

	var linha_acoes := HBoxContainer.new()
	linha_acoes.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_acoes.add_theme_constant_override("separation", 8)
	vbox.add_child(linha_acoes)

	var botao_recordes := Button.new()
	botao_recordes.text = "Ver recordes"
	botao_recordes.pressed.connect(abrir_recordes)
	linha_acoes.add_child(botao_recordes)

	var linha_fim := HBoxContainer.new()
	linha_fim.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_fim.add_theme_constant_override("separation", 8)
	vbox.add_child(linha_fim)

	var botao_reiniciar := Button.new()
	botao_reiniciar.text = "Jogar novamente"
	botao_reiniciar.pressed.connect(func() -> void: reinicio_solicitado.emit())
	linha_fim.add_child(botao_reiniciar)

	var botao_menu := Button.new()
	botao_menu.text = "Menu inicial"
	botao_menu.pressed.connect(func() -> void: menu_inicial_solicitado.emit())
	linha_fim.add_child(botao_menu)


func _construir_recordes() -> void:
	_caixa_recordes = _criar_caixa(Color(0, 0, 0, 0.8))
	_caixa_recordes.name = "CaixaRecordes"

	var centro := CenterContainer.new()
	_caixa_recordes.add_child(centro)
	_full_rect(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(250, 0)
	centro.add_child(painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	painel.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "RECORDES (TOP 5)"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 18)
	vbox.add_child(titulo)

	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 4)
	vbox.add_child(_lista)

	var linha_fechar := HBoxContainer.new()
	linha_fechar.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(linha_fechar)

	var botao_fechar := Button.new()
	botao_fechar.text = "Fechar"
	botao_fechar.pressed.connect(fechar_recordes)
	linha_fechar.add_child(botao_fechar)


func _criar_caixa(cor_fundo: Color) -> Control:
	var caixa := Control.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_STOP
	caixa.visible = false
	add_child(caixa)
	_full_rect(caixa)

	var fundo := ColorRect.new()
	fundo.color = cor_fundo
	caixa.add_child(fundo)
	_full_rect(fundo)
	return caixa


func _full_rect(no: Control) -> void:
	no.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
