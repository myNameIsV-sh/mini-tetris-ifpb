extends Node2D

# Configurações do Tabuleiro (Dimensões Padrão de Tetris)
const GRID_WIDTH: int = 10
const GRID_HEIGHT: int = 20

# Modos de Jogo (REQ-07: B-Type com meta de 25 linhas)
enum ModoJogo { A_TYPE, B_TYPE }

const LINHAS_META_B_TYPE: int = 25
# Mapeamento da altura de garbage: índice 0-5 -> 0, 3, 5, 8, 10 ou 12 linhas
const MAPA_ALTURA_GARBAGE: Array[int] = [0, 3, 5, 8, 10, 12]

@export var modo: ModoJogo = ModoJogo.B_TYPE
@export_range(0, 5) var altura_garbage: int = 0

const TILE_ALTERNATIVO = {
	"O": 1, # Amarelo
	"I": 2, # Ciano
	"T": 3, # Roxo
	"S": 4, # Verde
	"Z": 5, # Vermelho
	"J": 6, # Azul
	"L": 7  # Laranja
}

# Sprites de corpo do bloco: claro (#35A4FF) e escuro (#134EBA).
# A face vem do full-brightness (atlas) e o corpo é amostrado no shader.
const TEX_CORPO_CLARO: Texture2D = preload("res://mid-brightness.png")
const TEX_CORPO_ESCURO: Texture2D = preload("res://dark-mid-brightness.png")

# Tabela de gravidade NTSC do NES: frames por célula a 60 fps (ROM $898E)
const FPS_NES: float = 60.0
const GRAVIDADE_NES: Array[int] = [
	48, 43, 38, 33, 28, 23, 18, 13, 8, 6, # níveis 0–9
	5, 5, 5, 4, 4, 4, 3, 3, 3, 2, # níveis 10–19
	2, 2, 2, 2, 2, 2, 2, 2, 2, 1  # níveis 20–29 (29+ usa 1 frame)
]

# Sistema de Pontuação Padrão NES (REQ-08)
const TABELA_PONTOS_LINHAS = [0, 40, 100, 300, 1200]
const PONTOS_SOFT_DROP: int = 1
const INTERVALO_SOFT_DROP: float = 0.05

# Referências aos Nós da Cena Principal
@onready var tile_map: TileMapLayer = $TileMapLayer
@onready var drop_timer: Timer = $DropTimer

# Referências aos Nós da Interface (UI)
@onready var label_score: Label = $UI/LabelScore
@onready var label_lines: Label = $UI/LabelLines
@onready var label_level: Label = $UI/LabelLevel
@onready var label_resultado: Label = $UI/LabelResultado
@onready var tile_map_next: TileMapLayer = $UI/TileMapLayerNext

# Referências aos Efeitos Sonoros
@onready var sfx_move: AudioStreamPlayer = $SfxMove
@onready var sfx_rotate: AudioStreamPlayer = $SfxRotate
@onready var sfx_drop: AudioStreamPlayer = $SfxDrop
@onready var sfx_line_clear: AudioStreamPlayer = $SfxLineClear
@onready var sfx_line_clear_multiple: AudioStreamPlayer = $SfxLineClearMultiple

# Estado do Tabuleiro: Matriz 2D 20x10 (0 = vazio, String = tipo da peça)
var board: Array = []

# Estado das Peças
var peca_atual: PecaTetris = null
var proxima_peca: PecaTetris = null
var rotacao_atual: int = 0
var pos_atual: Vector2i = Vector2i.ZERO

# Mecânica de Sorteio do NES
var ultima_peca_tipo: String = ""

# Estatísticas de Jogo
var pontuacao: int = 0
var linhas_totais: int = 0
var nivel_atual: int = 0

# Estatística de peças surgidas (REQ-03): tipo -> quantidade gerada na partida
var contadores_pecas: Dictionary = {}
var label_stats: Label = null
var stats_tiles: TileMapLayer = null
var stats_labels: Dictionary = {}

