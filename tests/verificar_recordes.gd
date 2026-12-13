extends SceneTree

## Verificação headless dos testes de aceitação do REQ-13.
## Fase 1: camada de dados (TA-13.1 a TA-13.4 + regra Top 5).
## Fase 2: integração com a cena principal (Game Over -> salvar -> recordes).
## Execução:
##   Godot --headless --path . --script res://tests/verificar_recordes.gd

var _falhas: Array[String] = []


func _init() -> void:
	Recordes.caminho = "user://recordes_teste.json"
	_limpar_arquivo()

	_verificar_propriedade_timer_paused()
	_teste_ta_13_1_salvamento_com_sucesso()
	_teste_ta_13_2_nome_vazio()
	_teste_ta_13_3_arquivo_ausente()
	_teste_ta_13_4_arquivo_corrompido()
	_teste_top_5()

	_limpar_arquivo()

	# Fase 2 roda no primeiro frame (é preciso o SceneTree ter root pronto).
	call_deferred("_teste_integracao_ui")


func _teste_ta_13_1_salvamento_com_sucesso() -> void:
	# TA-13.1: salvar "Ana" com 12.500 pontos e recarregar mantém o registro.
	_limpar_arquivo()
	var erro := Recordes.salvar_registro("Ana", 12500, 42, 7)
	_verificar(erro == OK, "TA-13.1: salvar deve retornar OK (recebido %d)" % erro)

	var registros := Recordes.carregar()
	_verificar(registros.size() == 1, "TA-13.1: deve haver 1 registro após salvar")
	if registros.size() == 1:
		_verificar(registros[0]["nome"] == "Ana", "TA-13.1: nome deve ser 'Ana'")
		_verificar(int(registros[0]["pontuacao"]) == 12500, "TA-13.1: pontuação deve ser 12500")
		_verificar(
			Recordes.formatar(registros[0]) == "Ana - 12.500",
			"TA-13.1: registro formatado deve ser 'Ana - 12.500' (recebido '%s')" % Recordes.formatar(registros[0])
		)


func _teste_ta_13_2_nome_vazio() -> void:
	# TA-13.2: nome vazio ou só espaços não grava e não gera erro de execução.
	_limpar_arquivo()
	Recordes.salvar_registro("Ana", 100, 1, 1)

	var erro_vazio := Recordes.salvar_registro("", 999, 9, 9)
	var erro_espacos := Recordes.salvar_registro("   ", 999, 9, 9)
	_verificar(erro_vazio == ERR_INVALID_DATA, "TA-13.2: nome vazio deve retornar ERR_INVALID_DATA")
	_verificar(erro_espacos == ERR_INVALID_DATA, "TA-13.2: nome só com espaços deve retornar ERR_INVALID_DATA")

	var registros := Recordes.carregar()
	_verificar(
		registros.size() == 1 and registros[0]["nome"] == "Ana",
		"TA-13.2: nenhum registro sem nome deve ser gravado"
	)


func _teste_ta_13_3_arquivo_ausente() -> void:
	# TA-13.3: arquivo deletado -> lista vazia, sem travar, e pode salvar depois.
	_limpar_arquivo()
	_verificar(not FileAccess.file_exists(Recordes.caminho), "TA-13.3: pré-condição, arquivo ausente")

	var registros := Recordes.carregar()
	_verificar(registros is Array and registros.is_empty(), "TA-13.3: arquivo ausente deve retornar lista vazia")

	var erro := Recordes.salvar_registro("Ana", 500, 3, 2)
	_verificar(erro == OK, "TA-13.3: salvar após arquivo ausente deve funcionar")
	_verificar(Recordes.carregar().size() == 1, "TA-13.3: registro deve persistir após recarregar")


