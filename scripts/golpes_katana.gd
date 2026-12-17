class_name GolpesKatana
extends RefCounted
## Os 5 cortes da Katana Fibra em primeira pessoa. Cada corte é um caminho da mão (em volta da
## posição parada, no espaço da câmera: x direita, y cima, -z frente) com a direção da lâmina e
## a direção do gume em cada quadro-chave. Entre as chaves a mão anda numa curva (Catmull-Rom) e
## a lâmina gira suave (slerp): o braço inteiro atravessa a tela, não só a ponta.
##   direita_esquerda / esquerda_direita: varridas na horizontal (golpe rápido, alternando)
##   diagonal_desce / diagonal_sobe: variações em diagonal (golpe rápido)
##   cima_baixo: de cima para baixo (golpe carregado)

## [t (0 a 1), mão, lâmina para, gume para]. Lâmina/gume nulos = pose parada.
const GOLPES := {
	"direita_esquerda": [
		[0.0, Vector3.ZERO, null, null],
		[0.2, Vector3(0.1, 0.05, 0.06), Vector3(0.95, 0.3, -0.1), Vector3(-0.2, 0.0, -1.0)],
		[0.42, Vector3(-0.08, 0.01, -0.14), Vector3(0.05, 0.12, -1.0), Vector3(-1.0, 0.0, 0.0)],
		[0.62, Vector3(-0.36, -0.03, -0.04), Vector3(-0.95, 0.0, -0.25), Vector3(-0.1, -0.1, 1.0)],
		[1.0, Vector3.ZERO, null, null],
	],
	"esquerda_direita": [
		[0.0, Vector3.ZERO, null, null],
		[0.2, Vector3(-0.3, 0.06, -0.02), Vector3(-0.95, 0.25, -0.15), Vector3(0.2, 0.0, -1.0)],
		[0.42, Vector3(-0.04, 0.0, -0.14), Vector3(-0.05, 0.1, -1.0), Vector3(1.0, 0.0, 0.0)],
		[0.62, Vector3(0.14, -0.04, 0.0), Vector3(0.95, -0.05, -0.3), Vector3(0.1, -0.1, 1.0)],
		[1.0, Vector3.ZERO, null, null],
	],
	"diagonal_desce": [
		[0.0, Vector3.ZERO, null, null],
		[0.2, Vector3(0.08, 0.16, 0.06), Vector3(0.55, 0.8, 0.2), Vector3(-0.4, 0.2, -1.0)],
		[0.42, Vector3(-0.1, -0.02, -0.14), Vector3(-0.15, 0.3, -1.0), Vector3(-0.7, -0.7, 0.0)],
		[0.62, Vector3(-0.26, -0.12, -0.05), Vector3(-0.8, -0.45, -0.4), Vector3(-0.3, -0.4, 1.0)],
		[1.0, Vector3.ZERO, null, null],
	],
	"diagonal_sobe": [
		[0.0, Vector3.ZERO, null, null],
		[0.2, Vector3(-0.24, -0.1, -0.03), Vector3(-0.8, -0.35, -0.45), Vector3(0.6, 0.6, -0.3)],
		[0.42, Vector3(-0.04, 0.0, -0.14), Vector3(0.1, 0.15, -1.0), Vector3(0.7, 0.7, 0.0)],
		[0.62, Vector3(0.12, 0.15, -0.02), Vector3(0.6, 0.75, -0.25), Vector3(0.4, 0.3, 1.0)],
		[1.0, Vector3.ZERO, null, null],
	],
	"cima_baixo": [
		[0.0, Vector3.ZERO, null, null],
		[0.25, Vector3(0.0, 0.2, 0.07), Vector3(0.1, 0.85, 0.5), Vector3(0.0, 0.4, -1.0)],
		[0.45, Vector3(-0.08, 0.02, -0.16), Vector3(0.0, 0.1, -1.0), Vector3(0.0, -1.0, 0.0)],
		[0.65, Vector3(-0.1, -0.13, -0.08), Vector3(-0.1, -0.6, -0.8), Vector3(0.0, -0.5, 0.85)],
		[1.0, Vector3.ZERO, null, null],
	],
}
## Quanto a mão anda (escala das chaves): 2,3 = o golpe atravessa a tela inteira.
const AMPLITUDE := Vector3(2.3, 2.0, 1.4)
## Momento (fração do golpe) em que a lâmina passa na frente: é quando o golpe acerta.
const IMPACTO := {"direita_esquerda": 0.38, "esquerda_direita": 0.38, "diagonal_desce": 0.38,
	"diagonal_sobe": 0.38, "cima_baixo": 0.45}
## Duração (s) de cada golpe.
const DURACAO := {"direita_esquerda": 0.34, "esquerda_direita": 0.34, "diagonal_desce": 0.36,
	"diagonal_sobe": 0.36, "cima_baixo": 0.5}
## Onde cada golpe rápido termina (para o próximo sair do lado certo e virar combo).
const TERMINA_ESQUERDA := ["direita_esquerda", "diagonal_desce"]

## Próximo golpe rápido: se o último terminou à esquerda, volta da esquerda (e vice-versa),
## sorteando entre a horizontal e a diagonal para não repetir sempre igual.
static func proximo(ultimo: String) -> String:
	var opcoes: Array = ["esquerda_direita", "diagonal_sobe"] if ultimo in TERMINA_ESQUERDA \
		else ["direita_esquerda", "diagonal_desce"]
	return opcoes[randi() % opcoes.size()]


## Giro do modelo para a lâmina apontar para "lamina" com o gume virado para "gume".
static func giro(lamina: Vector3, gume: Vector3, giro_pivo: float) -> Quaternion:
	# na malha a lâmina vai para -Z e o gume para -Y; o pivô gira giro_pivo em X
	var rx := Basis(Vector3.RIGHT, giro_pivo)
	var a := rx * Vector3(0, 0, -1)
	var b := rx * Vector3(0, -1, 0)
	var local := Basis(a, b, a.cross(b))
	var d := lamina.normalized()
	var m := (gume - d * gume.dot(d)).normalized()
	var alvo := Basis(d, m, d.cross(m))
	return (alvo * local.inverse()).get_rotation_quaternion()


## Pose do golpe "nome" no instante g (0 a 1): [mão, giro]. "parado" é a pose sem golpe.
static func pose(nome: String, g: float, parado: Quaternion, giro_pivo: float) -> Array:
	var chaves: Array = GOLPES[nome]
	g = clampf(g, 0.0, 1.0)
	var i := 0
	while i < chaves.size() - 2 and g > float(chaves[i + 1][0]):
		i += 1
	var k0: Array = chaves[i]
	var k1: Array = chaves[i + 1]
	var u := clampf((g - float(k0[0])) / maxf(float(k1[0]) - float(k0[0]), 0.001), 0.0, 1.0)
	var us := u * u * (3.0 - 2.0 * u)
	# mão numa curva que passa pelas chaves
	var p_antes: Vector3 = chaves[maxi(i - 1, 0)][1]
	var p_depois: Vector3 = chaves[mini(i + 2, chaves.size() - 1)][1]
	var pos := _catmull(p_antes, k0[1], k1[1], p_depois, us) * AMPLITUDE
	var q0 := parado if k0[2] == null else giro(k0[2], k0[3], giro_pivo)
	var q1 := parado if k1[2] == null else giro(k1[2], k1[3], giro_pivo)
	return [pos, q0.slerp(q1, us)]


static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