# Estado de encerramento e UI de recordes (REQ-13)
var partida_encerrada: bool = false
var ui_recordes: UiRecordes = null

# Fluxo da interface (REQ-01/02/04/05): menu -> seleção -> partida -> fim.
enum EstadoJogo { MENU, SELECIONANDO, JOGANDO, PAUSADO, FIM }
var estado: int = EstadoJogo.MENU

var ui_menu: UiMenuInicial = null
var ui_selecao: UiSelecao = null
var ui_pausa: UiPausa = null
var ui_config: UiConfig = null

# Trocável nos testes para evitar o reload real da cena.
var acao_recarregar: Callable = Callable()

# Nível inicial da partida A-Type (0 a 19) — REQ-06
@export_range(0, 19) var nivel_inicial: int = 0:
	set(valor):
		nivel_inicial = clampi(valor, 0, 19)

# Soft Drop (queda acelerada com pontuação por célula percorrida)
var soft_drop_pressionado: bool = false
var acumulador_soft_drop: float = 0.0


func _ready() -> void:
	# Carrega volumes/mapeamento persistidos e cria o bus SFX (REQ-11/12).
	Configuracoes.inicializar()
	sfx_move.bus = Configuracoes.BUS_SFX
	sfx_rotate.bus = Configuracoes.BUS_SFX
	sfx_drop.bus = Configuracoes.BUS_SFX
	sfx_line_clear.bus = Configuracoes.BUS_SFX
	sfx_line_clear_multiple.bus = Configuracoes.BUS_SFX

	# Upscale ×2 dos sprites 8x8 com filtro nítido (células de 16px no mundo).
	tile_map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tile_map_next.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_inicializar_tabuleiro()
	nivel_atual = nivel_inicial
	_atualizar_modo_brilho()
	_aplicar_gravidade()
	drop_timer.timeout.connect(_on_drop_timer_timeout)
	acao_recarregar = func() -> void:
		get_tree().call_deferred("reload_current_scene")

	_criar_hud_estatisticas()
	_atualizar_ui_texto()

	# Overlays de interface (construídos por código, sem editor).
	ui_menu = UiMenuInicial.new()
	$UI.add_child(ui_menu)
	ui_selecao = UiSelecao.new()
	$UI.add_child(ui_selecao)
	ui_pausa = UiPausa.new()
	$UI.add_child(ui_pausa)
	ui_config = UiConfig.new()
	$UI.add_child(ui_config)

	ui_menu.iniciar_solicitado.connect(_abrir_selecao)
	ui_menu.configuracoes_solicitado.connect(ui_config.abrir)
	ui_menu.sair_solicitado.connect(_sair_jogo)
	ui_selecao.partida_confirmada.connect(_ao_confirmar_partida)
	ui_selecao.voltar_solicitado.connect(_voltar_ao_menu)
	ui_pausa.retomar_solicitado.connect(_retomar_partida)
	ui_pausa.reiniciar_solicitado.connect(_reiniciar_pausa)
	ui_pausa.configuracoes_solicitado.connect(ui_config.abrir)
	ui_pausa.menu_inicial_solicitado.connect(_menu_inicial)
	ui_pausa.sair_solicitado.connect(_sair_jogo)
	ui_config.fechado.connect(_ao_fechar_config)

	# Lê os recordes ao iniciar (trata arquivo ausente/corrompido sem travar).
	Recordes.carregar()

	ui_recordes = UiRecordes.new()
	ui_recordes.definir_timer_queda(drop_timer)
	ui_recordes.reinicio_solicitado.connect(_reiniciar_partida)
	ui_recordes.menu_inicial_solicitado.connect(_menu_inicial)
	$UI.add_child(ui_recordes)

	# Início padrão (REQ-02): o menu abre sem partida em segundo plano;
	# tests/parte podem forçar Partida.proximo_inicio para pular direto.
	if Partida.proximo_inicio == Partida.ProximoInicio.PARTIDA:
		iniciar_partida()
	else:
		_abrir_menu()