func _teste_ta_13_4_arquivo_corrompido() -> void:
	# TA-13.4: JSON inválido -> lista vazia sem crash e novo salvamento funciona.
	_limpar_arquivo()
	_escrever_bruto("{ isto não é um JSON válido !!!")
	_verificar(FileAccess.file_exists(Recordes.caminho), "TA-13.4: pré-condição, arquivo corrompido existe")

	var registros := Recordes.carregar()
	_verificar(registros is Array and registros.is_empty(), "TA-13.4: arquivo corrompido deve retornar lista vazia")

	var erro := Recordes.salvar_registro("Ana", 750, 5, 3)
	_verificar(erro == OK, "TA-13.4: salvar após arquivo corrompido deve funcionar")
	var depois := Recordes.carregar()
	_verificar(
		depois.size() == 1 and depois[0]["nome"] == "Ana",
		"TA-13.4: novo registro deve ser gravado e legível"
	)

	# Estrutura com tipos inválidos: registros quebrados são descartados.
	_escrever_bruto(JSON.stringify({
		"versao": 1,
		"registros": [
			{"nome": 123, "pontuacao": "abc"},
			"lixo",
			{"nome": "Bo", "pontuacao": 42}
		]
	}))
	var parcial := Recordes.carregar()
	_verificar(
		parcial.size() == 1 and parcial[0]["nome"] == "Bo",
		"TA-13.4: registros com tipos inválidos devem ser descartados individualmente"
	)


func _teste_top_5() -> void:
	# Regra de negócio escolhida: apenas os 5 melhores placares são mantidos.
	_limpar_arquivo()
	for i in range(7):
		var erro := Recordes.salvar_registro("Jogador %d" % i, (i + 1) * 100, 0, 0)
		_verificar(erro == OK, "TOP5: salvar deve funcionar (registro %d)" % i)

	var registros := Recordes.carregar()
	_verificar(registros.size() == 5, "TOP5: devem permanecer apenas 5 registros (recebido %d)" % registros.size())
	if registros.size() == 5:
		_verificar(int(registros[0]["pontuacao"]) == 700, "TOP5: maior pontuação deve ficar em 1º")
		_verificar(int(registros[4]["pontuacao"]) == 300, "TOP5: 5º lugar deve ser 300 (descarta 100 e 200)")


