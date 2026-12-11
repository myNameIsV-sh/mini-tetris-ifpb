class_name Recordes

## Persistência local de recordes (REQ-13).
## Salva e carrega até os TOP 5 placares em user://recordes.json,
## tratando nome vazio, arquivo ausente e arquivo corrompido sem travar.

const VERSAO_FORMATO: int = 1
const LIMITE_RECORDES: int = 5
const NOME_PADRAO_FALLBACK: String = "Jogador"

## Caminho sobrescrevível para os testes de aceitação.
static var caminho: String = "user://recordes.json"


## Carrega os recordes salvos. Nunca lança erro:
## - arquivo ausente -> lista vazia
## - falha de leitura -> lista vazia
## - JSON corrompido/ilegível -> lista vazia
## - registro individual inválido -> descartado
static func carregar() -> Array:
	if not FileAccess.file_exists(caminho):
		return []

	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		# Falha de leitura capturada sem crash (ex.: permissão/diretório).
		var erro := FileAccess.get_open_error()
		push_warning("Recordes: não foi possível abrir o arquivo (erro %d)." % erro)
		return []

	var texto := arquivo.get_as_text()
	arquivo.close()

	var dados: Variant = JSON.parse_string(texto)
	if dados == null or not (dados is Dictionary):
		push_warning("Recordes: arquivo corrompido, iniciando lista vazia.")
		return []

	var registros: Variant = dados.get("registros", [])
	if not (registros is Array):
		push_warning("Recordes: estrutura inválida, iniciando lista vazia.")
		return []

	var validos: Array = []
	for item in registros:
		var registro := _validar_registro(item)
		if not registro.is_empty():
			validos.append(registro)

	validos.sort_custom(func(a, b): return a["pontuacao"] > b["pontuacao"])
	return validos.slice(0, LIMITE_RECORDES)


## Valida e grava um novo registro. Retorna:
## - OK: gravado com sucesso
## - ERR_INVALID_DATA: nome vazio/apenas espaços (nada é gravado)
## - ERR_FILE_CANT_WRITE: falha ao escrever o arquivo
static func salvar_registro(nome: String, pontuacao: int, linhas: int = 0, nivel: int = 0) -> Error:
	var nome_limpo := nome.strip_edges()
	if nome_limpo.is_empty():
		return ERR_INVALID_DATA

	var registros := carregar()
	registros.append({
		"nome": nome_limpo,
		"pontuacao": pontuacao,
		"linhas": linhas,
		"nivel": nivel,
		"data": Time.get_datetime_string_from_system()
	})
	registros.sort_custom(func(a, b): return a["pontuacao"] > b["pontuacao"])
	if registros.size() > LIMITE_RECORDES:
		registros = registros.slice(0, LIMITE_RECORDES)

	return _escrever(registros)


## Formata um registro como "Ana - 12.500" (separador de milhar em ponto).
static func formatar(registro: Dictionary) -> String:
	var pontuacao := int(registro.get("pontuacao", 0))
	return "%s - %s" % [str(registro.get("nome", "")), formatar_pontuacao(pontuacao)]


## Formata um número inteiro com separador de milhar em ponto: 12500 -> "12.500".
static func formatar_pontuacao(valor: int) -> String:
	var negativo := valor < 0
	var digitos := str(absi(valor))
	var saida := ""
	for i in range(digitos.length()):
		if i > 0 and (digitos.length() - i) % 3 == 0:
			saida += "."
		saida += digitos[i]
	return ("-" if negativo else "") + saida


static func _escrever(registros: Array) -> Error:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		var erro := FileAccess.get_open_error()
		push_warning("Recordes: falha ao gravar o arquivo (erro %d)." % erro)
		return ERR_FILE_CANT_WRITE

	var dados := {
		"versao": VERSAO_FORMATO,
		"registros": registros
	}
	arquivo.store_string(JSON.stringify(dados, "\t"))
	arquivo.close()
	return OK


static func _validar_registro(item: Variant) -> Dictionary:
	if not (item is Dictionary):
		return {}
	var registro: Dictionary = item
	if not (registro.get("nome") is String):
		return {}
	# O JSON pode devolver int ou float para números inteiros.
	var pontuacao: Variant = registro.get("pontuacao")
	if not (pontuacao is int) and not (pontuacao is float):
		return {}
	return {
		"nome": registro["nome"],
		"pontuacao": int(pontuacao),
		"linhas": _como_inteiro(registro.get("linhas")),
		"nivel": _como_inteiro(registro.get("nivel")),
		"data": str(registro.get("data", ""))
	}


static func _como_inteiro(valor: Variant) -> int:
	if valor is int or valor is float:
		return int(valor)
	return 0