## Inicia (ou reinicia) a partida com os parâmetros atuais de Partida.
func iniciar_partida() -> void:
	modo = Partida.modo
	nivel_inicial = Partida.nivel_inicial
	altura_garbage = Partida.altura_garbage
	Partida.reiniciar_para_partida()

	estado = EstadoJogo.JOGANDO
	partida_encerrada = false
	soft_drop_pressionado = false
	acumulador_soft_drop = 0.0
	pontuacao = 0
	linhas_totais = 0
	ultima_peca_tipo = ""
	label_resultado.visible = false
	for tipo in PecasTetromino.TIPOS:
		contadores_pecas[tipo] = 0
	_atualizar_estatisticas()

	ui_menu.fechar()
	ui_selecao.fechar()
	ui_pausa.fechar()

	_inicializar_tabuleiro()
	nivel_atual = nivel_inicial
	_atualizar_modo_brilho()
	_aplicar_gravidade()
	drop_timer.paused = false
	drop_timer.start()

	proxima_peca = _sortear_peca_nes()
	_spawn_nova_peca()
	_atualizar_ui_texto()


func _abrir_menu() -> void:
	# TA-01.1: a tela inicial não inicia nenhuma partida.
	estado = EstadoJogo.MENU
	drop_timer.stop()
	drop_timer.paused = false
	peca_atual = null
	proxima_peca = null
	tile_map.clear()
	tile_map_next.clear()
	if ui_recordes != null:
		ui_recordes.fechar_fim()
	ui_selecao.fechar()
	ui_pausa.fechar()
	ui_menu.abrir()


func _abrir_selecao() -> void:
	estado = EstadoJogo.SELECIONANDO
	ui_menu.fechar()
	ui_selecao.definir_parametros(Partida.modo, Partida.nivel_inicial, Partida.altura_garbage)
	ui_selecao.abrir()


func _voltar_ao_menu() -> void:
	_abrir_menu()


func _ao_confirmar_partida(modo_: int, nivel_: int, garbage_: int) -> void:
	Partida.definir_partida(modo_, nivel_, garbage_)
	iniciar_partida()


func _sair_jogo() -> void:
	get_tree().quit()


# --- Pausa (REQ-04) ---
func _pausar_partida() -> void:
	if estado != EstadoJogo.JOGANDO:
		return
	estado = EstadoJogo.PAUSADO
	soft_drop_pressionado = false
	drop_timer.paused = true
	ui_pausa.abrir()


func _retomar_partida() -> void:
	if estado != EstadoJogo.PAUSADO:
		return
	estado = EstadoJogo.JOGANDO
	drop_timer.paused = false
	ui_pausa.fechar()


func _reiniciar_pausa() -> void:
	# TA-04.3: reinicia do zero mantendo modo, nível inicial e garbage
	# selecionados para a partida atual.
	Partida.definir_partida(modo, nivel_inicial, altura_garbage)
	iniciar_partida()


func _menu_inicial() -> void:
	# Sai da partida atual e volta ao menu (sem partida em segundo plano).
	Partida.reiniciar_para_menu()
	_abrir_menu()


func _ao_fechar_config() -> void:
	# Devolve o foco para a tela que abriu as configurações.
	if estado == EstadoJogo.MENU:
		ui_menu.devolver_foco()
	elif estado == EstadoJogo.PAUSADO:
		ui_pausa.devolver_foco()


func _inicializar_tabuleiro() -> void:
	board.clear()
	for y in range(GRID_HEIGHT):
		var linha: Array = []
		for x in range(GRID_WIDTH):
			linha.append(0)
		board.append(linha)
	
	if modo == ModoJogo.B_TYPE:
		_gerar_linhas_garbage(MAPA_ALTURA_GARBAGE[altura_garbage])


