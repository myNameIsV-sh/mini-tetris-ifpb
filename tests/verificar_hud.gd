extends SceneTree

## Verificação headless dos testes de aceitação do REQ-03
## (HUD legível e estatística de blocos surgidos).
## Execução:
##   Godot --headless --path . --script res://tests/verificar_hud.gd

const TILE: int = 16

var _falhas: Array[String] = []


func _init() -> void:
	# Roda no primeiro frame (é preciso o SceneTree ter root pronto).
	call_deferred("_iniciar")


func _iniciar() -> void:
	print("--- REQ-03: HUD e estatística de peças surgidas ---")
	# O padrão é abrir no menu (REQ-02); estes testes partem de partida iniciada.
	Partida.proximo_inicio = Partida.ProximoInicio.PARTIDA
	_teste_ta_03_1_contador_peca()
	_teste_ta_03_2_sem_sobreposicao()
	_teste_ta_03_3_linhas_restantes_b_type()
	_finalizar()


func _teste_ta_03_1_contador_peca() -> void:
	# TA-03.1: nova peça T no spawn -> contador da peça T sobe 1 e a HUD
	# exibe o valor imediatamente (sem chamar nenhum atualizador à mão).
	var cena: Variant = load("res://main.tscn").instantiate()
	root.add_child(cena)

	var total := 0
	for tipo in PecasTetromino.TIPOS:
		total += int(cena.contadores_pecas[tipo])
	_verificar(
		total == 1,
		"TA-03.1: partida inicia com 1 peça já em jogo (recebido %d)" % total
	)

	var antes_t := int(cena.contadores_pecas["T"])

	# Força a próxima peça a ser T e spawna.
	cena.proxima_peca = PecasTetromino.obter_peca("T")
	cena._spawn_nova_peca()

	_verificar(
		int(cena.contadores_pecas["T"]) == antes_t + 1,
		"TA-03.1: contador da peça T deve aumentar em 1 (recebido %d)" % int(cena.contadores_pecas["T"])
	)
	_verificar(
		cena.stats_labels["T"].text == "%02d" % int(cena.contadores_pecas["T"]),
		"TA-03.1: HUD deve exibir o contador de T atualizado (recebido '%s')" % cena.stats_labels["T"].text
	)

	# A estatística lista os 7 tipos de tetraminó com bloco e contador.
	var script_main: GDScript = load("res://main.gd")
	for i in range(PecasTetromino.TIPOS.size()):
		var tipo: String = PecasTetromino.TIPOS[i]
		_verificar(
			cena.stats_labels.has(tipo),
			"TA-03.1: estatística deve exibir o contador do tipo %s" % tipo
		)
		var celula_ok: bool = (
			cena.stats_tiles.get_cell_source_id(Vector2i(0, i)) == 0
			and cena.stats_tiles.get_cell_alternative_tile(Vector2i(0, i))
				== script_main.TILE_ALTERNATIVO[tipo]
		)
		_verificar(
			celula_ok,
			"TA-03.1: estatística deve exibir o bloco do tipo %s" % tipo
		)

	cena.free()


