extends SceneTree

## Verificação headless dos testes de aceitação de fluxo:
## REQ-01 (tela inicial), REQ-02 (seleção), REQ-04 (pausa),
## REQ-05 (encerramentos) e REQ-10 (derrota por spawn bloqueado).
## Execução:
##   Godot --headless --path . --script res://tests/verificar_fluxo.gd

var _falhas: Array[String] = []


func _init() -> void:
	# Roda no primeiro frame (é preciso o SceneTree ter root pronto).
	call_deferred("_iniciar")


func _iniciar() -> void:
	print("--- Fluxo: REQ-01/02/04/05/10 ---")
	_teste_ta_01_1_exibicao_inicial()
	_teste_ta_01_2_configuracoes_sem_partida()
	_teste_ta_02_1_a_type()
	_teste_ta_02_2_b_type()
	_teste_ta_02_3_limites()
	_teste_ta_04_1_pausa_e_congelamento()
	_teste_ta_04_2_retomada()
	_teste_ta_04_3_reinicio_na_pausa()
	_teste_ta_05_1_tela_game_over()
	_teste_ta_05_2_tela_vitoria()
	_teste_ta_05_3_jogar_novamente()
	_teste_ta_10_1_spawn_bloqueado()
	_teste_ta_10_2_spawn_tabuleiro_cheio()
	_finalizar()


# --- REQ-01: tela inicial ---
func _teste_ta_01_1_exibicao_inicial() -> void:
	# TA-01.1: ao abrir, a tela inicial exibe Iniciar e Configurações,
	# sem nenhuma partida ativa em segundo plano.
	var cena: Variant = _nova_cena(false)
	var textos := _textos_botoes(cena.ui_menu)

	_verificar(cena.ui_menu.visible, "TA-01.1: tela inicial visível ao abrir")
	_verificar(textos.has("Iniciar"), "TA-01.1: botão Iniciar presente")
	_verificar(textos.has("Configurações"), "TA-01.1: acesso às Configurações presente")
	_verificar(cena.estado == cena.EstadoJogo.MENU, "TA-01.1: estado em espera (MENU)")
	_verificar(cena.peca_atual == null, "TA-01.1: nenhuma partida em segundo plano")
	_verificar(cena.drop_timer.is_stopped(), "TA-01.1: queda parada no menu")

	cena.free()


func _teste_ta_01_2_configuracoes_sem_partida() -> void:
	# TA-01.2: Configurações abre a partir do menu sem iniciar partida.
	var cena: Variant = _nova_cena(false)

	var botao := _botao_por_texto(cena.ui_menu, "Configurações")
	_verificar(botao != null, "TA-01.2: botão Configurações encontrável")
	if botao != null:
		botao.pressed.emit()

	_verificar(cena.ui_config.esta_aberto(), "TA-01.2: tela de configurações aberta")
	_verificar(cena.estado == cena.EstadoJogo.MENU, "TA-01.2: nenhuma partida iniciada")
	_verificar(cena.peca_atual == null, "TA-01.2: sem peça em jogo")

	cena.ui_config.fechar()
	cena.free()


# --- REQ-02: seleção de modo/nível/garbage ---
func _teste_ta_02_1_a_type() -> void:
	# TA-02.1: A-Type nível 10 -> garbage não exigido e tabuleiro vazio.
	var cena: Variant = _nova_cena(false)
	cena.ui_menu.iniciar_solicitado.emit()
	_verificar(cena.estado == cena.EstadoJogo.SELECIONANDO, "TA-02.1: seleção aberta")

	var sel: Variant = cena.ui_selecao
	sel._ao_escolher_modo(0) # A-TYPE
	sel._nivel = 10
	sel._atualizar()
	_verificar(sel._botao_garbage_menos.disabled, "TA-02.1: garbage desabilitado no A-Type")

	var botao := _botao_por_texto(sel, "Iniciar")
	_verificar(botao != null, "TA-02.1: botão Iniciar da seleção presente")
	if botao != null:
		botao.pressed.emit()

	_verificar(cena.estado == cena.EstadoJogo.JOGANDO, "TA-02.1: partida iniciada")
	_verificar(cena.modo == 0, "TA-02.1: modo A-Type aplicado")
	_verificar(cena.nivel_atual == 10, "TA-02.1: inicia no nível 10")
	_verificar(_tabuleiro_vazio(cena.board), "TA-02.1: tabuleiro vazio")

	cena.free()