# --- Geração de Garbage Inicial (B-Type) ---
func _gerar_linhas_garbage(quantidade: int) -> void:
	for i in range(quantidade):
		var y: int = GRID_HEIGHT - 1 - i
		if y < 0:
			break
		
		# Cada linha nasce com 1 a 3 lacunas aleatórias para nunca começar completa
		var lacunas: Array[int] = []
		var qtd_lacunas: int = randi_range(1, 3)
		while lacunas.size() < qtd_lacunas:
			var coluna: int = randi_range(0, GRID_WIDTH - 1)
			if coluna not in lacunas:
				lacunas.append(coluna)
		
		for x in range(GRID_WIDTH):
			if x in lacunas:
				continue
			board[y][x] = PecasTetromino.TIPOS.pick_random()


# --- Sorteador de Peças Fiel ao NES ---
func _sortear_peca_nes() -> PecaTetris:
	var tipo_sorteado: String = PecasTetromino.TIPOS.pick_random()
	
	if tipo_sorteado == ultima_peca_tipo:
		tipo_sorteado = PecasTetromino.TIPOS.pick_random()
		
	ultima_peca_tipo = tipo_sorteado
	return PecasTetromino.obter_peca(tipo_sorteado)


func _spawn_nova_peca() -> void:
	peca_atual = proxima_peca
	proxima_peca = _sortear_peca_nes()
	
	rotacao_atual = 0
	pos_atual = Vector2i(3, 0)
	
	var matriz = peca_atual.rotacoes[rotacao_atual]
	if not _posicao_valida(matriz, pos_atual):
		_game_over()
		return
	
	# REQ-03: a peça entrou na área de spawn -> conta e atualiza a HUD na hora.
	_incrementar_contador_peca(peca_atual.tipo)
	_desenhar_jogo()
	_desenhar_proxima_peca()


# --- Controles do Jogador ---
func _unhandled_input(event: InputEvent) -> void:
	# Ação "pausa": pausa/retoma durante a partida e volta do menu de
	# seleção (REQ-04). Com a tela de configurações aberta, o Esc/tecla
	# é tratado por UiConfig e não chega aqui.
	if event.is_action_pressed("pausa"):
		if ui_config != null and ui_config.esta_aberto():
			return
		match estado:
			EstadoJogo.JOGANDO:
				_pausar_partida()
			EstadoJogo.PAUSADO:
				_retomar_partida()
			EstadoJogo.SELECIONANDO:
				_voltar_ao_menu()
		return

	if ui_recordes != null and ui_recordes.esta_aberto():
		return

	# Controles de queda só valem com a partida em andamento (REQ-01/04):
	# menu, seleção, pausa e fim de jogo ignoram as teclas de jogo.
	if estado != EstadoJogo.JOGANDO or partida_encerrada:
		return

	if peca_atual == null:
		return

	if event.is_action_pressed("mover_esquerda"):
		_tentar_mover(Vector2i(-1, 0))
	elif event.is_action_pressed("mover_direita"):
		_tentar_mover(Vector2i(1, 0))
	elif event.is_action_pressed("mover_baixo"):
		soft_drop_pressionado = true
		acumulador_soft_drop = 0.0
		_aplicar_soft_drop()
	elif event.is_action_released("mover_baixo"):
		soft_drop_pressionado = false
	elif event.is_action_pressed("rotacionar"):
		_rotacionar_peca()


func _process(delta: float) -> void:
	if estado != EstadoJogo.JOGANDO or not soft_drop_pressionado or peca_atual == null:
		return

	acumulador_soft_drop += delta
	while acumulador_soft_drop >= INTERVALO_SOFT_DROP:
		acumulador_soft_drop -= INTERVALO_SOFT_DROP
		if not _aplicar_soft_drop():
			break


func _tentar_mover(deslocamento: Vector2i) -> bool:
	var nova_pos = pos_atual + deslocamento
	var matriz_atual = peca_atual.rotacoes[rotacao_atual]
	
	if _posicao_valida(matriz_atual, nova_pos):
		pos_atual = nova_pos
		_desenhar_jogo()
		
		# Toca som de movimento lateral ou queda manual
		sfx_move.play()
		return true
	return false


# Soft drop: desce uma célula e pontua imediatamente na HUD
func _aplicar_soft_drop() -> bool:
	if not _tentar_mover(Vector2i(0, 1)):
		return false

	pontuacao += PONTOS_SOFT_DROP
	_atualizar_ui_texto()
	return true


