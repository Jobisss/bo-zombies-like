class_name Chefes
extends Node
## Os dois chefes do térreo (etapa 4). Cada um é uma criatura da Horda (Zumbi) com este nó por
## filho, que troca o visual e dá o golpe especial:
##   - Encarregado (43, Galpão): Pesado maior, colete laranja refletivo, ombreiras e crachá. Faz a
##     investida: bate o pé (aviso), corre muito rápido na direção do jogador e fica tonto.
##   - Nó Fantasma (44, Arena): a Pong corrompida. Monitor CRT com rosto + 3 servidores + cabos,
##     flutuando em cima do pedestal (não anda). Solta um pulso em anel no chão (aviso vermelho
##     antes; pule para passar). Com metade da vida chama Corredores. Vencido, mostra o rosto da
##     Pong e some num brilho.
## Custo: Encarregado +3 desenhos; Nó Fantasma ~4 (malha única com cores no vértice + tela + anel).

const LARANJA := Color("#F28C28")
const REFLETIVO := Color("#E8EEF2")
const AMEIXA := Color("#6E4A6B")
const GRAFITE := Color("#423749")
const LILAS := Color("#B9A0D6")
const CIANO := Color("#7FE8E0")
const VERMELHO := Color("#FF5A6A")

## Encarregado
const ESCALA_ENCARREGADO := 1.18
const INVESTIDA_ESPERA := 6.5
const INVESTIDA_AVISO := 0.75
const INVESTIDA_TEMPO := 1.1
const INVESTIDA_RITMO := 3.4
const INVESTIDA_DANO := 30.0
const TONTO := 1.4

## Nó Fantasma
const PULSO_ESPERA := 7.0
const PULSO_ESPERA_FASE2 := 4.6
const PULSO_AVISO := 1.2
const PULSO_TEMPO := 1.7
const PULSO_RAIO := 13.0
const PULSO_FAIXA := 0.7
const PULSO_DANO := 22.0
const CORREDORES_FASE2 := 4
const ALTURA_FLUTUA := 0.18
const ESCALA_NO := 1.35

var qual := ""
var z: Zumbi
var horda: Horda
## estado do golpe: "", "aviso", "golpe", "tonto"
var golpe := ""
var t_golpe := 0.0
var fase2 := false
var pulsos := 0  # quantos pulsos já saíram (para os testes)

var _espera := 3.0
var _visual: Node3D
var _tela: MeshInstance3D
var _rosto := ""
var _t_rosto := 0.0
var _anel: MeshInstance3D
var _anel_mat: StandardMaterial3D
var _acertou := false
var _t := 0.0
var _vida_antes := 0.0
var _dir := Vector3.ZERO
var _fim := false

static var _faces := {}


static func vestir(criatura: Zumbi, nome: String, h: Horda) -> Chefes:
	var c := Chefes.new()
	c.name = "Chefe"
	c.qual = nome
	c.z = criatura
	c.horda = h
	criatura.add_child(c)
	return c


func _ready() -> void:
	_vida_antes = z.vida
	match qual:
		"encarregado":
			_vestir_encarregado()
		"no_fantasma":
			_montar_no_fantasma()


func _process(delta: float) -> void:
	if not is_instance_valid(z):
		return
	_t += delta
	if z.morto:
		if not _fim:
			_fim = true
			_acabar()
		return
	match qual:
		"encarregado":
			_investida(delta)
		"no_fantasma":
			_flutuar(delta)
			_pulso(delta)
	_vida_antes = z.vida


func _som(nome: String) -> void:
	var s := SonsCenas.de(self)
	if s:
		s.tocar(nome)


func _jogador() -> Node3D:
	return z.alvo if is_instance_valid(z.alvo) else null


