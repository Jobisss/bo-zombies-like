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
var _fonte := SystemFont.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800
	if _anel == null:
		_anel = TorusMesh.new()
		_anel.inner_radius = 0.94
		_anel.outer_radius = 1.0
		_anel.rings = 40
		_anel.ring_segments = 4
		_caixa = BoxMesh.new()
		_onda = _malha_onda()


## tipo: "anel" (centro a, raio valor), "raio" (de a até b, largura valor), "onda" (de a até b em
## valor segundos), "varredura" (em volta de a, raio valor) ou "palavra" (texto em cima de a).
func mostrar(tipo: String, a: Vector3, b: Vector3, valor: float, cor: Color, texto: String) -> void:
	match tipo:
		"anel":
			_mostrar_anel(a, valor, cor)
		"raio":
			_mostrar_raio(a, b, valor, cor)
		"onda":
			_mostrar_onda(a, b, valor, cor)
		"varredura":
			_mostrar_varredura(a, valor, cor)
		"palavra":
			_mostrar_palavra(a, texto, cor)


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


func _mostrar_onda(de: Vector3, ate: Vector3, tempo: float, cor: Color) -> void:
	if de.distance_to(ate) < 0.1:
		return
	for k in 2:
		var mi := _peca(_onda, TINTA if k == 0 else cor)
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


func _mostrar_palavra(ponto: Vector3, texto: String, cor: Color) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = _fonte
	l.font_size = 72
	l.outline_size = 22
	l.pixel_size = 0.0042
	l.modulate = cor
	l.outline_modulate = TINTA
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 12
	l.outline_render_priority = 11
	add_child(l)
	l.global_position = ponto
	l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)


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
