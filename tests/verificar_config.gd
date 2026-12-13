extends SceneTree

## Verificação headless dos testes de aceitação do REQ-11 (remapeamento
## com prevenção de conflitos) e REQ-12 (volume em tempo real).
## Execução:
##   Godot --headless --path . --script res://tests/verificar_config.gd

var _falhas: Array[String] = []


func _init() -> void:
	# Roda no primeiro frame (é preciso o SceneTree ter root pronto).
	call_deferred("_iniciar")


func _iniciar() -> void:
	print("--- REQ-11/REQ-12: configurações de áudio e controles ---")
	# Base conhecida, independente do que execuções anteriores gravaram.
	Configuracoes.inicializar()
	Configuracoes.restaurar_padrao()
	Configuracoes.definir_volume_master(1.0)
	Configuracoes.definir_volume_sfx(1.0)

	_teste_ta_11_1_remap_valido()
	_teste_ta_11_2_conflito()
	_teste_ta_12_1_volume_imediato()

	# Restaura padrões para não contaminar outras execuções.
	Configuracoes.restaurar_padrao()
	Configuracoes.definir_volume_master(1.0)
	Configuracoes.definir_volume_sfx(1.0)
	_finalizar()


# --- REQ-11: remapeamento ---
func _teste_ta_11_1_remap_valido() -> void:
	# TA-11.1: Mover Esquerda de Seta Esquerda para A; na partida, A move
	# a peça para a esquerda.
	_verificar(
		Configuracoes.remapear("mover_esquerda", KEY_A) == OK,
		"TA-11.1: remapear Mover Esquerda para A retorna OK"
	)
	_verificar(
		int(Configuracoes.mapeamento["mover_esquerda"]) == KEY_A,
		"TA-11.1: mapeamento interno atualizado"
	)

	# Persistência local (REQ-11 pós-condição).
	var cfg := ConfigFile.new()
	if cfg.load(Configuracoes.CAMINHO) == OK and cfg.has_section_key("teclas", "mover_esquerda"):
		_verificar(
			int(cfg.get_value("teclas", "mover_esquerda")) == KEY_A,
			"TA-11.1: remapeamento persistido em configuracoes.cfg"
		)
	else:
		_verificar(false, "TA-11.1: remapeamento persistido em configuracoes.cfg")

	var cena: Variant = _nova_cena(true)
	var antes: Vector2i = cena.pos_atual
	cena._unhandled_input(_tecla(KEY_A))
	_verificar(
		cena.pos_atual.x == antes.x - 1,
		"TA-11.1: tecla A move a peça para a esquerda na partida"
	)
	cena.free()


func _teste_ta_11_2_conflito() -> void:
	# TA-11.2: Rotacionar em Z; tentar colocar Z em Mover Direita gera
	# aviso e não permite duplicidade silenciosa.
	_verificar(
		Configuracoes.remapear("rotacionar", KEY_Z) == OK,
		"TA-11.2: pré-condição rotacionar em Z"
	)
	var erro := Configuracoes.remapear("mover_direita", KEY_Z)
	_verificar(
		erro == ERR_ALREADY_IN_USE,
		"TA-11.2: conflito retorna ERR_ALREADY_IN_USE (recebido %d)" % erro
	)
	_verificar(
		int(Configuracoes.mapeamento["mover_direita"]) != KEY_Z,
		"TA-11.2: Mover Direita não recebe a tecla Z"
	)
	_verificar(
		int(Configuracoes.mapeamento["rotacionar"]) == KEY_Z,
		"TA-11.2: Rotacionar permanece em Z"
	)

	# Pela tela de configurações: aviso explícito + opção de substituir.
	var cena: Variant = _nova_cena()
	cena.ui_config.abrir()
	cena.ui_config._ao_clicar_acao("mover_direita")
	cena.ui_config._aplicar_remap(KEY_Z)

	_verificar(
		cena.ui_config._aviso.text.contains("Tecla já usada"),
		"TA-11.2: aviso de conflito exibido (recebido '%s')" % cena.ui_config._aviso.text
	)
	_verificar(
		cena.ui_config._botao_substituir.visible,
		"TA-11.2: opção Substituir disponível"
	)
	_verificar(
		int(Configuracoes.mapeamento["mover_direita"]) != KEY_Z,
		"TA-11.2: nenhuma ação duplicada antes da substituição"
	)

	# Substituição confirmada: as duas ações trocam de tecla.
	cena.ui_config._ao_substituir()
	_verificar(
		int(Configuracoes.mapeamento["mover_direita"]) == KEY_Z,
		"TA-11.2: após Substituir, Mover Direita fica em Z"
	)
	_verificar(
		int(Configuracoes.mapeamento["rotacionar"]) != KEY_Z,
		"TA-11.2: após Substituir, Rotacionar sai de Z"
	)
	_verificar(
		cena.ui_config._aviso.text == "",
		"TA-11.2: aviso limpo após resolver o conflito"
	)

	cena.free()