# ------------------------------------------------------------------ Encarregado
func _vestir_encarregado() -> void:
	var v: Node3D = z.get_node("Visual")
	v.scale = Vector3.ONE * ESCALA_ENCARREGADO
	var tronco := ModeloZumbi.caixa_osso(z.tipo, ModeloZumbi.Osso.TRONCO)
	if tronco.size == Vector3.ZERO:
		tronco = AABB(Vector3(-0.3, 0.0, -0.2), Vector3(0.6, 0.6, 0.4))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# colete: frente e costas laranja, faixas refletivas, alças
	var c := tronco.get_center()
	var s := tronco.size * Vector3(1.08, 0.72, 1.12)
	var y0 := tronco.position.y + tronco.size.y * 0.22
	var cv := Vector3(c.x, y0 + s.y * 0.5, c.z)
	_caixa(st, cv + Vector3(0, 0, -s.z * 0.5), Vector3(s.x, s.y, 0.04), LARANJA)
	_caixa(st, cv + Vector3(0, 0, s.z * 0.5), Vector3(s.x, s.y, 0.04), LARANJA)
	_caixa(st, cv + Vector3(-s.x * 0.5, 0, 0), Vector3(0.04, s.y, s.z), LARANJA.darkened(0.1))
	_caixa(st, cv + Vector3(s.x * 0.5, 0, 0), Vector3(0.04, s.y, s.z), LARANJA.darkened(0.1))
	for fy in [-0.22, 0.12]:
		for fz in [-1.0, 1.0]:
			_caixa(st, cv + Vector3(0, s.y * fy, fz * (s.z * 0.5 + 0.022)), Vector3(s.x * 1.01, s.y * 0.1, 0.012), REFLETIVO)
	# crachá no peito (frente = -Z)
	_caixa(st, cv + Vector3(s.x * 0.22, s.y * 0.3, -s.z * 0.5 - 0.035), Vector3(0.1, 0.13, 0.015), Color("#F6EBDD"))
	_caixa(st, cv + Vector3(s.x * 0.22, s.y * 0.36, -s.z * 0.5 - 0.045), Vector3(0.07, 0.03, 0.006), Color("#3F6390"))
	_caixa(st, cv + Vector3(s.x * 0.22, s.y * 0.48, -s.z * 0.5 - 0.03), Vector3(0.012, 0.12, 0.01), LILAS)
	z._anexo(ModeloZumbi.Osso.TRONCO).add_child(_malha(st, "Colete"))
	# ombreiras (no começo de cada braço) com rebite
	for osso in [ModeloZumbi.Osso.BRACO_E, ModeloZumbi.Osso.BRACO_D]:
		var b := ModeloZumbi.caixa_osso(z.tipo, osso)
		var lado := b.size.x if b.size != Vector3.ZERO else 0.2
		var so := SurfaceTool.new()
		so.begin(Mesh.PRIMITIVE_TRIANGLES)
		_caixa(so, Vector3(0, 0.05, 0), Vector3(lado * 1.5, 0.1, lado * 1.4), GRAFITE)
		_caixa(so, Vector3(0, 0.1, 0), Vector3(lado * 1.2, 0.06, lado * 1.1), LARANJA)
		_caixa(so, Vector3(0, 0.15, 0), Vector3(0.04, 0.03, 0.04), REFLETIVO)
		z._anexo(osso).add_child(_malha(so, "Ombreira"))


func _investida(delta: float) -> void:
	var j := _jogador()
	if j == null:
		return
	var v: Node3D = z.get_node("Visual")
	var plano := Vector3(j.global_position.x - z.global_position.x, 0, j.global_position.z - z.global_position.z)
	var dist := plano.length()
	match golpe:
		"":
			_espera -= delta
			if _espera <= 0.0 and dist > 3.5 and dist < 15.0 and absf(j.global_position.y - z.global_position.y) < 1.3:
				golpe = "aviso"
				t_golpe = INVESTIDA_AVISO
				_som("pisada")
				z.ritmo = 0.0
				_dir = plano.normalized()
		"aviso":
			# bate o pé: o corpo treme e abaixa o ombro
			t_golpe -= delta
			v.position.x = sin(_t * 60.0) * 0.04
			v.rotation.x = lerpf(v.rotation.x, -0.25, delta * 8.0)
			if t_golpe <= 0.0:
				golpe = "golpe"
				t_golpe = INVESTIDA_TEMPO
				z.ritmo = INVESTIDA_RITMO
				_acertou = false
				v.position.x = 0.0
		"golpe":
			t_golpe -= delta
			if not _acertou and dist < 1.5:
				_acertou = true
				horda.ferir_jogador(INVESTIDA_DANO, z)
				t_golpe = minf(t_golpe, 0.15)
			if t_golpe <= 0.0:
				golpe = "tonto"
				t_golpe = TONTO
				z.ritmo = 0.0
		"tonto":
			t_golpe -= delta
			v.rotation.x = lerpf(v.rotation.x, 0.0, delta * 4.0)
			v.rotation.z = sin(_t * 7.0) * 0.12
			if t_golpe <= 0.0:
				golpe = ""
				_espera = INVESTIDA_ESPERA
				z.ritmo = 1.0
				v.rotation.z = 0.0


