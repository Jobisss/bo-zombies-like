class_name CorteObjetos
extends Node3D
## Móveis e objetos fatiados pelo Corte Real da Fibra Laser: a malha é cortada de verdade no plano por
## onde o feixe passou, ganha a tampa do corte com a beira em brasa e cada pedaço vira um corpo que cai
## (e pode ser cortado de novo). De móvel pesado, a parte de baixo fica no lugar.
## Um corte por quadro no máximo, para não engasgar. Os objetos cortados voltam na onda seguinte, com
## as lâmpadas (Reacoes.consertar). No multiplayer cada PC corta os seus: é só visual.

const LIMITE_PEDACOS := 22
const GERACOES := 3
const VIDA := 16.0
const AFUNDA := 1.2
const ALCANCE := 15.0
const MAX_TRIANGULOS := 6000
const ESFRIA := 2.6
## Tipos de Reacoes que podem ser fatiados e, deles, o que fica de fora (embutido, comprido ou de porta).
const FATIAVEIS := ["lata", "papelao", "fofo", "som", "impressora"]
const INTEIROS := ["armario_pia_copa", "bancada_pia_copa", "cacamba_patio"]
## Cor de dentro de cada tipo de coisa.
const MIOLO := {"papelao": Color("#C98F55"), "fofo": Color("#F3D9A0"), "vaso": Color("#7A4A3C"), "rodinha": Color("#E8C27E"),
	"tela": Color("#4FA377"), "": Color("#B9B3C9")}
## Um risco de fogo por cima da malha, na distância certa do plano (some em ESFRIA s).
const BRASA := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec4 plano = vec4(0.0, 1.0, 0.0, 0.0);
uniform float calor = 1.0;
varying float d;
void vertex() { d = dot(VERTEX, plano.xyz) - plano.w; VERTEX += NORMAL * 0.0008; }
void fragment() {
	float r = abs(d);
	if (r > 0.012 + 0.020 * calor) discard;
	ALBEDO = r < 0.010 * calor ? vec3(1.0, 0.86, 0.92) : (r < 0.024 * calor ? vec3(1.0, 0.04, 0.27) : vec3(0.035, 0.012, 0.045));
	ALPHA = 1.0;
}
"""
## A tampa: UV.x = metros até a beira do corte.
const TAMPA := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float calor = 1.0;
void fragment() {
	vec3 cor = COLOR.rgb;
	cor = mix(cor, vec3(0.05, 0.018, 0.06), step(UV.x, 0.010));
	cor = mix(cor, vec3(1.0, 0.04, 0.27), step(UV.x, 0.030 * calor));
	cor = mix(cor, vec3(1.0, 0.86, 0.92), step(UV.x, 0.012 * calor));
	ALBEDO = mix(cor, vec3(1.0, 0.30, 0.50), calor * calor * 0.35);
}
"""

static var _sh_brasa: Shader
static var _mat_tampa: ShaderMaterial

var inter: Interativos
var _pedacos: Array = []  # [{corpo, partes: [[malha, material]], caixa, ger, fixo, t, calor, miolo}]
var _fila: Array = []
var _cortados := {}  # objeto inteiro que saiu do lugar -> como voltar
var _fatiados := 0


func ligar(i: Interativos) -> void:
	name = "CorteObjetos"
	inter = i


static func amostra() -> Node3D:
	_preparar()
	var raiz := Node3D.new()
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		var brasa := ShaderMaterial.new()
		brasa.shader = _sh_brasa
		mi.material_override = brasa if k == 0 else _mat_tampa
		raiz.add_child(mi)
	return raiz


static func _preparar() -> void:
	if _sh_brasa:
		return
	_sh_brasa = Shader.new()
	_sh_brasa.code = BRASA
	_mat_tampa = ShaderMaterial.new()
	_mat_tampa.shader = Shader.new()
	_mat_tampa.shader.code = TAMPA