func _teste_ta_03_2_sem_sobreposicao() -> void:
	# TA-03.2: com a partida ativa, nenhum texto/contador/ícone NEXT pode
	# invadir o tabuleiro (10x20 tiles de 16px) nem a área de spawn.
	var cena: Variant = load("res://main.tscn").instantiate()
	root.add_child(cena)

	var ret_tabuleiro := Rect2(0, 0, 10 * TILE, 20 * TILE)
	# Área de spawn: peças nascem em (3,0) com matrizes de até 4x4.
	var ret_spawn := Rect2(3 * TILE, 0, 4 * TILE, 4 * TILE)

	var rotulos: Array = [
		cena.label_score,
		cena.label_lines,
		cena.label_level,
		cena.label_stats,
		cena.label_resultado,
	]
	for tipo in PecasTetromino.TIPOS:
		rotulos.append(cena.stats_labels[tipo])
	for rotulo in rotulos:
		# Overlays de fim de jogo (ex.: LabelResultado) são intencionais e
		# só aparecem com a partida encerrada; o TA vale para partida ativa.
		if rotulo == null or not rotulo.visible:
			continue
		var r: Rect2 = rotulo.get_rect()
		_verificar(
			not r.intersects(ret_tabuleiro),
			"TA-03.2: '%s' não deve invadir o tabuleiro (ret %s)" % [rotulo.name, r]
		)
		_verificar(
			not r.intersects(ret_spawn),
			"TA-03.2: '%s' não deve invadir a área de spawn (ret %s)" % [rotulo.name, r]
		)

	# Ícone da próxima peça (TileMapLayer em UI).
	var usado: Rect2i = cena.tile_map_next.get_used_rect()
	var ret_next := Rect2(
		cena.tile_map_next.position + Vector2(usado.position) * TILE,
		Vector2(usado.size) * TILE
	)
	_verificar(
		not ret_next.intersects(ret_tabuleiro),
		"TA-03.2: ícone NEXT não deve invadir o tabuleiro (ret %s)" % ret_next
	)
	_verificar(
		not ret_next.intersects(ret_spawn),
		"TA-03.2: ícone NEXT não deve invadir a área de spawn (ret %s)" % ret_next
	)

	# Ícones das estatísticas (TileMapLayer em UI com blocos das peças).
	var usado_s: Rect2i = cena.stats_tiles.get_used_rect()
	var ret_stats_tiles := Rect2(
		cena.stats_tiles.position + Vector2(usado_s.position) * TILE,
		Vector2(usado_s.size) * TILE
	)
	_verificar(
		not ret_stats_tiles.intersects(ret_tabuleiro),
		"TA-03.2: ícones das estatísticas não devem invadir o tabuleiro (ret %s)" % ret_stats_tiles
	)
	_verificar(
		not ret_stats_tiles.intersects(ret_spawn),
		"TA-03.2: ícones das estatísticas não devem invadir a área de spawn (ret %s)" % ret_stats_tiles
	)

	# O painel de estatísticas (título + contadores) não deve cobrir os
	# demais textos da HUD.
	var ret_stats: Rect2 = cena.label_stats.get_rect()
	var painel: Array[Rect2] = [ret_stats]
	for tipo in PecasTetromino.TIPOS:
		painel.append(cena.stats_labels[tipo].get_rect())
	for ret_painel in painel:
		for nome in ["LabelScore", "LabelLines", "LabelLevel", "LabelNextTitle"]:
			var outro: Label = cena.get_node("UI/" + nome)
			_verificar(
				not ret_painel.intersects(outro.get_rect()),
				"TA-03.2: estatísticas não devem cobrir '%s' (stats %s vs %s)" % [
					nome, ret_painel, outro.get_rect()
				]
			)

	cena.free()


func _teste_ta_03_3_linhas_restantes_b_type() -> void:
	# TA-03.3: B-Type com 2 linhas limpas -> indicador de 25 para 23.
	var cena: Variant = load("res://main.tscn").instantiate()
	root.add_child(cena)

	var script_main: GDScript = load("res://main.gd")
	cena.modo = script_main.ModoJogo.B_TYPE
	cena.linhas_totais = 2
	cena._atualizar_ui_texto()

	_verificar(
		cena.label_lines.text.contains("023"),
		"TA-03.3: LINES deve exibir 023 no B-Type (recebido '%s')" % cena.label_lines.text
	)

	# Complemento: no A-Type o indicador mostra as linhas limpas.
	cena.modo = script_main.ModoJogo.A_TYPE
	cena.linhas_totais = 2
	cena._atualizar_ui_texto()
	_verificar(
		cena.label_lines.text.contains("002"),
		"REQ-03: LINES deve exibir 002 no A-Type (recebido '%s')" % cena.label_lines.text
	)

	cena.free()


func _verificar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("OK: " + descricao)
	else:
		_falhas.append(descricao)
		printerr("ERRO: " + descricao)


func _finalizar() -> void:
	if _falhas.is_empty():
		print("RESULTADO: TODOS OS TESTES PASSARAM (TA-03.1 a TA-03.3).")
		quit(0)
	else:
		for falha in _falhas:
			printerr("FALHA: " + falha)
		printerr("RESULTADO: %d teste(s) falharam." % _falhas.size())
		quit(1)