func _teste_ta_02_2_b_type() -> void:
	# TA-02.2: B-Type nível 5 garbage 3 -> 8 linhas de garbage na base.
	var cena: Variant = _nova_cena(false)
	cena.ui_menu.iniciar_solicitado.emit()

	var sel: Variant = cena.ui_selecao
	sel._ao_escolher_modo(1) # B-TYPE
	sel._nivel = 5
	sel._garbage = 3
	sel._atualizar()
	_verificar(not sel._botao_garbage_menos.disabled, "TA-02.2: garbage habilitado no B-Type")

	var botao := _botao_por_texto(sel, "Iniciar")
	if botao != null:
		botao.pressed.emit()

	_verificar(cena.estado == cena.EstadoJogo.JOGANDO, "TA-02.2: partida iniciada")
	_verificar(cena.modo == 1, "TA-02.2: modo B-Type aplicado")
	_verificar(cena.nivel_atual == 5, "TA-02.2: inicia no nível 5")
	var ocupadas := _contar_linhas_ocupadas(cena.board)
	_verificar(
		ocupadas == 8,
		"TA-02.2: 8 linhas de garbage pré-preenchidas (recebido %d)" % ocupadas
	)

	cena.free()


func _teste_ta_02_3_limites() -> void:
	# TA-02.3: nível aceita apenas 0..19 e garbage apenas 0..5.
	var cena: Variant = _nova_cena(false)
	cena.ui_menu.iniciar_solicitado.emit()
	var sel: Variant = cena.ui_selecao

	sel._ao_escolher_modo(1)
	sel._nivel = 19
	sel._ajustar_nivel(1)
	_verificar(sel._nivel == 19, "TA-02.3: nível não passa de 19")
	sel._nivel = 0
	sel._ajustar_nivel(-1)
	_verificar(sel._nivel == 0, "TA-02.3: nível não fica abaixo de 0")

	sel._garbage = 5
	sel._ajustar_garbage(1)
	_verificar(sel._garbage == 5, "TA-02.3: garbage não passa de 5")
	sel._garbage = 0
	sel._ajustar_garbage(-1)
	_verificar(sel._garbage == 0, "TA-02.3: garbage não fica abaixo de 0")

	cena.free()


# --- REQ-04: pausa ---
func _teste_ta_04_1_pausa_e_congelamento() -> void:
	# TA-04.1: Esc pausa, congela a queda e ignora movimentação/rotação.
	var cena: Variant = _nova_cena(true)
	cena._unhandled_input(_tecla(KEY_ESCAPE))

	_verificar(cena.estado == cena.EstadoJogo.PAUSADO, "TA-04.1: Esc pausa a partida")
	_verificar(cena.ui_pausa.visible, "TA-04.1: menu de pausa exibido")
	_verificar(cena.drop_timer.paused, "TA-04.1: queda congelada")

	var pos: Vector2i = cena.pos_atual
	var rot: int = cena.rotacao_atual
	cena._unhandled_input(_tecla(KEY_LEFT))
	cena._unhandled_input(_tecla(KEY_UP))
	_verificar(
		cena.pos_atual == pos and cena.rotacao_atual == rot,
		"TA-04.1: teclas de movimento/rotação ignoradas na pausa"
	)

	cena.free()


func _teste_ta_04_2_retomada() -> void:
	# TA-04.2: Continuar fecha o menu e a peça cai de onde parou.
	var cena: Variant = _nova_cena(true)
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_verificar(cena.estado == cena.EstadoJogo.PAUSADO, "TA-04.2: pré-condição pausado")

	var peca_ref: Variant = cena.peca_atual
	var pos: Vector2i = cena.pos_atual

	var botao := _botao_por_texto(cena.ui_pausa, "Continuar")
	_verificar(botao != null, "TA-04.2: botão Continuar presente")
	if botao != null:
		botao.pressed.emit()

	_verificar(cena.estado == cena.EstadoJogo.JOGANDO, "TA-04.2: retomado")
	_verificar(not cena.ui_pausa.visible, "TA-04.2: menu de pausa fechado")
	_verificar(not cena.drop_timer.paused, "TA-04.2: queda voltando a correr")
	_verificar(cena.peca_atual == peca_ref, "TA-04.2: mesma peça de antes da pausa")
	_verificar(cena.pos_atual == pos, "TA-04.2: mesma posição de antes da pausa")

	cena.free()


