class_name PecaTetris

var tipo: String
var cor: Color
var nome: String
var rotacoes: Array  # Array[Array[Array[int]]]

func _init(tipo_: String, cor_: Color, nome_: String, rotacoes_: Array) -> void:
	tipo = tipo_
	cor = cor_
	nome = nome_
	rotacoes = rotacoes_