func _rotacionar_peca() -> void:
	var proxima_rotacao = (rotacao_atual + 1) % 4
	var matriz_futura = peca_atual.rotacoes[proxima_rotacao]
	
	if _posicao_valida(matriz_futura, pos_atual):
		rotacao_atual = proxima_rotacao
		_desenhar_jogo()
		
		# Toca som de rotação
		sfx_rotate.play()


# --- Algoritmo de Colisão e Validação ---
func _posicao_valida(matriz_peca: Array, pos_destino: Vector2i) -> bool:
	var altura = matriz_peca.size()
	var largura = matriz_peca[0].size()
	
	for y in range(altura):
		for x in range(largura):
			if matriz_peca[y][x] != 0:
				var grid_x = pos_destino.x + x
				var grid_y = pos_destino.y + y
				
				if grid_x < 0 or grid_x >= GRID_WIDTH or grid_y >= GRID_HEIGHT:
					return false
				
				if grid_y < 0:
					continue
				
				var celula = board[grid_y][grid_x]
				if celula is String or (celula is int and celula != 0):
					return false
					
	return true


# --- Gravity Loop ---
func _on_drop_timer_timeout() -> void:
	if estado != EstadoJogo.JOGANDO or partida_encerrada:
		return
	if not _tentar_mover(Vector2i(0, 1)):
		_fixar_peca()
		_limpar_linhas()
		if partida_encerrada:
			return
		_spawn_nova_peca()


func _fixar_peca() -> void:
	var matriz = peca_atual.rotacoes[rotacao_atual]
	var altura = matriz.size()
	var largura = matriz[0].size()
	
	for y in range(altura):
		for x in range(largura):
			if matriz[y][x] != 0:
				var grid_x = pos_atual.x + x
				var grid_y = pos_atual.y + y
				if grid_y >= 0 and grid_y < GRID_HEIGHT and grid_x >= 0 and grid_x < GRID_WIDTH:
					board[grid_y][grid_x] = peca_atual.tipo
					
	# Toca som ao travar a peça no chão
	sfx_drop.play()


func _limpar_linhas() -> void:
	var y = GRID_HEIGHT - 1
	var linhas_limpas_rodada: int = 0
	
	while y >= 0:
		var linha_cheia = true
		for x in range(GRID_WIDTH):
			if board[y][x] is int and board[y][x] == 0:
				linha_cheia = false
				break
				
		if linha_cheia:
			board.remove_at(y)
			var nova_linha = []
			for x in range(GRID_WIDTH):
				nova_linha.append(0)
			board.insert(0, nova_linha)
			linhas_limpas_rodada += 1
		else:
			y -= 1
			
	if linhas_limpas_rodada > 0:
		# REQ-09: som exclusivo do Tetris (exatamente 4 linhas), distinto
		# do som de limpeza de 1 a 3 linhas.
		if linhas_limpas_rodada == 4:
			sfx_line_clear_multiple.play()
		else:
			sfx_line_clear.play()
		_calcular_pontuacao_nes(linhas_limpas_rodada)
		_verificar_vitoria_b_type()


# --- Sistema de Pontuação Padrão NES ---
func _calcular_pontuacao_nes(qtd_linhas: int) -> void:
	var pontos_base = TABELA_PONTOS_LINHAS[qtd_linhas]
	
	pontuacao += pontos_base * (nivel_atual + 1)
	linhas_totais += qtd_linhas
	# A-Type é infinito: o nível nunca regredir abaixo do inicial e sobe
	# 1 ponto a cada 10 linhas acumuladas (regra pretendida do NES)
	var nivel_anterior: int = nivel_atual
	nivel_atual = maxi(nivel_inicial, linhas_totais / 10)
	if nivel_atual != nivel_anterior:
		_aplicar_gravidade()
		_atualizar_modo_brilho()
	
	_atualizar_ui_texto()