# ------------------------------------------------------------------ quem o feixe cruzou
## O feixe varreu de "d0" a "d1" a partir do olho. Marca o corte de tudo cujo meio ficou no caminho.
func passar(olho: Vector3, d0: Vector3, d1: Vector3, n: Vector3) -> int:
	var achados := 0
	for p in _pedacos.duplicate():
		if int(p["ger"]) < GERACOES and float(p["t"]) > 0.35 and _cruzou(p["corpo"], p["caixa"], olho, d0, d1, n):
			achados += _enfileirar({"pedaco": p}, p["corpo"], p["caixa"], olho, n, d1 - d0)
	for o in inter._objetos.duplicate():
		if _cruzou(o["corpo"], o["caixa"], olho, d0, d1, n):
			achados += _enfileirar({"objeto": o}, o["corpo"], o["caixa"], olho, n, d1 - d0)
	for r in inter.reacoes._todas:
		if r.get("fatiado", false) or not _cruzou(r["no"], r["caixa"], olho, d0, d1, n):
			continue
		var tipo: String = r["tipo"]
		if tipo == "vidro":
			if _a_vista(olho, r["centro"], r["no"]):
				inter.reacoes.quebrar_vidro(r, d1)
		elif tipo == "lampada":
			if _a_vista(olho, r["centro"], r["no"]):
				inter.reacoes.quebrar_lampada(r)
		elif tipo in FATIAVEIS and r["id"] not in INTEIROS:
			achados += _enfileirar({"fixo": r}, r["no"], r["caixa"], olho, n, d1 - d0)
	return achados


## O plano atravessa a caixa e o meio dela (já no plano) fica entre as duas direções?
static func _cruzou(no: Node3D, caixa: AABB, olho: Vector3, d0: Vector3, d1: Vector3, n: Vector3) -> bool:
	var t := no.global_transform
	var v := t * caixa.get_center() - olho
	if v.length_squared() > ALCANCE * ALCANCE or v.dot(d0) < 0.0:
		return false
	var m := caixa.size * 0.5
	var fora := v.dot(n)
	if absf(fora) > (absf(t.basis.x.dot(n)) * m.x + absf(t.basis.y.dot(n)) * m.y + absf(t.basis.z.dot(n)) * m.z) * 0.86:
		return false
	v -= n * fora
	return d0.cross(v).dot(n) >= 0.0 and v.cross(d1).dot(n) > 0.0


