class_name PecasTetromino

# I - Reta (Grade 4x4)
static var PECA_I: PecaTetris = PecaTetris.new(
	"I",
	Color.CYAN,
	"Straight",
	[
		[[0,0,0,0], [1,1,1,1], [0,0,0,0], [0,0,0,0]], # 0°
		[[0,0,1,0], [0,0,1,0], [0,0,1,0], [0,0,1,0]], # 90°
		[[0,0,0,0], [0,0,0,0], [1,1,1,1], [0,0,0,0]], # 180°
		[[0,1,0,0], [0,1,0,0], [0,1,0,0], [0,1,0,0]]  # 270°
	]
)

# O - Quadrado (Grade 2x2)
static var PECA_O: PecaTetris = PecaTetris.new(
	"O",
	Color.YELLOW,
	"Square",
	[
		[[1, 1], [1, 1]],
		[[1, 1], [1, 1]],
		[[1, 1], [1, 1]],
		[[1, 1], [1, 1]]
	]
)

# T - T-Shape (Grade 3x3)
static var PECA_T: PecaTetris = PecaTetris.new(
	"T",
	Color.PURPLE,
	"T-Piece",
	[
		[[0, 1, 0], [1, 1, 1], [0, 0, 0]], # 0°
		[[0, 1, 0], [0, 1, 1], [0, 1, 0]], # 90°
		[[0, 0, 0], [1, 1, 1], [0, 1, 0]], # 180°
		[[0, 1, 0], [1, 1, 0], [0, 1, 0]]  # 270°
	]
)

# S - Zigue-zague (Grade 3x3)
static var PECA_S: PecaTetris = PecaTetris.new(
	"S",
	Color.GREEN,
	"S-Piece",
	[
		[[0, 1, 1], [1, 1, 0], [0, 0, 0]], # 0°
		[[0, 1, 0], [0, 1, 1], [0, 0, 1]], # 90°
		[[0, 0, 0], [0, 1, 1], [1, 1, 0]], # 180°
		[[1, 0, 0], [1, 1, 0], [0, 1, 0]]  # 270°
	]
)

# Z - Zigue-zague invertido (Grade 3x3)
static var PECA_Z: PecaTetris = PecaTetris.new(
	"Z",
	Color.RED,
	"Z-Piece",
	[
		[[1, 1, 0], [0, 1, 1], [0, 0, 0]], # 0°
		[[0, 0, 1], [0, 1, 1], [0, 1, 0]], # 90°
		[[0, 0, 0], [1, 1, 0], [0, 1, 1]], # 180°
		[[0, 1, 0], [1, 1, 0], [1, 0, 0]]  # 270°
	]
)

# J - J invertido (Grade 3x3)
static var PECA_J: PecaTetris = PecaTetris.new(
	"J",
	Color.BLUE,
	"J-Piece",
	[
		[[1, 0, 0], [1, 1, 1], [0, 0, 0]], # 0°
		[[0, 1, 1], [0, 1, 0], [0, 1, 0]], # 90°
		[[0, 0, 0], [1, 1, 1], [0, 0, 1]], # 180°
		[[0, 1, 0], [0, 1, 0], [1, 1, 0]]  # 270°
	]
)

# L - L normal (Grade 3x3)
static var PECA_L: PecaTetris = PecaTetris.new(
	"L",
	Color.ORANGE,
	"L-Piece",
	[
		[[0, 0, 1], [1, 1, 1], [0, 0, 0]], # 0°
		[[0, 1, 0], [0, 1, 0], [0, 1, 1]], # 90°
		[[0, 0, 0], [1, 1, 1], [1, 0, 0]], # 180°
		[[1, 1, 0], [0, 1, 0], [0, 1, 0]]  # 270°
	]
)

static var TODAS_PECAS: Dictionary[String, PecaTetris] = {
	"I": PECA_I, "O": PECA_O, "T": PECA_T, 
	"S": PECA_S, "Z": PECA_Z, "J": PECA_J, "L": PECA_L
}

static var TIPOS: Array[String] = ["I", "O", "T", "S", "Z", "J", "L"]

static func obter_peca(tipo: String) -> PecaTetris:
	if tipo not in TODAS_PECAS:
		push_error("Tipo de peça inválido: %s" % tipo)
		return PECA_T
	return TODAS_PECAS[tipo]
