class_name ModeloNpc
extends ModeloZumbi
## Personagens das cenas (NPCs), no mesmo estilo chibi das criaturas, mas gente normal: pele,
## cabelo, olhinhos, bochecha rosada e sorriso. Também o gato Bit (preto e branco, com crachá).
## Uma malha só com a cor no vértice (1 draw call, uns 900 triângulos), sem esqueleto: a animação
## das cenas (respirar, falar, pular, virar) mexe o nó inteiro. Frente = +Z (como as peças do Montador).

enum Aparencia { FABIANO, BIT, FUNCIONARIA, FUNCIONARIO, VISITANTE, GABI, RENATINHO, COLEGA }
const NOMES_NPC := ["Fabiano", "Bit (gato)", "Funcionária", "Funcionário", "Visitante", "Gabi", "Renatinho", "Colega de óculos"]

const LOOKS := [
	# Fabiano: dono da BR Connect. Camisa azul BR Connect, calça marinho, óculos, cabelo castanho curto.
	{"pele": Color("#F1C6A6"), "cabelo": Color("#5A3E36"), "camisa": Color("#8FB8F0"), "calca": Color("#4E5A78"),
		"sapato": Color("#3A3036"), "oculos": true, "cabelo_tipo": "curto", "cordao": Color("#527FBD"), "barba": true},
	{},  # Bit (gato): modelo próprio
	# Funcionária da Referência Digital: blusa rosa, cabelo escuro preso, crachá lilás.
	{"pele": Color("#D9A27F"), "cabelo": Color("#2E2430"), "camisa": Color("#F4B6C9"), "calca": Color("#5B6E8C"),
		"sapato": Color("#504B51"), "oculos": false, "cabelo_tipo": "coque", "cordao": Color("#B48ED0")},
	# Funcionário: camisa menta, cabelo ruivo, fone no pescoço.
	{"pele": Color("#F3D1B5"), "cabelo": Color("#C98F4E"), "camisa": Color("#B9E3C6"), "calca": Color("#706E78"),
		"sapato": Color("#79554B"), "oculos": false, "cabelo_tipo": "curto", "cordao": Color("#B48ED0"), "fone": true},
	# Visitante (entregador): boné e camisa amarelos.
	{"pele": Color("#8C5B3E"), "cabelo": Color("#241C1C"), "camisa": Color("#F7D154"), "calca": Color("#3E4A5A"),
		"sapato": Color("#E5D9DA"), "oculos": false, "cabelo_tipo": "bone", "cordao": Color()},
	# Gabi: cabelo comprido castanho-avermelhado, blusa lilás.
	{"pele": Color("#EBC0A0"), "cabelo": Color("#8A4B3A"), "camisa": Color("#C9A2D8"), "calca": Color("#3E4A5A"),
		"sapato": Color("#79554B"), "oculos": false, "cabelo_tipo": "longo", "cordao": Color("#B48ED0")},
	# Renatinho (NOC): moletom grafite, fone, cabelo preto espetadinho.
	{"pele": Color("#C98E6A"), "cabelo": Color("#1F1A22"), "camisa": Color("#5F6B7D"), "calca": Color("#3A3036"),
		"sapato": Color("#E5D9DA"), "oculos": false, "cabelo_tipo": "curto", "cordao": Color("#B48ED0"), "fone": true},
	# Colega de óculos: camisa pêssego.
	{"pele": Color("#F3D1B5"), "cabelo": Color("#3A2E33"), "camisa": Color("#F6C29A"), "calca": Color("#5B6E8C"),
		"sapato": Color("#504B51"), "oculos": true, "cabelo_tipo": "coque", "cordao": Color("#B48ED0")},
]

const OLHO_NPC := Color("#3A2E33")
const BOCHECHA := Color("#F2A3A6")
const BOCA_NPC := Color("#8E3A4C")

static var _cache: Dictionary = {}
static var _material: ShaderMaterial


static func malha_npc(ap: int) -> ArrayMesh:
	ap = clampi(ap, 0, NOMES_NPC.size() - 1)
	if not _cache.has(ap):
		var m := ModeloNpc.new()
		_cache[ap] = m._montar_gato() if ap == Aparencia.BIT else m._montar_pessoa(LOOKS[ap])
	return _cache[ap]


## Altura da cabeça (para onde a câmera olha quando o personagem fala).
static func altura_cabeca(ap: int) -> float:
	return 0.42 if ap == Aparencia.BIT else 1.05


## Material próprio de cada NPC (o shader das criaturas: luz por vértice, lê a luz assada do lugar).
static func novo_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Zumbi.shader()
	return m