func _a_vista(olho: Vector3, ponto: Vector3, no: Node) -> bool:
	var q := PhysicsRayQueryParameters3D.create(olho, ponto, 1)
	if is_instance_valid(inter.jogador):
		q.exclude = [inter.jogador.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.is_empty() or no.is_ancestor_of(r["collider"]) or r["collider"] == no or (r["position"] as Vector3).distance_to(ponto) < 0.45


func _enfileirar(quem: Dictionary, no: Node3D, caixa: AABB, olho: Vector3, n: Vector3, rumo: Vector3) -> int:
	for f in _fila:
		if f["no"] == no:
			return 0
	var meio := no.global_transform * caixa.get_center()
	var ponto := meio - n * n.dot(meio - olho)
	if not _a_vista(olho, ponto, no):
		return 0
	quem.merge({"no": no, "n": n, "ponto": ponto, "rumo": rumo.normalized(), "olho": olho})
	_fila.append(quem)
	return 1


func _process(dt: float) -> void:
	if not _fila.is_empty():
		var f: Dictionary = _fila.pop_front()
		if is_instance_valid(f["no"]):
			_cortar(f)
	for p in _pedacos.duplicate():
		p["t"] += dt
		var t: float = p["t"]
		var corpo: RigidBody3D = p["corpo"]
		if p["calor"] > 0.0:
			p["calor"] = maxf(p["calor"] - dt / ESFRIA, 0.0)
			for m: ShaderMaterial in p["quentes"]:
				m.set_shader_parameter("calor", p["calor"])
		if p["fixo"]:
			continue
		if not corpo.freeze and t > 1.0 and corpo.linear_velocity.length() < 0.06 and corpo.angular_velocity.length() < 0.15:
			corpo.freeze = true
		if t > VIDA:
			if corpo.collision_mask != 0:
				corpo.freeze = true
				corpo.collision_mask = 0
				corpo.collision_layer = 0
			corpo.global_position.y -= dt * 0.5
		if t > VIDA + AFUNDA:
			_tirar(p)


# ------------------------------------------------------------------ o corte
func _cortar(f: Dictionary) -> void:
	var no: Node3D = f["no"]
	var partes: Array = []  # [malha, material]
	var ger := 0
	var miolo: Color = MIOLO[""]
	var vel := Vector3.ZERO
	var fixo := false
	if f.has("pedaco"):
		var p: Dictionary = f["pedaco"]
		if not _pedacos.has(p):
			return
		partes = p["partes"]
		ger = p["ger"]
		miolo = p["miolo"]
		vel = (no as RigidBody3D).linear_velocity
		fixo = p["fixo"]
	elif f.has("objeto"):
		var o: Dictionary = f["objeto"]
		if not inter._objetos.has(o):
			return
		vel = (no as RigidBody3D).linear_velocity
		inter._acordar(o)
		partes = _partes_de(o["no"], o["def"].get("tela", false))
		for k in ["vaso", "rodinha", "tela"]:
			if o["def"].get(k, false):
				miolo = MIOLO[k]
	else:
		var r: Dictionary = f["fixo"]
		inter.reacoes._soltar_peca(r)
		partes = _partes_de(r["no"], false)
		miolo = MIOLO.get(r["tipo"], miolo)
		fixo = true
	var t := no.global_transform
	var inv := t.affine_inverse()
	var n := (t.basis.transposed() * (f["n"] as Vector3)).normalized()  # plano no espaço da peça
	var d := n.dot(inv * (f["ponto"] as Vector3))
	var tri := 0
	for p in partes:
		if p[1]:
			tri += _triangulos(p[0])
	if partes.is_empty() or tri > MAX_TRIANGULOS:
		return
	var lados := [[], []]
	var caixas := [AABB(), AABB()]
	var tampa := SurfaceTool.new()
	tampa.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tampou := false
	for p in partes:
		if p[1] == null:  # a tampa de um corte anterior: vai inteira para o lado em que estiver
			var c: Vector3 = (p[0] as Mesh).get_aabb().get_center()
			lados[0 if c.dot(n) > d else 1].append(p)
			continue
		var r := fatiar(p[0], n, d, miolo)
		for k in 2:
			if r[k] == null:
				continue
			caixas[k] = r[k + 3] if (lados[k] as Array).is_empty() else (caixas[k] as AABB).merge(r[k + 3])
			lados[k].append([r[k], p[1]])
		if r[2] != null:
			tampa.append_from(r[2], 0, Transform3D.IDENTITY)
			tampou = true
	if not tampou or (lados[0] as Array).is_empty() or (lados[1] as Array).is_empty() \
			or (caixas[0] as AABB).size == Vector3.ZERO or (caixas[1] as AABB).size == Vector3.ZERO:
		return
	var malha_tampa := tampa.commit()
	for k in 2:
		lados[k].append([malha_tampa, null])
	_fatiados += 1
	# some com o inteiro
	if f.has("pedaco"):
		_tirar(f["pedaco"])
	elif f.has("objeto"):
		_guardar_objeto(f["objeto"])
	else:
		_guardar_fixo(f["fixo"])
	# a parte pesada de um móvel fica: a de baixo num corte deitado, a maior num corte em pé
	var fica := -1
	if fixo:
		if absf((f["n"] as Vector3).y) > 0.35:
			fica = 0 if (t * (caixas[0] as AABB).get_center()).y < (t * (caixas[1] as AABB).get_center()).y else 1
		else:
			fica = 0 if (caixas[0] as AABB).get_volume() > (caixas[1] as AABB).get_volume() else 1
	for k in 2:
		var p := _pedaco(t, lados[k], caixas[k], Vector4(n.x, n.y, n.z, d), ger + 1, k == fica, miolo)
		var corpo: RigidBody3D = p["corpo"]
		if k != fica:
			var fora := (f["n"] as Vector3) * (1.0 if k == 0 else -1.0)
			corpo.linear_velocity = vel * 0.8 + fora * (0.85 if fica < 0 else 1.15) + (f["rumo"] as Vector3).slide(f["n"]) * (0.7 if fora.y > 0.0 else 0.2) + Vector3.UP * maxf(fora.y, 0.0) * 0.6
			corpo.angular_velocity = Vector3.UP.cross(fora) * 0.9 + Vector3(randf_range(-0.5, 0.5), randf_range(-0.7, 0.7), randf_range(-0.5, 0.5))
	var laser := CorteLaser.de(self)
	laser.faiscar(f["ponto"], ((f["olho"] as Vector3) - (f["ponto"] as Vector3)).normalized(), 10, 1.5, 2)
	inter.reacoes.tocar({MIOLO["papelao"]: "papelao", MIOLO["fofo"]: "papelao"}.get(miolo, "lata"), f["ponto"], randf_range(1.15, 1.35))
	# o que estava em cima perde o apoio
	if fixo:
		var c := t * (caixas[1 - fica] as AABB).get_center()
		var raio := (caixas[1 - fica] as AABB).size.length() * 0.5 + 0.15
		for o in inter._objetos:
			var p: Vector3 = (o["corpo"] as Node3D).global_position
			if p.y > c.y and Vector2(p.x - c.x, p.z - c.z).length() < raio and p.y - c.y < 1.2:
				inter._acordar(o)
	while _pedacos.size() > LIMITE_PEDACOS:
		var velho := -1
		for k in _pedacos.size():
			if not _pedacos[k]["fixo"]:
				velho = k
				break
		if velho < 0:
			break
		_tirar(_pedacos[velho])


## Malhas à mostra de uma peça, no espaço dela, juntadas por material (uma cadeira tem 15 pedacinhos).
func _partes_de(no: Node3D, tela: bool) -> Array:
	var grupos := {}
	var inv := no.global_transform.affine_inverse()
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null:
			continue
		var mat: Material = mi.material_override if mi.material_override else mi.get_active_material(0)
		if mat == null:
			continue
		if tela and mi.has_meta("tela"):
			mat = inter._mat_quebrada
		var chave := "%d_%d" % [mat.get_instance_id(), (mi.mesh as ArrayMesh).surface_get_format(0) if mi.mesh is ArrayMesh else 0]
		if not grupos.has(chave):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			grupos[chave] = [st, mat]
		(grupos[chave][0] as SurfaceTool).append_from(mi.mesh, 0, inv * mi.global_transform)
	return grupos.values().map(func(g: Array) -> Array: return [(g[0] as SurfaceTool).commit(), g[1]])


static func _triangulos(m: Mesh) -> int:
	var a := m as ArrayMesh
	if a == null or a.get_surface_count() == 0:
		return 0
	var i := a.surface_get_array_index_len(0)
	return (i if i > 0 else a.surface_get_array_len(0)) / 3


func _pedaco(t: Transform3D, malhas: Array, caixa: AABB, plano: Vector4, ger: int, fixo: bool, miolo: Color) -> Dictionary:
	var corpo := RigidBody3D.new()
	corpo.name = "Pedaco%d" % _fatiados
	corpo.collision_layer = 1 if fixo else Interativos.CAMADA_OBJETO
	corpo.collision_mask = 1 | Interativos.CAMADA_OBJETO | Interativos.CAMADA_PORTA
	corpo.mass = clampf(caixa.get_volume() * 60.0, 0.4, 25.0)
	corpo.angular_damp = 0.8
	corpo.physics_material_override = inter._fisica_mat
	corpo.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	corpo.freeze = fixo
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(caixa.size.x * 0.96, 0.05), maxf(caixa.size.y * 0.96, 0.05), maxf(caixa.size.z * 0.96, 0.05))
	forma.shape = box
	forma.position = caixa.get_center()
	corpo.add_child(forma)
	var p := {"corpo": corpo, "partes": [], "caixa": caixa, "ger": ger, "fixo": fixo, "t": 0.0, "calor": 1.0, "miolo": miolo, "quentes": []}  # parte com material null = tampa
	var brasa := ShaderMaterial.new()
	brasa.shader = _sh_brasa
	brasa.set_shader_parameter("plano", plano)
	var tampa := _mat_tampa.duplicate() as ShaderMaterial
	p["quentes"] = [brasa, tampa]
	for m: Array in malhas:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.material_override = m[1] if m[1] else tampa
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m[1]:
			mi.material_overlay = brasa
		corpo.add_child(mi)
		p["partes"].append(m)
	corpo.set_meta("interativo", self)
	corpo.set_meta("pedaco", p)
	add_child(corpo)
	corpo.global_transform = t
	_pedacos.append(p)
	return p


