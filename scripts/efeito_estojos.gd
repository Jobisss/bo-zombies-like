extends Node3D
## Estojos cosméticos em sprites 2D. A posição fica no mundo depois do disparo.

const LIMITE := 12
const DURACAO := 0.55
const GRAVIDADE := Vector3(0, -5.0, 0)
const SAIDAS := {
	"pistola": Vector3(0.052, 0.030, -0.048),
	"smg": Vector3(0.040, 0.029, 0.019),
	"lutogun": Vector3(0.042, 0.027, -0.070),
	"escopeta": Vector3(0.046, 0.024, -0.087),
	"escopta": Vector3(0.046, 0.012, -0.132),
	"rifle": Vector3(0.038, 0.040, -0.067),
	"cacabug": Vector3(0.068, 0.037, -0.064),
}

# Pontos transparentes, borda escura, sombra, corpo, brilho e base.
const PIXELS := [
	".BBB.",
	"BDHDB",
	"BDHCB",
	"BDHCB",
	"BDHCB",
	"BDHCB",
	"BDHCB",
	"BDCCB",
	"AAAAA",
	"BDHDB",
	".BBB.",
]


class Estojo extends Sprite3D:
	var restante := 0.0
	var velocidade := Vector3.ZERO
	var angulo := 0.0
	var giro := 0.0


var _estojos: Array[Estojo] = []
var _proximo := 0
var _latao: ImageTexture
var _cartucho: ImageTexture
var _sorteio := RandomNumberGenerator.new()


func _ready() -> void:
	_latao = _desenhar(Color("#C99545"), Color("#865821"), Color("#FFE5A1"))
	_cartucho = _desenhar(Color("#AB4D56"), Color("#6F303A"), Color("#E89E8E"))
	for i in LIMITE:
		var estojo := Estojo.new()
		estojo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		estojo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		estojo.visible = false
		add_child(estojo)
		_estojos.append(estojo)


func ejetar(id: String, arma: Transform3D, camera: Basis) -> void:
	if _estojos.is_empty():
		return
	var estojo := _estojos[_proximo]
	_proximo = (_proximo + 1) % LIMITE
	var saida: Vector3 = SAIDAS.get(id, Vector3(0.047, 0.030, -0.055))
	var cartucho := id in ["escopeta", "escopta"]
	estojo.texture = _cartucho if cartucho else _latao
	estojo.pixel_size = 0.0022 if cartucho else 0.0016
	estojo.restante = DURACAO
	estojo.modulate = Color.WHITE
	estojo.angulo = _sorteio.randf_range(-0.65, 0.12)
	estojo.giro = _sorteio.randf_range(10.0, 17.0)
	estojo.velocidade = arma.basis.orthonormalized() * Vector3(
		_sorteio.randf_range(0.68, 0.94), _sorteio.randf_range(0.61, 0.91), -0.19
	)
	estojo.global_transform = Transform3D(camera * Basis(Vector3.BACK, estojo.angulo), arma * saida)
	estojo.visible = true


func atualizar(delta: float, camera: Basis) -> void:
	for estojo in _estojos:
		if not estojo.visible:
			continue
		estojo.restante -= delta
		if estojo.restante <= 0.0:
			estojo.visible = false
			continue
		var ponto := estojo.global_position + (estojo.velocidade + GRAVIDADE * delta * 0.5) * delta
		estojo.velocidade += GRAVIDADE * delta
		estojo.angulo += estojo.giro * delta
		estojo.global_transform = Transform3D(camera * Basis(Vector3.BACK, estojo.angulo), ponto)
		estojo.modulate.a = smoothstep(0.0, 0.12, estojo.restante)


func _desenhar(corpo: Color, sombra: Color, brilho: Color) -> ImageTexture:
	var cores := {"B": Color("#493325"), "D": sombra, "C": corpo, "H": brilho, "A": Color("#E7B761")}
	var img := Image.create_empty(PIXELS[0].length(), PIXELS.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	for y in PIXELS.size():
		var linha: String = PIXELS[y]
		for x in linha.length():
			img.set_pixel(x, y, cores.get(linha[x], Color.TRANSPARENT))
	return ImageTexture.create_from_image(img)