# ------------------------------------------------------------------ Nó Fantasma
func _montar_no_fantasma() -> void:
	z.fixo = true
	(z.get_node("Visual") as Node3D).visible = false
	_visual = Node3D.new()
	_visual.name = "NoFantasma"
	_visual.scale = Vector3.ONE * ESCALA_NO
	z.add_child(_visual)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 3 servidores empilhados (de baixo para cima), com LEDs menta e frisos
	for k in 3:
		var y := 0.18 + k * 0.32
		var lar := 0.9 - k * 0.04
		_caixa(st, Vector3(0, y, 0), Vector3(lar, 0.26, 0.62), Color("#C9B8DE"))
		_caixa(st, Vector3(0, y, -0.315), Vector3(lar * 0.92, 0.18, 0.01), AMEIXA)
		_caixa(st, Vector3(0, y - 0.15, 0), Vector3(lar * 0.8, 0.04, 0.5), GRAFITE)
		for l in 3:
			_caixa(st, Vector3(0.18 + l * 0.08, y, -0.325), Vector3(0.045, 0.045, 0.01), Color("#7FE0B0"))
		_caixa(st, Vector3(-0.22, y, -0.325), Vector3(0.22, 0.03, 0.01), LILAS)
	# monitor CRT em cima: caixa funda, moldura e as abas de "brilho" em volta
	_caixa(st, Vector3(0, 1.38, 0.08), Vector3(0.86, 0.66, 0.62), Color("#B9A0D6"))
	_caixa(st, Vector3(0, 1.38, 0.42), Vector3(0.6, 0.48, 0.2), Color("#A48BC4"))
	_caixa(st, Vector3(0, 1.38, -0.24), Vector3(0.9, 0.7, 0.04), Color("#8E6FB0"))
	# cabos laranja: dois de cada lado, saindo do monitor e voltando nos servidores
	for lado in [-1.0, 1.0]:
		for k in 2:
			var y0: float = 1.25 - k * 0.42
			var y1: float = 0.5 - k * 0.3
			var pts := []
			for i in 7:
				var t := i / 6.0
				var x: float = lado * (0.45 + sin(t * PI) * 0.32)
				pts.append(Vector3(x, lerpf(y0, y1, t), 0.0))
			for i in 6:
				_tubo(st, pts[i], pts[i + 1], 0.055, Color("#F2A65A"))
	_visual.add_child(_malha(st, "Corpo"))
	# tela do rosto (textura trocável)
	_tela = MeshInstance3D.new()
	_tela.name = "Tela"
	var q := QuadMesh.new()
	q.size = Vector2(0.72, 0.54)
	_tela.mesh = q
	_tela.position = Vector3(0, 1.38, -0.265)
	_tela.rotation.y = PI  # o quadro olha para +Z; a frente da criatura é -Z
	_tela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(_tela)
	_trocar_rosto("bravo")
	# raios de "sinal" em volta da tela, como no concept
	var raios := SurfaceTool.new()
	raios.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var a := deg_to_rad(-70.0 + k * 23.3)
		var p := Vector3(sin(a) * 0.78, 1.42 + cos(a) * 0.62, -0.1)
		_caixa(raios, p, Vector3(0.14, 0.07, 0.02), CIANO, a)
	var mr := _malha(raios, "Raios")
	mr.material_override = Catalogo.material(CIANO, true)
	_visual.add_child(mr)
	# o monitor é a cabeça: tiro ali vale o dobro (mesma camada da cabeça da criatura)
	var cab := StaticBody3D.new()
	cab.collision_layer = Zumbi.CAMADA
	cab.collision_mask = 0
	cab.set_meta("boneco", z)
	cab.set_meta("parte", "cabeca")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.9, 0.7, 0.7)
	cs.shape = bx
	cs.position = Vector3(0, 1.38, 0.06)
	cab.add_child(cs)
	_visual.add_child(cab)
	z.add_collision_exception_with(cab)
	# corpo de servidores: tiro conta no tronco
	var srv := StaticBody3D.new()
	srv.collision_layer = Zumbi.CAMADA_ACERTO
	srv.collision_mask = 0
	srv.set_meta("boneco", z)
	srv.set_meta("parte", "tronco")
	var cs2 := CollisionShape3D.new()
	var bx2 := BoxShape3D.new()
	bx2.size = Vector3(0.95, 1.0, 0.7)
	cs2.shape = bx2
	cs2.position = Vector3(0, 0.5, 0)
	srv.add_child(cs2)
	_visual.add_child(srv)
	z.add_collision_exception_with(srv)
	# anel do pulso (escondido até o golpe)
	_anel = MeshInstance3D.new()
	_anel.name = "Pulso"
	var t := TorusMesh.new()
	t.rings = 48
	t.ring_segments = 4
	_anel.mesh = t
	_anel_mat = StandardMaterial3D.new()
	_anel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_anel_mat.albedo_color = VERMELHO
	_anel.material_override = _anel_mat
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anel.visible = false
	z.add_child(_anel)
	_anel.top_level = true