func _tirar(p: Dictionary) -> void:
	_pedacos.erase(p)
	(p["corpo"] as Node).queue_free()


## Tiro num pedaço (mesma chamada de Interativos.levar_tiro).
func levar_tiro(col: Object, ponto: Vector3, dir: Vector3, dano: float) -> bool:
	var p: Dictionary = col.get_meta("pedaco")
	if p["fixo"]:
		return false
	var corpo: RigidBody3D = p["corpo"]
	corpo.freeze = false
	corpo.apply_impulse(dir.normalized() * minf(dano, 60.0) * 0.06 * pow(corpo.mass, 0.4), ponto - corpo.global_position)
	Interativos._limitar(corpo)
	return false


# ------------------------------------------------------------------ guardar e devolver
func _guardar_objeto(o: Dictionary) -> void:
	var no: Node3D = o["no"]
	_cortados[no] = {"objeto": o, "casa": o["casa"]}
	inter._acordados.erase(o)
	inter._objetos.erase(o)
	no.visible = false
	if o["def"].get("tela", false):
		no.set_meta("tela_apagada", true)
	inter._mover_mancha(o, false)
	(o["corpo"] as Node).queue_free()


func _guardar_fixo(r: Dictionary) -> void:
	var no: Node3D = r["no"]
	r["fatiado"] = true
	inter.reacoes._mexendo.erase(r)
	no.transform = r["base"]
	var camadas := {}
	for f in no.get_children():
		if f is StaticBody3D:
			camadas[f] = f.collision_layer
			f.collision_layer = 0
	no.visible = false
	_cortados[no] = {"fixo": r, "camadas": camadas}