func _teste_integracao_ui() -> void:
	print("--- Fase 2: integração com a cena principal ---")
	_limpar_arquivo()

	var cena: Variant = load("res://main.tscn").instantiate()
	root.add_child(cena)

	# Partida simulada com pontuação de uma partida real.
	cena.pontuacao = 12500
	cena.linhas_totais = 42
	cena.nivel_atual = 7
	cena._game_over()

	_verificar(cena.partida_encerrada, "UI: partida deve ficar encerrada no Game Over")
	_verificar(cena.ui_recordes._caixa_game_over.visible, "UI: overlay de Game Over deve ficar visível")
	_verificar(
		cena.ui_recordes._resumo.text.contains("12.500"),
		"UI: resumo deve exibir a pontuação formatada"
	)

	# TA-13.2 pela UI: nome vazio bloqueado com aviso e nada gravado.
	cena.ui_recordes._campo_nome.text = "   "
	cena.ui_recordes._salvar()
	_verificar(
		cena.ui_recordes._aviso.text.contains("Informe um nome"),
		"UI: aviso de nome vazio deve ser exibido"
	)
	_verificar(Recordes.carregar().is_empty(), "UI: nada deve ser gravado com nome vazio")

	# TA-13.1 pela UI: nome válido grava e aparece na tela de recordes.
	cena.ui_recordes._campo_nome.text = "Ana"
	cena.ui_recordes._salvar()
	_verificar(
		cena.ui_recordes._confirmacao.text.contains("Recorde salvo"),
		"UI: confirmação de salvamento deve ser exibida"
	)
	var registros: Variant = Recordes.carregar()
	_verificar(registros.size() == 1, "UI: registro deve persistir após salvar pela UI")
	if registros.size() == 1:
		_verificar(
			Recordes.formatar(registros[0]) == "Ana - 12.500",
			"UI: registro deve ser 'Ana - 12.500' (recebido '%s')" % Recordes.formatar(registros[0])
		)

	# Tela de recordes lista o registro salvo.
	cena.ui_recordes.abrir_recordes()
	var textos: Array = []
	for filho in cena.ui_recordes._lista.get_children():
		if filho is Label:
			textos.append(filho.text)
	_verificar(
		textos.size() == 1 and str(textos[0]).contains("1. Ana - 12.500"),
		"UI: tela de recordes deve listar '1. Ana - 12.500' (recebido %s)" % str(textos)
	)

	# Fechar a tela com partida encerrada não retoma a queda.
	var timer_antes: bool = cena.drop_timer.paused
	cena.ui_recordes.fechar_recordes()
	_verificar(not cena.ui_recordes.esta_aberto(), "UI: tela de recordes deve fechar")
	_verificar(cena.drop_timer.paused == timer_antes, "UI: timer não deve ser retomado com partida encerrada")

	# Gate de controles após Game Over.
	var pos_antes: Vector2i = cena.pos_atual
	cena._unhandled_input(_tecla(KEY_LEFT))
	_verificar(cena.pos_atual == pos_antes, "UI: controles devem ficar bloqueados após Game Over")

	# Botão "Jogar novamente" emite o sinal (desconecta o handler de recarga
	# da cena para o teste não recarregar a cena principal).
	cena.ui_recordes.reinicio_solicitado.disconnect(Callable(cena, "_reiniciar_partida"))
	var ctx := {"reiniciou": false}
	cena.ui_recordes.reinicio_solicitado.connect(func() -> void: ctx["reiniciou"] = true)
	for botao in _botoes(cena.ui_recordes):
		if botao.text == "Jogar novamente":
			botao.pressed.emit()
	_verificar(ctx["reiniciou"] == true, "UI: botão 'Jogar novamente' deve emitir reinicio_solicitado")

	# Botão "Menu inicial" (REQ-05): volta ao menu sem recarregar a cena.
	var ctx_menu := {"menu": false}
	cena.ui_recordes.menu_inicial_solicitado.connect(func() -> void: ctx_menu["menu"] = true)
	var achou_menu := false
	for botao in _botoes(cena.ui_recordes):
		if botao.text == "Menu inicial":
			achou_menu = true
			botao.pressed.emit()
	_verificar(achou_menu, "UI: botão 'Menu inicial' deve existir no fim de jogo")
	_verificar(ctx_menu["menu"] == true, "UI: botão 'Menu inicial' deve emitir menu_inicial_solicitado")

	cena.free()
	_limpar_arquivo()
	_finalizar()


func _verificar_propriedade_timer_paused() -> void:
	# Smoke check: a UI pausa/retoma o DropTimer por Timer.paused (Godot 4).
	var timer := Timer.new()
	timer.paused = true
	_verificar(timer.paused, "Timer.paused deve existir para pausar a queda com a tela de recordes aberta")
	timer.free()


func _botoes(no: Node) -> Array:
	var achados: Array = []
	if no is Button:
		achados.append(no)
	for filho in no.get_children():
		achados.append_array(_botoes(filho))
	return achados


func _tecla(codigo: Key) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento


func _verificar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("OK: " + descricao)
	else:
		_falhas.append(descricao)
		printerr("ERRO: " + descricao)


func _finalizar() -> void:
	if _falhas.is_empty():
		print("RESULTADO: TODOS OS TESTES PASSARAM (TA-13.1 a TA-13.4 + integração).")
		quit(0)
	else:
		for falha in _falhas:
			printerr("FALHA: " + falha)
		printerr("RESULTADO: %d teste(s) falharam." % _falhas.size())
		quit(1)


func _escrever_bruto(conteudo: String) -> void:
	var arquivo := FileAccess.open(Recordes.caminho, FileAccess.WRITE)
	if arquivo == null:
		_falhas.append("Não foi possível preparar o arquivo de teste (erro %d)" % FileAccess.get_open_error())
		return
	arquivo.store_string(conteudo)
	arquivo.close()


func _limpar_arquivo() -> void:
	if FileAccess.file_exists(Recordes.caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Recordes.caminho))
