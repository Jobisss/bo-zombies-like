class_name EfeitoEspecial
extends Node3D
## Desenho dos ataques especiais, no estilo HQ: anel de choque, risco, onda, varredura e palavrão.
## Só visual e só com os pontos recebidos: o mesmo mostrar() serve para o tiro de um amigo.
## Tudo sem sombra, sem luz e com poucos triângulos; cada desenho se apaga sozinho.

const TINTA := Color("#211C2B")
const ALTURA_VARREDURA := 0.45

static var _anel: TorusMesh
static var _caixa: BoxMesh
static var _onda: ArrayMesh
static var _morcego: ArrayMesh
static var _esfera: SphereMesh
static var _fonte: SystemFont
var _moedas: Moedas
var _espiritos: EspiritosLuto
var _gotas: GotasSangue
var _grito: GritoEstrela
var _descargas: RaioSaltador


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	fonte()
	if _anel == null:
		_anel = TorusMesh.new()
		_anel.inner_radius = 0.94
		_anel.outer_radius = 1.0
		_anel.rings = 40
		_anel.ring_segments = 4
		_caixa = BoxMesh.new()
		_esfera = SphereMesh.new()
		_esfera.radius = 1.0
		_esfera.height = 2.0
		_esfera.radial_segments = 10
		_esfera.rings = 5
		_onda = _malha_onda()
		_morcego = _malha_morcego()


## tipo: "buraco" (BuracoNegro que voa de b e abre em a), "alma"/"bola"/"tecla" (voa de a até b em valor segundos),
## "anel" (centro a, raio valor), "raio" (de a até b, largura valor), "cabo" (chicotada de a até b), "onda" e "morcego" (de a até b em
## valor segundos), "varredura" (em volta de a, raio valor), "moedas" (saltam de a), "grito" (GritoEstrela de a até b), "gotas" (voam de a até b), "descarga" (RaioSaltador da Ping & Pong de a até b, daqui a valor segundos), "espirito" (voa de a até b em valor s), "cafe_onda" (OndaCafe de a até b em valor s) ou "palavra" (texto em cima de a).
func mostrar(tipo: String, a: Vector3, b: Vector3, valor: float, cor: Color, texto: String) -> void:
	match tipo:
		"anel":
			_mostrar_anel(a, valor, cor)
		"raio":
			_mostrar_raio(a, b, valor, cor)
		"cabo":
			_mostrar_cabo(a, b)
		"onda":
			_mostrar_onda(_onda, a, b, valor, cor)
		"morcego":
			_mostrar_onda(_morcego, a, b, valor, cor)
		"varredura":
			_mostrar_varredura(a, valor, cor)
		"palavra":
			_mostrar_palavra(a, texto, cor)
		"moedas":
			if not is_instance_valid(_moedas) or _moedas.is_queued_for_deletion():
				_moedas = Moedas.new()
				add_child(_moedas)
			_moedas.soltar(a)
		"gotas":
			if not is_instance_valid(_gotas) or _gotas.is_queued_for_deletion():
				_gotas = GotasSangue.new()
				add_child(_gotas)
			_gotas.soltar(a, b)
		"espirito":  # texto = "número|nome|bate"
			if not is_instance_valid(_espiritos) or _espiritos.is_queued_for_deletion():
				_espiritos = EspiritosLuto.new()
				add_child(_espiritos)
			var partes := texto.split("|")
			_espiritos.trecho(clampi(int(partes[0]), 0, EspeciaisArmas.ESPIRITOS - 1), partes[1], a, b, valor, partes[2] == "1")
		"buraco":  # a = meio, b = cano, texto = "segundos aberto|chão em relação ao meio|tamanho da bola"
			var p := texto.split("|")
			add_child(BuracoNegro.new(b, a, minf(valor, 7.0), clampf(float(p[0]), 0.1, 8.0), float(p[1]), clampf(float(p[2]), 0.1, 1.5)))
		"cafe_onda":  # Onda de Café de a até b em valor segundos
			add_child(OndaCafe.new(a, b, clampf(valor, 0.1, 3.0)))
		"grito":  # tiro da EscoPTa turbinada de um amigo: b = onde a mira bateu, valor 2 = Tambor Sem Fim
			var pontos := PackedVector3Array([b])
			var base := Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT) if a.distance_to(b) > 0.1 else Basis.IDENTITY
			for i in 5:
				var longe := a.distance_to(b)
				pontos.append(b + base * Vector3(randf_range(-0.07, 0.07), randf_range(-0.07, 0.07), 0) * longe)
			gritar(a, pontos, valor > 1.5)
		"descarga":  # texto = "0 Ping, 1 Pong|0 = tiro, 1 = salto, 2 = raio que cai, 3 = entre as pistolas"
			if not is_instance_valid(_descargas) or _descargas.is_queued_for_deletion():
				_descargas = RaioSaltador.new()
				add_child(_descargas)
			var d := texto.split("|")
			_descargas.cair(a, b, clampi(int(d[0]), 0, 1), clampi(int(d[1]), 0, 3), clampf(valor, 0.0, 1.0))
		"alma", "bola", "tecla":
			_mostrar_voo(tipo, a, b, valor, cor, texto)