## Onda nova: a manutenção traz móveis novos. Quem estiver com o jogador em cima espera a outra.
func consertar() -> void:
	_fila.clear()
	for no: Variant in _cortados.keys():
		if not is_instance_valid(no):
			_cortados.erase(no)
			continue
		var c: Dictionary = _cortados[no]
		var casa: Transform3D = c["casa"] if c.has("casa") else (no as Node3D).global_transform
		if is_instance_valid(inter.jogador) and inter.jogador.global_position.distance_to(casa.origin) < 1.6:
			continue
		_cortados.erase(no)
		no.visible = true
		if c.has("fixo"):
			for f: StaticBody3D in c["camadas"]:
				f.collision_layer = c["camadas"][f]
			c["fixo"]["fatiado"] = false
			inter.reacoes._assentar(c["fixo"])
		else:
			var velho: Dictionary = c["objeto"]
			(no as Node3D).global_transform = casa
			if velho["def"].get("tela", false) and not velho["quebrou"]:
				(no as Node3D).remove_meta("tela_apagada")
			var novo := inter._montar_objeto(velho["i"], no, inter.construtor.pecas[velho["i"]]["id"])
			novo["mexeu"] = true  # já saiu do lote do construtor
			novo["quebrou"] = velho["quebrou"]
			novo["k"] = velho["k"]
			inter._objetos.append(novo)
			inter._mover_mancha(novo, false)
			inter._juntar_parado(novo, true)
	for p in _pedacos.duplicate():
		if p["fixo"] and not _tem_dono(p):
			_tirar(p)


func _tem_dono(p: Dictionary) -> bool:
	for no: Node3D in _cortados:
		if _cortados[no].has("fixo") and no.global_position.distance_to((p["corpo"] as Node3D).global_position) < 0.05:
			return true
	return false