func _flutuar(delta: float) -> void:
	_visual.position.y = ALTURA_FLUTUA + sin(_t * 1.6) * 0.08
	_visual.rotation.y = sin(_t * 0.5) * 0.12
	var j := _jogador()
	if j:
		var d := j.global_position - z.global_position
		z.rotation.y = lerp_angle(z.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-6.0 * delta))
	# rosto: "dano" um instante quando leva tiro
	if z.vida < _vida_antes - 0.01:
		_trocar_rosto("dano")
		_t_rosto = 0.25
	if _t_rosto > 0.0:
		_t_rosto -= delta
		if _t_rosto <= 0.0:
			_trocar_rosto("bravo")
	# fase 2 com metade da vida: chama Corredores e pulsa mais rápido
	if not fase2 and z.vida <= z.vida_max * 0.5:
		fase2 = true
		_chamar_corredores()


func _chamar_corredores() -> void:
	horda._anunciar("O Nó Fantasma chamou reforços!")
	for k in CORREDORES_FASE2:
		var p := horda._escolher_ponto(5.0)
		if p.is_empty() or horda.vivos.size() >= Horda.MAX_VIVOS:
			return
		horda.nascer(ModeloZumbi.Tipo.CORREDOR, true, p["pos"], p.get("giro", 0.0))


func _pulso(delta: float) -> void:
	var centro := Vector3(z.global_position.x, z.global_position.y + 0.08, z.global_position.z)
	var t := _anel.mesh as TorusMesh
	match golpe:
		"":
			_espera -= delta
			if _espera <= 0.0 and z._nascendo <= 0.0:
				golpe = "aviso"
				t_golpe = PULSO_AVISO
				_som("pulso_aviso")
				_anel.visible = true
				_trocar_rosto("bravo")
		"aviso":
			# anel vermelho piscando em volta do pedestal: vai sair o pulso
			t_golpe -= delta
			t.inner_radius = 1.55
			t.outer_radius = 1.75
			_anel_mat.albedo_color = VERMELHO if fmod(_t, 0.2) < 0.1 else Color("#FFD0D4")
			_anel.global_position = centro
			if t_golpe <= 0.0:
				golpe = "golpe"
				t_golpe = 0.0
				_acertou = false
				_anel_mat.albedo_color = VERMELHO
				_som("pulso")
		"golpe":
			t_golpe += delta
			var r := lerpf(1.7, PULSO_RAIO, clampf(t_golpe / PULSO_TEMPO, 0.0, 1.0))
			t.inner_radius = maxf(r - 0.18, 0.1)
			t.outer_radius = r + 0.18
			_anel.global_position = centro
			var j := _jogador()
			if j and not _acertou:
				var dj := Vector2(j.global_position.x - centro.x, j.global_position.z - centro.z).length()
				var no_chao := j.global_position.y - centro.y < 0.45
				if absf(dj - r) < PULSO_FAIXA * 0.5 + 0.3 and no_chao:
					_acertou = true
					horda.ferir_jogador(PULSO_DANO, z)
			if t_golpe >= PULSO_TEMPO:
				golpe = ""
				pulsos += 1
				_anel.visible = false
				_espera = PULSO_ESPERA_FASE2 if fase2 else PULSO_ESPERA