# --- REQ-12: volume em tempo real ---
func _teste_ta_12_1_volume_imediato() -> void:
	# TA-12.1: arrastar o slider para 0% e 50% aplica na hora no bus.
	var cena: Variant = _nova_cena()
	cena.ui_config.abrir()
	var slider: HSlider = cena.ui_config._sliders["master"]

	slider.value = 0.0
	_verificar(
		is_equal_approx(AudioServer.get_bus_volume_db(0), Configuracoes.VOLUME_MINIMO_DB),
		"TA-12.1: 0%% silencia o bus Master imediatamente (recebido %.2f dB)" %
			AudioServer.get_bus_volume_db(0)
	)
	_verificar(
		is_equal_approx(Configuracoes.volume_master, 0.0),
		"TA-12.1: valor do slider refletido em Configuracoes"
	)

	slider.value = 0.5
	_verificar(
		is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.5)),
		"TA-12.1: 50%% aplicado imediatamente (recebido %.4f dB)" %
			AudioServer.get_bus_volume_db(0)
	)

	# Persistência do valor escolhido (REQ-12 pós-condição).
	var cfg := ConfigFile.new()
	if cfg.load(Configuracoes.CAMINHO) == OK and cfg.has_section_key("audio", "master"):
		_verificar(
			is_equal_approx(float(cfg.get_value("audio", "master")), 0.5),
			"TA-12.1: volume Master salvo localmente"
		)
	else:
		_verificar(false, "TA-12.1: volume Master salvo localmente")

	# O slider de SFX move o bus SFX na hora.
	var sfx: HSlider = cena.ui_config._sliders["sfx"]
	sfx.value = 0.0
	var indice := AudioServer.get_bus_index(Configuracoes.BUS_SFX)
	_verificar(indice >= 0, "TA-12.1: bus SFX existe")
	_verificar(
		is_equal_approx(AudioServer.get_bus_volume_db(indice), Configuracoes.VOLUME_MINIMO_DB),
		"TA-12.1: slider SFX silencia o bus SFX na hora"
	)

	cena.free()


# --- Utilitários ---
## Cria a cena principal; `partida` inicia direto na partida (senão, menu).
func _nova_cena(partida: bool = false) -> Variant:
	if partida:
		Partida.definir_partida(0, 0, 0)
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


func _verificar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("OK: " + descricao)
	else:
		_falhas.append(descricao)
		printerr("ERRO: " + descricao)


func _finalizar() -> void:
	if _falhas.is_empty():
		print("RESULTADO: TODOS OS TESTES PASSARAM (TA-11.1, TA-11.2 e TA-12.1).")
		quit(0)
	else:
		for falha in _falhas:
			printerr("FALHA: " + falha)
		printerr("RESULTADO: %d teste(s) falharam." % _falhas.size())
		quit(1)