# Aplica a velocidade de queda da tabela do NES ao nível atual
func _aplicar_gravidade() -> void:
	var indice: int = clampi(nivel_atual, 0, GRAVIDADE_NES.size() - 1)
	drop_timer.wait_time = GRAVIDADE_NES[indice] / FPS_NES


# Ciclo de brilho inspirado no NES (paleta escolhida por nível, em ciclo de
# 10): níveis 0–9 claro, 10–19 escuro, 20–29 claro, e assim por diante.
# O ShaderMaterial é compartilhado entre tabuleiro e preview, então uma única
# troca do uniform body_tex atualiza os dois de uma vez.
func _atualizar_modo_brilho() -> void:
	var material := tile_map.material as ShaderMaterial
	if material == null:
		return
	var escuro := int(nivel_atual / 10) % 2 == 1
	material.set_shader_parameter(
		"body_tex",
		TEX_CORPO_ESCURO if escuro else TEX_CORPO_CLARO
	)


func _atualizar_ui_texto() -> void:
	label_score.text = "SCORE\n%06d" % pontuacao
	if modo == ModoJogo.B_TYPE:
		# No B-Type a HUD exibe as linhas restantes até a meta de 25
		var linhas_restantes: int = maxi(LINHAS_META_B_TYPE - linhas_totais, 0)
		label_lines.text = "LINES\n%03d" % linhas_restantes
	else:
		label_lines.text = "LINES\n%03d" % linhas_totais
	label_level.text = "LEVEL\n%02d" % nivel_atual


# --- Estatística de Peças Surgidas (REQ-03) ---
# Painel criado por código (não depende do editor de cenas): fica na faixa
# livre à direita do tabuleiro (x >= 160), fora da área de spawn (3..6, 0..3)
# e sem cobrir os demais textos da HUD. Cada linha exibe o bloco da peça com
# os novos sprites de brilho (tingido com a cor do tetraminó) e o contador.
const STATS_POSICAO: Vector2 = Vector2(250, 20)
const STATS_PASSO: float = 16.0


func _criar_hud_estatisticas() -> void:
	for tipo in PecasTetromino.TIPOS:
		contadores_pecas[tipo] = 0

	# Título do painel.
	label_stats = Label.new()
	label_stats.name = "LabelStats"
	label_stats.position = Vector2(250, 4)
	label_stats.add_theme_font_size_override("font_size", 11)
	label_stats.text = "PIECES"
	$UI.add_child(label_stats)
	# Mantém o retângulo do Label sincronizado com o texto (colisões/testes).
	label_stats.reset_size()

	# Ícones: mesma TileSet/mesmo ShaderMaterial do tabuleiro, então
	# compartilham o uniform body_tex e acompanham o ciclo claro/escuro.
	stats_tiles = TileMapLayer.new()
	stats_tiles.name = "StatsTiles"
	stats_tiles.tile_set = tile_map.tile_set
	stats_tiles.material = tile_map.material
	stats_tiles.position = STATS_POSICAO
	stats_tiles.scale = Vector2(2, 2)
	stats_tiles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	$UI.add_child(stats_tiles)
	for i in range(PecasTetromino.TIPOS.size()):
		var tipo: String = PecasTetromino.TIPOS[i]
		stats_tiles.set_cell(Vector2i(0, i), 0, Vector2i(0, 0), TILE_ALTERNATIVO[tipo])

	# Contadores alinhados linha a linha com os ícones (passo fixo de 16px).
	for i in range(PecasTetromino.TIPOS.size()):
		var tipo: String = PecasTetromino.TIPOS[i]
		var contador := Label.new()
		contador.name = "StatCount%s" % tipo
		contador.position = STATS_POSICAO + Vector2(18, i * STATS_PASSO)
		contador.size = Vector2(30, STATS_PASSO)
		contador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		contador.add_theme_font_size_override("font_size", 12)
		$UI.add_child(contador)
		stats_labels[tipo] = contador

	_atualizar_estatisticas()


func _incrementar_contador_peca(tipo: String) -> void:
	contadores_pecas[tipo] = contadores_pecas.get(tipo, 0) + 1
	_atualizar_estatisticas()