func gritar(de: Vector3, pontos: PackedVector3Array, forte: bool) -> void:
	if not is_instance_valid(_grito) or _grito.is_queued_for_deletion():
		_grito = GritoEstrela.new()
		add_child(_grito)
	_grito.soltar(de, pontos, forte)


func limpar() -> void:
	for n in get_children():
		n.queue_free()


static func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = cor
	return m


func _peca(malha: Mesh, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _material(cor)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _mostrar_anel(centro: Vector3, raio: float, cor: Color) -> void:
	# o de nanquim é um pouco maior e mais grosso: vira o contorno do colorido
	for k in 2:
		var mi := _peca(_anel, TINTA if k == 0 else cor)
		mi.global_position = centro + Vector3.UP * (0.0 if k == 0 else 0.03)
		mi.scale = Vector3(0.3, 1.0, 0.3)
		var fim := raio * (1.02 if k == 0 else 1.0)
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3(fim, 3.0 if k == 0 else 2.0, fim), 0.34).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mi.material_override, "albedo_color:a", 0.0, 0.2).set_delay(0.2)
		tw.tween_callback(mi.queue_free)


## Um cabo extra do Chicote: bate como o da mão, segura um instante e volta.
func _mostrar_cabo(de: Vector3, ate: Vector3) -> void:
	if de.distance_to(ate) < 0.2:
		return
	var cabo := CaboChicote.new()
	add_child(cabo)
	var pontos := CaboChicote.fila()
	var antes: Array[PackedVector3Array] = [CaboChicote.fila()]
	var tempo := [0.0]
	var mover := func(t: float) -> void:
		var dt: float = t - tempo[0]
		tempo[0] = t
		if t < 0.18:
			var k := t / 0.18
			CaboChicote.bater(pontos, de, ate, k * k, 1.0, t - 0.18)
			antes[0] = pontos.duplicate()
		elif t < 0.40:
			CaboChicote.preso(pontos, CaboChicote.PONTOS - 1, de, ate, t - 0.18, 0.15)
			cabo.pulso = 1.0
			antes[0] = pontos.duplicate()
		else:
			cabo.pulso = 0.0
			CaboChicote.voltar(pontos, antes[0], de, ate, (t - 0.40) / 0.22)
		cabo.desenhar(pontos, dt)
	mover.call(0.0)
	var tw := cabo.create_tween()
	tw.tween_method(mover, 0.0, 0.62, 0.62)
	tw.tween_callback(cabo.queue_free)


func _mostrar_raio(de: Vector3, ate: Vector3, largura: float, cor: Color) -> void:
	var comp := de.distance_to(ate)
	if comp < 0.1:
		return
	var cima := Vector3.RIGHT if absf((ate - de).normalized().y) > 0.98 else Vector3.UP
	var base := Basis.looking_at(ate - de, cima)
	for k in 2:
		var mi := _peca(_caixa, Color(TINTA, 0.55) if k == 0 else cor)
		var l := largura * (1.9 if k == 0 else 1.0)
		mi.global_transform = Transform3D(base * Basis.from_scale(Vector3(l, l, comp)), (de + ate) * 0.5)
		mi.sorting_offset = float(k)
		var tw := mi.create_tween()
		tw.tween_interval(0.05)
		tw.tween_property(mi, "scale", Vector3(l * 0.1, l * 0.1, comp), 0.16)
		tw.tween_callback(mi.queue_free)


func _mostrar_onda(malha: Mesh, de: Vector3, ate: Vector3, tempo: float, cor: Color) -> void:
	if de.distance_to(ate) < 0.1:
		return
	for k in 2:
		var mi := _peca(malha, TINTA if k == 0 else cor)
		mi.global_transform = Transform3D(Basis.looking_at(ate - de, Vector3.UP), de)
		mi.scale = Vector3.ONE * (1.1 if k == 0 else 1.0)
		mi.sorting_offset = float(k)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", ate, maxf(tempo, 0.05))
		tw.parallel().tween_property(mi.material_override, "albedo_color:a", 0.0, 0.14).set_delay(maxf(tempo - 0.1, 0.0))
		tw.tween_callback(mi.queue_free)