# ------------------------------------------------------------------ faca na malha
## Corta a malha pelo plano (n, d). Devolve [lado de cima, lado de baixo, tampa, caixa, caixa]; o lado
## vazio vem null. Os dois lados usam os mesmos vértices, só muda a lista de triângulos.
static func fatiar(malha: Mesh, n: Vector3, d: float, miolo: Color) -> Array:
	var arr := malha.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var total := v.size()
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null and (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
		idx = arr[Mesh.ARRAY_INDEX]
	else:
		idx.resize(total)
		for i in total:
			idx[i] = i
	var dist := PackedFloat32Array()
	dist.resize(total)
	for i in total:
		var s := v[i].dot(n) - d
		dist[i] = s if absf(s) > 0.00002 else 0.00002
	var ia := PackedInt32Array()
	var ib := PackedInt32Array()
	var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
	var tan: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var beira := PackedInt32Array()  # pares de vértices novos: os segmentos da borda do corte
	for t in range(0, idx.size() - 2, 3):
		var a := idx[t]
		var b := idx[t + 1]
		var c := idx[t + 2]
		var sa := dist[a] > 0.0
		var sb := dist[b] > 0.0
		var sc := dist[c] > 0.0
		if sa == sb and sb == sc:
			if sa:
				ia.append(a); ia.append(b); ia.append(c)
			else:
				ib.append(a); ib.append(b); ib.append(c)
			continue
		# gira para "a" ficar sozinho no lado dele
		if sa == sb:
			var x := a
			a = c; c = b; b = x
			sa = sc
		elif sa == sc:
			var x := a
			a = b; b = c; c = x
			sa = sb
		var novos := [0, 0]
		for k in 2:
			var o := b if k == 0 else c
			var u := dist[a] / (dist[a] - dist[o])
			novos[k] = v.size()
			v.append(v[a].lerp(v[o], u))
			if not normais.is_empty():
				normais.append(normais[a].lerp(normais[o], u))
			if not cores.is_empty():
				cores.append(cores[a].lerp(cores[o], u))
			if not uv.is_empty():
				uv.append(uv[a].lerp(uv[o], u))
			if not uv2.is_empty():
				uv2.append(uv2[a].lerp(uv2[o], u))
			if not tan.is_empty():
				for j in 4:
					tan.append(tan[a * 4 + j])
		var p: int = novos[0]
		var q: int = novos[1]
		beira.append(p); beira.append(q)
		if sa:
			ia.append(a); ia.append(p); ia.append(q)
			ib.append(p); ib.append(b); ib.append(c); ib.append(p); ib.append(c); ib.append(q)
		else:
			ib.append(a); ib.append(p); ib.append(q)
			ia.append(p); ia.append(b); ia.append(c); ia.append(p); ia.append(c); ia.append(q)
	arr[Mesh.ARRAY_VERTEX] = v
	for par: Array in [[Mesh.ARRAY_NORMAL, normais], [Mesh.ARRAY_COLOR, cores], [Mesh.ARRAY_TEX_UV, uv], [Mesh.ARRAY_TEX_UV2, uv2], [Mesh.ARRAY_TANGENT, tan]]:
		if not par[1].is_empty():
			arr[par[0]] = par[1]
	var saida: Array = [null, null, null, AABB(), AABB()]
	for k in 2:
		var lista := ia if k == 0 else ib
		if lista.is_empty():
			continue
		var cx := AABB(v[lista[0]], Vector3.ZERO)
		for i in lista:
			cx = cx.expand(v[i])
		arr[Mesh.ARRAY_INDEX] = lista
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.custom_aabb = cx
		saida[k] = m
		saida[k + 3] = cx
	if not beira.is_empty():
		saida[2] = _tampar(v, cores, beira, n, miolo)
	return saida


## Fecha cada contorno do corte com um leque a partir do meio dele.
static func _tampar(v: PackedVector3Array, cores: PackedColorArray, beira: PackedInt32Array, n: Vector3, miolo: Color) -> ArrayMesh:
	var viz := {}  # ponto arredondado -> [pontos ligados]
	var onde := {}
	var luz := Color(0, 0, 0)
	for i in range(0, beira.size(), 2):
		var a := Vector3i((v[beira[i]] * 1500.0).round())
		var b := Vector3i((v[beira[i + 1]] * 1500.0).round())
		onde[a] = v[beira[i]]
		onde[b] = v[beira[i + 1]]
		if a == b:
			continue
		if not viz.has(a):
			viz[a] = []
		if not viz.has(b):
			viz[b] = []
		viz[a].append(b)
		viz[b].append(a)
	if cores.is_empty():
		luz = Color(0.8, 0.8, 0.8)
	else:
		for i in beira:
			luz += cores[i]
		luz /= beira.size()
	var cor := Color(miolo.r * luz.r, miolo.g * luz.g, miolo.b * luz.b).srgb_to_linear() * 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var visto := {}
	var houve := false
	for inicio: Vector3i in viz:
		if visto.has(inicio):
			continue
		# todos os pontos ligados a este, na ordem do ângulo em volta do meio
		var grupo: Array = []
		var pilha: Array = [inicio]
		visto[inicio] = true
		while not pilha.is_empty():
			var p: Vector3i = pilha.pop_back()
			grupo.append(p)
			for o: Vector3i in viz[p]:
				if not visto.has(o):
					visto[o] = true
					pilha.append(o)
		if grupo.size() < 3:
			continue
		var meio := Vector3.ZERO
		for p: Vector3i in grupo:
			meio += onde[p]
		meio /= grupo.size()
		for p: Vector3i in grupo:
			for o: Vector3i in viz[p]:
				if o < p:
					continue
				var a: Vector3 = onde[p]
				var b: Vector3 = onde[o]
				var ab := b - a
				var alto := (meio - a).cross(ab).length() / maxf(ab.length(), 0.0001)
				for k in 3:
					st.set_color(cor)
					st.set_normal(n)
					st.set_uv(Vector2(alto if k == 0 else 0.0, 0))
					st.add_vertex([meio, a, b][k])
				houve = true
	return st.commit() if houve else null