func _atualizar_estatisticas() -> void:
	for tipo in PecasTetromino.TIPOS:
		var contador: Label = stats_labels.get(tipo)
		if contador != null:
			contador.text = "%02d" % contadores_pecas.get(tipo, 0)


func _game_over() -> void:
	if partida_encerrada:
		return

	partida_encerrada = true
	estado = EstadoJogo.FIM
	soft_drop_pressionado = false
	drop_timer.stop()
	ui_recordes.mostrar_game_over(pontuacao, linhas_totais, nivel_atual, modo)


func _reiniciar_partida() -> void:
	# Garante que o próximo carregamento comece na partida (REQ-02/05).
	Partida.reiniciar_para_partida()
	# Diferido para não liberar a cena durante o sinal do botão.
	if acao_recarregar.is_valid():
		acao_recarregar.call()
	else:
		get_tree().call_deferred("reload_current_scene")


# --- Condições de Encerramento (REQ-07 / REQ-10) ---
func _verificar_vitoria_b_type() -> void:
	if modo == ModoJogo.B_TYPE and linhas_totais >= LINHAS_META_B_TYPE:
		_encerrar_partida("VITORIA")


func _encerrar_partida(titulo: String) -> void:
	if partida_encerrada:
		return
	partida_encerrada = true
	estado = EstadoJogo.FIM
	soft_drop_pressionado = false
	drop_timer.stop()
	_desenhar_jogo()
	_exibir_resultado(titulo)
	# REQ-05: fim de jogo com resumo e opções (vitória no B-Type).
	ui_recordes.mostrar_vitoria(pontuacao, linhas_totais, nivel_atual, modo)
	print("%s | Modo: %s | Nivel: %02d | Linhas: %03d | Score: %06d" % [
		titulo,
		"A-TYPE" if modo == ModoJogo.A_TYPE else "B-TYPE",
		nivel_atual,
		linhas_totais,
		pontuacao
	])


func _exibir_resultado(titulo: String) -> void:
	label_resultado.visible = true
	label_resultado.text = "%s\nMODE: %s\nLEVEL: %02d\nLINES: %03d\nSCORE: %06d" % [
		titulo,
		"A-TYPE" if modo == ModoJogo.A_TYPE else "B-TYPE",
		nivel_atual,
		linhas_totais,
		pontuacao
	]


# --- Renderização ---
# --- Renderização Idiomática com TileMapLayer ---
func _desenhar_jogo() -> void:
	tile_map.clear()
	
	# 1. Desenha blocos fixos no tabuleiro
	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			var celula = board[y][x]
			if celula is String and celula in TILE_ALTERNATIVO:
				var alt_id = TILE_ALTERNATIVO[celula]
				# set_cell(posicao, source_id, atlas_coords, alternative_tile_id)
				tile_map.set_cell(Vector2i(x, y), 0, Vector2i(0, 0), alt_id)
				
	# 2. Desenha peça ativa em queda
	if peca_atual != null:
		var matriz = peca_atual.rotacoes[rotacao_atual]
		var alt_id = TILE_ALTERNATIVO.get(peca_atual.tipo, 0)
		
		for y in range(matriz.size()):
			for x in range(matriz[y].size()):
				if matriz[y][x] != 0:
					var draw_x = pos_atual.x + x
					var draw_y = pos_atual.y + y
					if draw_y >= 0:
						tile_map.set_cell(Vector2i(draw_x, draw_y), 0, Vector2i(0, 0), alt_id)


func _desenhar_proxima_peca() -> void:
	tile_map_next.clear()
	
	if proxima_peca != null:
		var matriz = proxima_peca.rotacoes[0]
		var alt_id = TILE_ALTERNATIVO.get(proxima_peca.tipo, 0)
		
		for y in range(matriz.size()):
			for x in range(matriz[y].size()):
				if matriz[y][x] != 0:
					tile_map_next.set_cell(Vector2i(x, y), 0, Vector2i(0, 0), alt_id)