func _teste_ta_04_3_reinicio_na_pausa() -> void:
	# TA-04.3: pausado em B-Type nível 4 garbage 2 -> Reiniciar zera
	# pontuação/linhas e recria o tabuleiro com os mesmos parâmetros.
	var cena: Variant = _nova_cena(true, 1, 4, 2)
	cena.pontuacao = 999
	cena.linhas_totais = 7
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_verificar(cena.estado == cena.EstadoJogo.PAUSADO, "TA-04.3: pré-condição pausado")

	var botao := _botao_por_texto(cena.ui_pausa, "Reiniciar")
	_verificar(botao != null, "TA-04.3: botão Reiniciar presente na pausa")
	if botao != null:
		botao.pressed.emit()

	_verificar(cena.estado == cena.EstadoJogo.JOGANDO, "TA-04.3: partida reiniciada")
	_verificar(not cena.ui_pausa.visible, "TA-04.3: pausa fechada")
	_verificar(cena.pontuacao == 0, "TA-04.3: pontuação zerada")
	_verificar(cena.linhas_totais == 0, "TA-04.3: linhas zeradas")
	_verificar(
		cena.modo == 1 and cena.nivel_inicial == 4 and cena.altura_garbage == 2,
		"TA-04.3: mesmos modo/nível/garbage mantidos"
	)
	var ocupadas := _contar_linhas_ocupadas(cena.board)
	_verificar(
		ocupadas == 5,
		"TA-04.3: tabuleiro recriado com 5 linhas de garbage (recebido %d)" % ocupadas
	)
	_verificar(not cena.drop_timer.paused, "TA-04.3: queda desbloqueada")

	cena.free()


# --- REQ-05: encerramentos ---
func _teste_ta_05_1_tela_game_over() -> void:
	# TA-05.1: derrota mostra Game Over + resumo completo + botões.
	var cena: Variant = _nova_cena(true, 0, 3, 0)
	cena.pontuacao = 12500
	cena.linhas_totais = 12
	cena.nivel_atual = 3
	cena._game_over()

	_verificar(cena.estado == cena.EstadoJogo.FIM, "TA-05.1: estado Encerrado")
	_verificar(cena.ui_recordes._caixa_game_over.visible, "TA-05.1: tela de fim exibida")
	_verificar(
		cena.ui_recordes._titulo.text == "GAME OVER",
		"TA-05.1: mostra 'Game Over' (recebido '%s')" % cena.ui_recordes._titulo.text
	)

	var resumo: String = cena.ui_recordes._resumo.text
	_verificar(resumo.contains("A-TYPE"), "TA-05.1: resumo com modo")
	_verificar(resumo.contains("Nível: 03"), "TA-05.1: resumo com nível alcançado")
	_verificar(resumo.contains("Linhas: 012"), "TA-05.1: resumo com linhas limpas")
	_verificar(resumo.contains("12.500"), "TA-05.1: resumo com pontuação")

	var textos := _textos_botoes(cena.ui_recordes)
	_verificar(textos.has("Jogar novamente"), "TA-05.1: botão Jogar novamente")
	_verificar(textos.has("Menu inicial"), "TA-05.1: botão Menu inicial")

	var pos: Vector2i = cena.pos_atual
	cena._unhandled_input(_tecla(KEY_LEFT))
	_verificar(cena.pos_atual == pos, "TA-05.1: peças não movem após a derrota")

	cena.free()


func _teste_ta_05_2_tela_vitoria() -> void:
	# TA-05.2: B-Type com 25 linhas -> tela de vitória com resumo e botões.
	var cena: Variant = _nova_cena(true, 1, 5, 0)
	cena.pontuacao = 40000
	cena.linhas_totais = 25
	cena._verificar_vitoria_b_type()

	_verificar(cena.estado == cena.EstadoJogo.FIM, "TA-05.2: estado Encerrado")
	_verificar(cena.ui_recordes._caixa_game_over.visible, "TA-05.2: tela de fim exibida")
	_verificar(
		cena.ui_recordes._titulo.text == "VITÓRIA",
		"TA-05.2: mostra 'Vitória' (recebido '%s')" % cena.ui_recordes._titulo.text
	)

	var resumo: String = cena.ui_recordes._resumo.text
	_verificar(resumo.contains("B-TYPE"), "TA-05.2: resumo com modo")
	_verificar(resumo.contains("40.000"), "TA-05.2: resumo com pontuação")

	var textos := _textos_botoes(cena.ui_recordes)
	_verificar(textos.has("Jogar novamente"), "TA-05.2: botão Jogar novamente")
	_verificar(textos.has("Menu inicial"), "TA-05.2: botão Menu inicial")

	cena.free()