## Nó da peça "Personagem (NPC)": a malha virada para +Z e uma caixa de colisão (para o clique no
## Montador e para o jogador não atravessar no jogo).
static func no_montador(ap: int, com_colisao: bool) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "npc"
	var mi := MeshInstance3D.new()
	mi.name = "Malha"
	mi.mesh = malha_npc(ap)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = novo_material()
	mi.rotation.y = PI  # o modelo foi feito olhando para -Z; a peça olha para +Z
	raiz.add_child(mi)
	if com_colisao:
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		var gato := ap == Aparencia.BIT
		caixa.size = Vector3(0.36, 0.5, 0.7) if gato else Vector3(0.62, 1.3, 0.5)
		forma.shape = caixa
		forma.position.y = caixa.size.y * 0.5
		corpo.add_child(forma)
		raiz.add_child(corpo)
	return raiz


# ------------------------------------------------------------------ construção
func _v(p: Vector3, n: Vector3) -> void:
	_st.set_color(_cor)
	_st.set_normal(n)
	_st.add_vertex(p * _e)


func _comecar() -> void:
	_e = 1.0
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _montar_pessoa(l: Dictionary) -> ArrayMesh:
	_comecar()
	var pele: Color = l["pele"]
	var camisa: Color = l["camisa"]
	var calca: Color = l["calca"]
	# pernas (normais, não as perninhas gordinhas da Estase) e sapatos
	for lado in [-1.0, 1.0]:
		_usar(calca, 0)
		_cilindro(Vector3(0.1 * lado, 0.24, 0), Vector3.UP, 0.085, 0.34, 8)
		_usar(l["sapato"], 0)
		_elipsoide(Vector3(0.1 * lado, 0.05, -0.03), Vector3(0.085, 0.055, 0.13), 8, 4)
	_usar(calca, 0)
	_elipsoide(Vector3(0, 0.44, 0), Vector3(0.22, 0.1, 0.17), 10, 4)
	# tronco
	var centro := Vector3(0, 0.62, 0)
	var raios := Vector3(0.23, 0.22, 0.17)
	_usar(camisa, 0)
	_elipsoide(centro, raios, 10, 6)
	_usar(camisa.lightened(0.25), 0)
	for lado in [-1.0, 1.0]:
		var gp := _na_superficie(centro, raios, Vector3(0.26 * lado, 0.82, -0.5))
		_caixa(gp + Vector3(0, 0, -0.01), Vector3(0.09, 0.03, 0.06), Basis(Vector3.FORWARD, 0.5 * lado) * Basis(Vector3.RIGHT, 0.5))
	_usar(pele, 0)
	_disco(_na_superficie(centro, raios, Vector3(0, 0.8, -0.6)), Vector3(0, 0.55, -1), 0.06, 0.05)
	# crachá no cordão
	var cordao: Color = l["cordao"]
	if cordao.a > 0.0:
		var cracha := _na_superficie(centro, raios, Vector3(-0.35, -0.15, -0.94)) + Vector3(0, 0, -0.02)
		_usar(cordao, 0)
		for lado in [-1.0, 1.0]:
			var de := _na_superficie(centro, raios, Vector3(0.22 * lado - 0.05, 0.86, -0.45))
			var ate := cracha + Vector3(0.03 * lado, 0.05, 0)
			_caixa((de + ate) * 0.5 + Vector3(0, 0, -0.012), Vector3(0.016, (ate - de).length(), 0.01), _base_olhando(ate - de))
		_usar(Color("#F4EEF9"), 0)
		_caixa(cracha, Vector3(0.08, 0.1, 0.012), Basis())
	# braços ao lado do corpo, mãos
	for lado in [-1.0, 1.0]:
		_usar(camisa, 0)
		_elipsoide(Vector3(0.27 * lado, 0.68, 0), Vector3(0.075, 0.08, 0.075), 6, 4)
		_cilindro(Vector3(0.29 * lado, 0.55, 0), Vector3(0.12 * lado, 1, 0), 0.06, 0.22, 6)
		_usar(pele, 0)
		_elipsoide(Vector3(0.31 * lado, 0.41, 0), Vector3(0.055, 0.06, 0.055), 6, 4)
	if l.get("fone", false):
		_usar(Color("#5D427C"), 0)
		for lado in [-1.0, 1.0]:
			_elipsoide(_na_superficie(centro, raios, Vector3(0.45 * lado, 0.9, -0.2)) + Vector3(0, 0.02, 0), Vector3(0.05, 0.05, 0.04), 6, 3)
		_cilindro(_na_superficie(centro, raios, Vector3(0, 0.95, 0.3)), Vector3.RIGHT, 0.018, 0.42, 5)
	# cabeça grandona
	var cab := Vector3(0, 1.05, 0)
	var R := 0.3
	_usar(pele, 0)
	_elipsoide(cab, Vector3(R, R * 0.96, R * 0.94), 12, 8)
	# orelhas
	for lado in [-1.0, 1.0]:
		_elipsoide(cab + Vector3(R * 0.98 * lado, -0.02, 0.02), Vector3(0.05, 0.07, 0.045), 6, 3)
	# olhos, brilho, bochecha e sorriso
	for lado in [-1.0, 1.0]:
		var d := Vector3(0.34 * lado, 0.02, -0.94).normalized()
		_usar(OLHO_NPC, 0)
		_disco(_na_superficie(cab, Vector3(R, R * 0.96, R * 0.94), d), d, 0.045, 0.058, 8)
		_usar(Color.WHITE, 0)
		_disco(_na_superficie(cab, Vector3(R, R * 0.96, R * 0.94), d) + Vector3(0.012, 0.022, -0.004), d, 0.014, 0.014, 5)
		var b := Vector3(0.52 * lado, -0.22, -0.82).normalized()
		_usar(BOCHECHA, 0)
		_disco(_na_superficie(cab, Vector3(R, R * 0.96, R * 0.94), b), b, 0.05, 0.03, 7)
	var bd := Vector3(0, -0.32, -0.95).normalized()
	_usar(BOCA_NPC, 0)
	_disco(_na_superficie(cab, Vector3(R, R * 0.96, R * 0.94), bd), bd, 0.05, 0.022, 8)
	if l.get("barba", false):
		_usar(Color(l["cabelo"]).lightened(0.1), 0)
		var bb := Vector3(0, -0.6, -0.8).normalized()
		_disco(_na_superficie(cab, Vector3(R, R * 0.96, R * 0.94), bb), bb, 0.13, 0.06, 10)
	# óculos: duas armações e a ponte
	if l.get("oculos", false):
		_usar(Color("#2F3A56"), 0)
		for lado in [-1.0, 1.0]:
			var d := Vector3(0.34 * lado, 0.02, -0.94).normalized()
			var c := _na_superficie(cab, Vector3(R, R * 0.96, R * 0.94), d) + d * 0.02
			var bas := _base_normal(d)
			for k in 8:
				var a0 := TAU * k / 8.0
				var a1 := TAU * (k + 1) / 8.0
				var p0 := c + bas * Vector3(cos(a0) * 0.075, sin(a0) * 0.07, 0)
				var p1 := c + bas * Vector3(cos(a1) * 0.075, sin(a1) * 0.07, 0)
				_caixa((p0 + p1) * 0.5, Vector3(0.014, (p1 - p0).length() + 0.004, 0.012), _base_olhando(p1 - p0))
		_caixa(_na_superficie(cab, Vector3(R, R * 0.96, R * 0.94), Vector3(0, 0.04, -1)) + Vector3(0, 0, -0.03), Vector3(0.07, 0.014, 0.012), Basis())
	# cabelo
	var cabelo: Color = l["cabelo"]
	_usar(cabelo, 0)
	match String(l["cabelo_tipo"]):
		"curto":
			_elipsoide(cab + Vector3(0, 0.03, 0.01), Vector3(R * 1.06, R * 1.0, R * 1.02), 12, 8, Callable(),
				func(d: Vector3) -> bool: return d.y > 0.25 or (d.z > 0.1 and d.y > -0.35))
		"coque":
			_elipsoide(cab + Vector3(0, 0.03, 0.01), Vector3(R * 1.06, R * 1.0, R * 1.03), 12, 8, Callable(),
				func(d: Vector3) -> bool: return d.y > 0.3 or (d.z > -0.1 and d.y > -0.6))
			_elipsoide(cab + Vector3(0, R * 0.95, R * 0.35), Vector3(0.12, 0.11, 0.12), 8, 5)
		"longo":
			_elipsoide(cab + Vector3(0, 0.03, 0.02), Vector3(R * 1.08, R * 1.02, R * 1.06), 12, 8, Callable(),
				func(d: Vector3) -> bool: return d.y > 0.3 or (d.z > -0.25 and d.y > -0.95))
			_caixa(cab + Vector3(0, -R * 0.75, R * 0.55), Vector3(R * 1.7, R * 1.1, R * 0.5), Basis())
		"bone":
			_elipsoide(cab + Vector3(0, 0.01, 0.01), Vector3(R * 1.04, R * 0.98, R * 1.02), 12, 8, Callable(),
				func(d: Vector3) -> bool: return d.z > 0.2 and d.y > -0.4 and d.y < 0.35)
			_usar(Color("#F7D154"), 0)
			_elipsoide(cab + Vector3(0, 0.05, 0), Vector3(R * 1.07, R * 1.0, R * 1.05), 12, 8, Callable(),
				func(d: Vector3) -> bool: return d.y > 0.3)
			_caixa(cab + Vector3(0, R * 0.38, -R * 1.05), Vector3(0.36, 0.025, 0.2), Basis(Vector3.RIGHT, -0.15))
	var malha := _st.commit()
	return malha