func _mostrar_varredura(centro: Vector3, raio: float, cor: Color) -> void:
	var piv := Node3D.new()
	add_child(piv)
	piv.global_position = centro
	# o feixe e um rastro curto atrás dele
	for k in 5:
		var mi := MeshInstance3D.new()
		mi.mesh = _caixa
		mi.material_override = _material(Color(Color.WHITE.lerp(cor, minf(k * 0.5, 1.0)), 1.0 - 0.2 * k))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(mi)
		var b := Basis(Vector3.UP, -0.13 * k)
		mi.transform = Transform3D(b * Basis.from_scale(Vector3(0.06, 0.06, raio)), b * Vector3(0, 0, -raio * 0.5))
	var tw := piv.create_tween()
	tw.tween_property(piv, "rotation:y", TAU, 0.42)
	tw.tween_callback(piv.queue_free)


## Uma palavra e uma peça paradas, para a placa de vídeo já conhecer as duas pinturas (VisualTurbo.aquecer).
static func amostra() -> Node3D:
	var no := Node3D.new()
	no.add_child(_rotulo("ADEUS!", Color.WHITE, fonte()))
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_override = _material(Color.WHITE)
	no.add_child(mi)
	return no


static func fonte() -> SystemFont:
	if _fonte == null:
		_fonte = SystemFont.new()
		_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
		_fonte.font_weight = 800
	return _fonte


static func _rotulo(texto: String, cor: Color, letra: Font) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font = letra
	l.font_size = 72
	l.outline_size = 22
	l.pixel_size = 0.0042
	l.modulate = cor
	l.outline_modulate = TINTA
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 12
	l.outline_render_priority = 11
	return l


func _mostrar_palavra(ponto: Vector3, texto: String, cor: Color) -> void:
	var l := _rotulo(texto, cor, _fonte)
	add_child(l)
	l.global_position = ponto
	l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)


## Coisa pequena que voa de a até b em "tempo" s: alma (faz curva), bolinha ou tecla com letra.
func _mostrar_voo(tipo: String, de: Vector3, ate: Vector3, tempo: float, cor: Color, texto: String) -> void:
	var piv := Node3D.new()
	add_child(piv)
	piv.global_position = de
	var malha: Mesh = _caixa if tipo == "tecla" else _esfera
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = malha
		mi.material_override = _material(TINTA if k == 0 else cor)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.sorting_offset = float(k)
		var t := 0.16 if tipo == "tecla" else (0.17 if tipo == "alma" else 0.07)
		mi.scale = Vector3.ONE * (t * (1.35 if k == 0 else 1.0))
		piv.add_child(mi)
	if tipo == "alma" or tipo == "tecla":
		var l := Label3D.new()
		l.text = texto if tipo == "tecla" else "• •"
		l.font = _fonte
		l.font_size = 48
		l.outline_size = 0
		l.pixel_size = 0.003
		l.modulate = TINTA
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		piv.add_child(l)
	var alto := 0.9 if tipo == "alma" else 0.0
	var tw := piv.create_tween()
	tw.tween_method(func(k: float) -> void:
		piv.global_position = de.lerp(ate, k) + Vector3.UP * sin(k * PI) * alto, 0.0, 1.0, maxf(tempo, 0.05))
	tw.tween_callback(piv.queue_free)


## Meia-lua deitada, de ponta a ponta 3,4 m, com a barriga para a frente (-Z).
static func _malha_onda() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 17:
		var t := float(i) / 16.0
		var ang := lerpf(-1.25, 1.25, t)
		var grossa := sin(t * PI) * 0.55
		var fora := Vector3(sin(ang) * 1.8, 0.0, -cos(ang) * 1.8 + 0.6)
		st.add_vertex(fora)
		st.add_vertex(fora + Vector3(0, 0, grossa + 0.02))
	return st.commit()


## Morcego deitado de asas abertas, 3,8 m de ponta a ponta, voando para a frente (-Z): a Onda de Fibra.
static func _malha_morcego() -> ArrayMesh:
	# metade direita: [x, z da frente, z de trás]; a beira de trás tem os gomos da asa
	const ASA := [
		[0.0, -0.62, 0.34], [0.12, -0.60, 0.30], [0.16, -0.92, 0.28], [0.30, -0.54, 0.22], [0.42, -0.46, 0.42],
		[0.60, -0.56, 0.10], [0.80, -0.68, 0.04], [0.98, -0.72, 0.30], [1.18, -0.62, -0.02], [1.36, -0.50, -0.02],
		[1.52, -0.36, 0.26], [1.68, -0.18, 0.12], [1.90, 0.22, 0.24],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in ASA.size() * 2 - 1:
		var k := i - (ASA.size() - 1)
		var q: Array = ASA[absi(k)]
		var alto := 0.16 * absf(float(q[0])) * absf(float(q[0])) * 0.5  # pontas das asas para cima
		st.add_vertex(Vector3(signf(k) * float(q[0]), alto, q[1]))
		st.add_vertex(Vector3(signf(k) * float(q[0]), alto, q[2]))
	return st.commit()