## Vencido: a tela mostra o rosto da Pong, o corpo sobe, encolhe e some num brilho ciano.
func _acabar() -> void:
	if qual != "no_fantasma" or _visual == null:
		return
	if is_instance_valid(_anel):
		_anel.visible = false
	_trocar_rosto("pong")
	var mundo := z.get_parent()
	var g := _visual.global_transform
	_visual.get_parent().remove_child(_visual)
	mundo.add_child(_visual)
	_visual.global_transform = g
	for b in _visual.find_children("*", "StaticBody3D", true, false):
		b.queue_free()
	var vis := _visual
	var tw := vis.create_tween()
	tw.tween_property(vis, "position:y", vis.position.y + 0.6, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(vis, "scale", Vector3(1.3, 0.02, 1.3), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(vis.queue_free)


# ------------------------------------------------------------------ rostos do CRT
func _trocar_rosto(nome: String) -> void:
	if _tela == null or _rosto == nome:
		return
	_rosto = nome
	if not _faces.has(nome):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = ImageTexture.create_from_image(rosto(nome))
		_faces[nome] = m
	_tela.material_override = _faces[nome]


## Rosto pixelado da tela: "bravo" (olhos laranja de sobrancelha baixa, sorriso torto), "dano"
## (olhos de X) e "pong" (a Pong de volta: olhos lilás grandes, bochecha rosa, orelhinhas).
static func rosto(nome: String) -> Image:
	var img := Image.create_empty(48, 36, false, Image.FORMAT_RGB8)
	var fundo := Color("#3B2A4A") if nome != "pong" else Color("#2E4A52")
	img.fill(fundo)
	for y in range(0, 36, 3):  # linhas do CRT
		img.fill_rect(Rect2i(0, y, 48, 1), fundo.darkened(0.25))
	var olho := Color("#FFB347")
	match nome:
		"bravo":
			for lado in [0, 1]:
				var x: int = 12 if lado == 0 else 30
				img.fill_rect(Rect2i(x, 13, 7, 6), olho)
				img.fill_rect(Rect2i(x + 2, 15, 3, 3), Color("#3B2A4A"))
				for k in 7:  # sobrancelha em V
					var dy := k if lado == 0 else 6 - k
					img.fill_rect(Rect2i(x + k, 7 + dy / 2, 1, 2), olho)
			for k in 12:  # sorriso torto
				img.fill_rect(Rect2i(18 + k, 26 + int(abs(k - 6) / 3.0) - (1 if k > 8 else 0), 1, 2), olho)
		"dano":
			var c := Color("#FF5A6A")
			for lado in [0, 1]:
				var x: int = 12 if lado == 0 else 30
				for k in 7:
					img.fill_rect(Rect2i(x + k, 11 + k, 2, 2), c)
					img.fill_rect(Rect2i(x + 6 - k, 11 + k, 2, 2), c)
			img.fill_rect(Rect2i(19, 25, 10, 4), c)
		"pong":
			var l := Color("#D8C8FF")
			for x in [9, 33]:  # orelhinhas em cima
				img.fill_rect(Rect2i(x, 1, 5, 6), Color("#F2B8C6"))
			for lado in [0, 1]:
				var x: int = 13 if lado == 0 else 28
				img.fill_rect(Rect2i(x, 11, 7, 9), l)
				img.fill_rect(Rect2i(x + 3, 13, 3, 4), Color("#2E4A52"))
				img.fill_rect(Rect2i(x + 4, 13, 1, 1), Color.WHITE)
				img.fill_rect(Rect2i(x - 2 + lado * 6, 22, 5, 2), Color("#F28FA8"))
			for k in 8:  # sorriso
				img.fill_rect(Rect2i(20 + k, 26 + (1 if k in [0, 7] else 2) - (1 if k in [0, 7] else 0), 1, 1), l)
			img.fill_rect(Rect2i(23, 23, 2, 1), Color("#F28FA8"))
	return img


# ------------------------------------------------------------------ malhas
func _malha(st: SurfaceTool, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Caixa com cor no vértice e uma sombra simples por face (cima claro, lados médios, baixo escuro).
static func _caixa(st: SurfaceTool, c: Vector3, t: Vector3, cor: Color, giro_z: float = 0.0) -> void:
	var h := t * 0.5
	var b := Basis(Vector3.BACK, giro_z)
	var faces := [
		[Vector3.UP, 1.0], [Vector3.DOWN, 0.62], [Vector3.RIGHT, 0.86], [Vector3.LEFT, 0.8], [Vector3.BACK, 0.92], [Vector3.FORWARD, 0.9]]
	for f in faces:
		var n: Vector3 = f[0]
		var u := Vector3(n.y, n.z, n.x)
		var v := n.cross(u)
		var cc := Color(cor.r * f[1], cor.g * f[1], cor.b * f[1])
		var q := []
		for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			q.append(c + b * ((n + u * s[0] + v * s[1]) * h))
		st.set_color(cc)
		for i in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(q[i])


## Tubo de 4 lados entre dois pontos (cabos).
static func _tubo(st: SurfaceTool, a: Vector3, b: Vector3, grossura: float, cor: Color) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.BACK).normalized() if absf(d.z) < 0.9 else d.cross(Vector3.UP).normalized()
	var v := d.cross(u)
	var r := grossura * 0.5
	var lados := [u, v, -u, -v]
	for k in 4:
		var n1: Vector3 = lados[k]
		var n2: Vector3 = lados[(k + 1) % 4]
		var tom := 0.75 + 0.25 * maxf(((n1 + n2) * 0.5).y, 0.0) + 0.1 * float(k % 2)
		st.set_color(Color(cor.r * tom, cor.g * tom, cor.b * tom))
		for p in [a + n1 * r, b + n1 * r, b + n2 * r, a + n1 * r, b + n2 * r, a + n2 * r]:
			st.add_vertex(p)