func _montar_gato() -> ArrayMesh:
	_comecar()
	var preto := Color("#3B3540")
	var branco := Color("#F6F1EA")
	# corpo deitado na horizontal (frente -Z), barriga branca
	var corpo := Vector3(0, 0.24, 0.05)
	var rc := Vector3(0.15, 0.13, 0.24)
	_usar(preto, 0)
	_elipsoide(corpo, rc, 10, 6, Callable(), func(d: Vector3) -> bool: return d.y > -0.35 or d.z > 0.5)
	_usar(branco, 0)
	_elipsoide(corpo, rc * 0.99, 10, 6, Callable(), func(d: Vector3) -> bool: return d.y <= -0.35 and d.z <= 0.5)
	# patinhas brancas
	for lx in [-1.0, 1.0]:
		for lz in [-1.0, 1.0]:
			_usar(preto, 0)
			_cilindro(Vector3(0.08 * lx, 0.1, 0.05 + 0.14 * lz), Vector3.UP, 0.04, 0.16, 6)
			_usar(branco, 0)
			_elipsoide(Vector3(0.08 * lx, 0.025, 0.035 + 0.14 * lz), Vector3(0.045, 0.028, 0.055), 6, 3)
	# rabo em pé, curvado
	_usar(preto, 0)
	var ant := corpo + Vector3(0, 0.04, rc.z * 0.92)
	for k in 5:
		var t := float(k + 1) / 5.0
		var p := corpo + Vector3(0.03 * sin(t * 3.0), 0.06 + t * 0.3, rc.z + 0.05 + 0.07 * sin(t * 2.4))
		_cilindro((ant + p) * 0.5, p - ant, 0.03, (p - ant).length() + 0.02, 6)
		ant = p
	_usar(branco, 0)
	_elipsoide(ant, Vector3(0.035, 0.04, 0.035), 6, 3)
	# cabeça grandona (chibi) com focinho branco
	var cab := Vector3(0, 0.42, -0.2)
	var R := 0.17
	var rr := Vector3(R * 1.08, R * 0.95, R)
	_usar(preto, 0)
	_elipsoide(cab, rr, 12, 7, Callable(), func(d: Vector3) -> bool: return not (d.z < -0.55 and d.y < 0.1 and absf(d.x) < 0.6))
	_usar(branco, 0)
	_elipsoide(cab, rr * 0.995, 12, 7, Callable(), func(d: Vector3) -> bool: return d.z < -0.55 and d.y < 0.1 and absf(d.x) < 0.6)
	# orelhas (cone preto com dentro rosa)
	for lado in [-1.0, 1.0]:
		var base := cab + Vector3(0.1 * lado, R * 0.72, 0.0)
		_usar(preto, 0)
		_cone(base, base + Vector3(0.04 * lado, 0.13, 0.01), 0.07, 5)
		_usar(BOCHECHA, 0)
		_cone(base + Vector3(0, 0.01, -0.02), base + Vector3(0.035 * lado, 0.1, -0.012), 0.04, 4)
	# olhos amarelos com pupila, nariz rosa, bigodes
	for lado in [-1.0, 1.0]:
		var d := Vector3(0.38 * lado, 0.12, -0.92).normalized()
		var p := _na_superficie(cab, rr, d)
		_usar(Color("#F7D154"), 0)
		_disco(p, d, 0.038, 0.042, 8)
		_usar(OLHO_NPC, 0)
		_disco(p + d * 0.004, d, 0.014, 0.034, 6)
		_usar(Color.WHITE, 0)
		_disco(p + d * 0.008 + Vector3(0.008, 0.014, 0), d, 0.008, 0.008, 4)
		_usar(Color("#D8D2CC"), 0)
		for k in 2:
			var de := _na_superficie(cab, rr, Vector3(0.3 * lado, -0.3, -0.9).normalized())
			var ate := de + Vector3(0.12 * lado, 0.02 - k * 0.035, 0.02)
			_caixa((de + ate) * 0.5, Vector3(0.006, (ate - de).length(), 0.006), _base_olhando(ate - de))
	_usar(Color("#F28FA2"), 0)
	var nd := Vector3(0, -0.12, -1).normalized()
	_disco(_na_superficie(cab, rr, nd), nd, 0.022, 0.016, 5)
	# coleira lilás e crachá
	_usar(Color("#B48ED0"), 0)
	_cilindro(cab + Vector3(0, -R * 0.82, 0.04), Vector3(0, 1, 0.3), 0.115, 0.035, 10)
	_usar(Color("#F4EEF9"), 0)
	_caixa(cab + Vector3(0, -R * 0.98, -0.085), Vector3(0.06, 0.07, 0.01), Basis(Vector3.RIGHT, 0.25))
	return _st.commit()