func _teste_ta_05_3_jogar_novamente() -> void:
	# TA-05.3: Jogar novamente recarrega e a nova partida nasce com as
	# mesmas configurações da anterior (mesmo sem reload real no teste).
	var cena: Variant = _nova_cena(true, 1, 4, 2)
	cena.pontuacao = 777
	var chamadas := {"recarregou": false}
	cena.acao_recarregar = func() -> void:
		chamadas["recarregou"] = true

	cena._game_over()
	var botao := _botao_por_texto(cena.ui_recordes, "Jogar novamente")
	_verificar(botao != null, "TA-05.3: botão Jogar novamente presente")
	if botao != null:
		botao.pressed.emit()

	_verificar(chamadas["recarregou"], "TA-05.3: Jogar novamente aciona o recarregamento")
	_verificar(
		Partida.proximo_inicio == Partida.ProximoInicio.PARTIDA,
		"TA-05.3: próximo carregamento inicia partida"
	)
	_verificar(
		Partida.modo == 1 and Partida.nivel_inicial == 4 and Partida.altura_garbage == 2,
		"TA-05.3: mesmas configurações preservadas"
	)

	cena.free()

	# Simula o carregamento: a nova cena inicia imediatamente zerada,
	# usando os parâmetros que "Jogar novamente" preservou em Partida.
	Partida.proximo_inicio = Partida.ProximoInicio.PARTIDA
	var cena2: Variant = load("res://main.tscn").instantiate()
	root.add_child(cena2)
	_verificar(cena2.estado == cena2.EstadoJogo.JOGANDO, "TA-05.3: nova partida inicia")
	_verificar(
		cena2.modo == 1 and cena2.nivel_inicial == 4 and cena2.altura_garbage == 2,
		"TA-05.3: nova partida com os mesmos parâmetros"
	)
	_verificar(cena2.pontuacao == 0 and cena2.linhas_totais == 0, "TA-05.3: pontuação zerada")
	cena2.free()


# --- REQ-10: derrota por spawn bloqueado ---
func _teste_ta_10_1_spawn_bloqueado() -> void:
	# TA-10.1: coluna central ocupada até a área de spawn -> nova peça
	# nasce colidindo e a partida encerra com Game Over.
	var cena: Variant = _nova_cena(true)
	for y in range(0, 4):
		for x in range(3, 7):
			cena.board[y][x] = "I"

	cena.proxima_peca = PecasTetromino.obter_peca("O")
	cena._spawn_nova_peca()

	_verificar(cena.partida_encerrada, "TA-10.1: spawn bloqueado encerra a partida")
	_verificar(cena.estado == cena.EstadoJogo.FIM, "TA-10.1: estado Encerrado")
	_verificar(
		cena.ui_recordes._titulo.text == "GAME OVER",
		"TA-10.1: exibe Game Over"
	)

	cena.free()


func _teste_ta_10_2_spawn_tabuleiro_cheio() -> void:
	# TA-10.2: matriz cheia até a borda superior -> a geração da próxima
	# peça colide/está fora dos limites válidos e encerra com Game Over.
	var cena: Variant = _nova_cena(true)
	for y in range(cena.GRID_HEIGHT):
		for x in range(cena.GRID_WIDTH):
			cena.board[y][x] = "I"

	cena.proxima_peca = PecasTetromino.obter_peca("T")
	cena._spawn_nova_peca()

	_verificar(cena.partida_encerrada, "TA-10.2: tabuleiro cheio encerra na hora")
	_verificar(cena.estado == cena.EstadoJogo.FIM, "TA-05/10.2: estado Encerrado")
	_verificar(
		cena.ui_recordes._caixa_game_over.visible,
		"TA-10.2: tela de Game Over exibida"
	)

	cena.free()


# --- Utilitários ---
## Cria a cena principal; `partida` força o início direto na partida e
## os parâmetros de modo/nível/garbage definem a partida (REQ-02/04).
func _nova_cena(partida: bool, modo: int = 0, nivel: int = 0, garbage: int = 0) -> Variant:
	if partida:
		Partida.definir_partida(modo, nivel, garbage)
		Partida.reiniciar_para_partida()
	else:
		Partida.reiniciar_para_menu()
	var cena: Variant = load("res://main.tscn").instantiate()
	root.add_child(cena)
	return cena


func _tecla(codigo: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.pressed = true
	return ev


func _botoes(no: Node) -> Array:
	var res: Array = []
	if no is Button:
		res.append(no)
	for filho in no.get_children():
		res.append_array(_botoes(filho))
	return res


func _textos_botoes(no: Node) -> Array:
	var textos: Array = []
	for botao in _botoes(no):
		textos.append(botao.text)
	return textos


func _botao_por_texto(no: Node, texto: String) -> Button:
	for botao in _botoes(no):
		if botao.text == texto:
			return botao
	return null


func _tabuleiro_vazio(board: Array) -> bool:
	for linha in board:
		for celula in linha:
			if not (celula is int and celula == 0):
				return false
	return true


func _contar_linhas_ocupadas(board: Array) -> int:
	var total := 0
	for linha in board:
		for celula in linha:
			if celula is String:
				total += 1
				break
	return total


func _verificar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("OK: " + descricao)
	else:
		_falhas.append(descricao)
		printerr("ERRO: " + descricao)


func _finalizar() -> void:
	Partida.reiniciar_para_menu()
	if _falhas.is_empty():
		print("RESULTADO: TODOS OS TESTES PASSARAM (TA-01 a TA-10 do fluxo).")
		quit(0)
	else:
		for falha in _falhas:
			printerr("FALHA: " + falha)
		printerr("RESULTADO: %d teste(s) falharam." % _falhas.size())
		quit(1)
