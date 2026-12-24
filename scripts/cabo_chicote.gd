class_name CaboChicote
extends MultiMeshInstance3D
## O cabo azul do Chicote desenhado por uma fila de pontos: grosso na mão e fino na ponta, como um
## chicote. As contas do movimento também ficam aqui, para o cabo do jogador, o do amigo e os
## cabos extras (EfeitoEspecial, "cabo") se mexerem do mesmo jeito.

const PONTOS := 49
const GROSSO := 1.15
const FINO := 0.95

static var _malha: CylinderMesh

## Quanto cada pedaço brilha em verde (0 a 1): os "dados" correndo do alicate para a criatura.
var pulso := 0.0
var _relogio := 0.0


func _init() -> void:
	if _malha == null:
		_malha = CylinderMesh.new()
		_malha.top_radius = ModeloChicote.RAIO_CABO
		_malha.bottom_radius = ModeloChicote.RAIO_CABO
		_malha.height = 1.0
		_malha.radial_segments = 6
		_malha.rings = 0
		_malha.material = pintura()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _malha
	multimesh.instance_count = PONTOS - 1
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# os pedaços andam pelo mundo todo quadro: a caixa fixa evita recalcular e sumir na borda da tela
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)


## Cor chapada em duas passadas: a segunda vem depois do Contorno da tela (prioridade 100), que senão
## cobre de preto o que é fino e está longe.
static func pintura() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var por_cima: StandardMaterial3D = m.duplicate()
	por_cima.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	por_cima.render_priority = 101
	# de perto ela some, para o traço preto do Contorno aparecer
	por_cima.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	por_cima.distance_fade_min_distance = 1.2
	por_cima.distance_fade_max_distance = 2.6
	m.next_pass = por_cima
	return m


static func fila() -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(PONTOS)
	return p


## Direita e cima do movimento, para quem bate de "de" para "ate".
static func lados(de: Vector3, ate: Vector3) -> Array[Vector3]:
	var frente := (ate - de).normalized()
	var direita := frente.cross(Vector3.UP)
	direita = Vector3.RIGHT if direita.length_squared() < 0.01 else direita.normalized()
	return [direita, direita.cross(frente)]


## A chicotada. k 0: o cabo está todo jogado para trás. A volta nasce na mão, corre pelo cabo e
## encolhe; o resto vem por cima do ombro atrás dela. k 1: a ponta chegou (é aí que estala).
static func bater(p: PackedVector3Array, de: Vector3, ate: Vector3, k: float, solto: float, t: float) -> void:
	var total := maxf(de.distance_to(ate), 0.05)
	var frente := (ate - de) / total
	var eixos := lados(de, ate)
	var cima := (eixos[0] * 0.50 + eixos[1] * 0.86).normalized()
	var raio := clampf(total * 0.15, 0.10, 0.52) * lerpf(1.0, 0.20, k)
	var andou := total * k
	var arco := PI * raio
	for i in PONTOS:
		var s := float(i) / (PONTOS - 1)
		var d := total * s * solto
		if d <= andou:
			var e := sin(PI * d / maxf(andou, 0.01))
			p[i] = de + frente * d + ondular(eixos, s, t, total) * e
			continue
		var q := d - andou
		if q < arco:
			var ang := q / raio
			p[i] = de + frente * (andou + raio * sin(ang)) + cima * raio * (1.0 - cos(ang))
		else:
			var tras := q - arco
			p[i] = de + frente * (andou - tras) + cima * (raio * 2.0 + sin(tras * 3.4 - k * 7.0) * 0.10 * minf(tras, 1.0))


## A onda que ainda corre pelo cabo depois da pancada (sem as pontas, que quem chama prende).
static func ondular(eixos: Array[Vector3], s: float, t: float, total: float) -> Vector3:
	var forca := minf(total / 3.5, 1.0)
	return (eixos[0] * sin(TAU * (s * 1.45 - t * 2.6)) * 0.17 + eixos[1] * (0.10 + 0.07 * sin(TAU * (s * 2.1 - t * 3.1)))) * forca


## O cabo preso nas duas pontas: a onda morre e ele cede um pouco com o peso.
static func preso(p: PackedVector3Array, ultimo: int, de: Vector3, ate: Vector3, t: float, cede: float) -> void:
	var total := de.distance_to(ate)
	var eixos := lados(de, ate)
	var resto := exp(-t * 7.0)
	var peso := Vector3.DOWN * cede * minf(total / 4.0, 1.0) * smoothstep(0.05, 0.40, t)
	for i in ultimo + 1:
		var s := float(i) / maxi(ultimo, 1)
		p[i] = de.lerp(ate, s) + (ondular(eixos, s, t, total) * resto + peso) * sin(PI * s)


## Voltas do cabo em torno de um corpo, do ponto "inicio" até o fim da fila.
static func enrolar(p: PackedVector3Array, inicio: int, eixo: Vector3, contato: Vector3, voltas: float) -> void:
	var fora := (contato - eixo) * Vector3(1, 0, 1)
	var raio := clampf(fora.length(), 0.24, 0.60)
	var ang := atan2(fora.z, fora.x)
	var n := PONTOS - 1 - inicio
	for i in n:
		var v := float(i + 1) / n
		var a := ang + TAU * voltas * v
		var r := lerpf(fora.length(), raio + 0.05, minf(v * 5.0, 1.0))
		p[inicio + 1 + i] = Vector3(eixo.x + cos(a) * r, contato.y - 0.26 * voltas * v, eixo.z + sin(a) * r)


## O recolher: a ponta sobe num último coice e o cabo volta serpenteando.
static func voltar(p: PackedVector3Array, antes: PackedVector3Array, de: Vector3, ate: Vector3, k: float) -> void:
	var total := de.distance_to(ate)
	var eixos := lados(de, ate)
	var forca := minf(total / 2.5, 1.0)
	var ponta := ate.lerp(de, k * k) + eixos[1] * 0.42 * sin(PI * k) * forca
	var solta := smoothstep(0.0, 0.55, k)
	for i in PONTOS:
		var s := float(i) / (PONTOS - 1)
		var onda := eixos[0] * 0.30 * sin(TAU * (s * 1.3 + k * 1.5)) + eixos[1] * 0.16
		var novo := de.lerp(ponta, s) + onda * sin(PI * s) * forca * (1.0 - k * 0.6)
		p[i] = antes[i].lerp(novo, maxf(solta, (1.0 - s) * (1.0 - s)))


func desenhar(p: PackedVector3Array, dt: float) -> void:
	_relogio += dt
	var mm := multimesh
	for i in PONTOS - 1:
		var eixo := p[i + 1] - p[i]
		var comp := eixo.length()
		if comp < 0.0005:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), p[i]))
			continue
		var s := float(i) / (PONTOS - 2)
		var g := lerpf(GROSSO, FINO, s)
		var y := eixo / comp
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(x * g, y * (comp + 0.012), x.cross(y) * g), (p[i] + p[i + 1]) * 0.5))
		var cor := ModeloChicote.AZUL if i % 6 < 4 else ModeloChicote.AZUL.darkened(0.20)
		if pulso > 0.0:
			var brilho := smoothstep(0.72, 1.0, fposmod(s * 2.0 - _relogio * 4.5, 1.0)) * pulso
			cor = cor.lerp(ModeloChicote.CONTATO, brilho)
		mm.set_instance_color(i, cor)
