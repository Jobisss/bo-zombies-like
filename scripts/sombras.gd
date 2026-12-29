class_name Sombras
extends MeshInstance3D
## Agrupa as sombras de contato e do sol numa malha recortada nas superfícies do mapa.
## Quando há bonecos em movimento, só as sombras deles usam uma segunda malha.

## Peças que não ganham sombra (pisos, marcadores, coisas sem volume).
const SEM_SOMBRA := ["chao", "laje", "escada_ferro", "marcador_zona", "spawn_jogador", "ponto_nascimento",
	"npc_gato"]  # o gato tem a mancha dele, que acompanha o corpo (modelo_gato.gd)
## Peças que começam acima disto (em metros, a partir da base) estão penduradas: sem sombra.
const ALTURA_PENDURADA := 0.3
const FOLGA_Y := 0.004
const FOLGA_APOIO := 0.08
const ALCANCE_CONTATO := 0.18
const ALCANCE_SOL := 0.75
const EPS := 0.0001
const CELULA := 4.0
const MAX_CELULAS := 64
## No máximo uma reconstrução a cada 0,05 s (arrastar peças não pesa).
const INTERVALO := 0.05
const MAX_RECORTES := 10000
const FORCA_SOL := 0.3

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;

varying vec4 dados;

void vertex() {
	// x, y = tamanho do quadrado em metros; z = opacidade; w = largura da borda suave
	dados = vec4(UV2, COLOR.rg);
}

void fragment() {
	vec2 metade = dados.xy * 0.5;
	vec2 p = (UV - 0.5) * dados.xy;
	float borda = max(min(dados.w, min(metade.x, metade.y)), 0.001);
	vec2 miolo = max(metade - borda, vec2(0.0));
	float d = length(max(abs(p) - miolo, vec2(0.0)));
	float a = 1.0 - smoothstep(0.0, borda, d);
	ALBEDO = vec3(0.16, 0.13, 0.2);
	ALPHA = a * a * dados.z;
}
"""

var construtor: Construtor
## Direção em que a luz do sol anda (aponta para baixo). O main copia do DirectionalLight3D.
var direcao_sol := Vector3(0.29, -0.82, 0.5)
var contato := true:
	set(v):
		contato = v
		_mudou_opcao()
var do_sol := true:
	set(v):
		do_sol = v
		_mudou_opcao()

var _versao_feita := -1
var _espera := 0.0
var _tempo_moveis := 0.0
var _aabbs := {}
var _receptores: Array[Dictionary] = []
var _grade: Dictionary = {}
var _receptores_grandes: Array[int] = []
var _terreno: Array[Rect2] = []
var _moveis: Array[int] = []
## Peças do mapa interativo (interativos.gd): no modo de teste a sombra delas é feita lá (manchinha que
## anda junto), então ficam de fora daqui.
var soltas: Dictionary = {}
var _malha_moveis: MeshInstance3D
var _recortes := 0


func _ready() -> void:
	name = "Sombras"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	material_override = mat
	_malha_moveis = MeshInstance3D.new()
	_malha_moveis.name = "SombrasMoveis"
	_malha_moveis.material_override = mat
	_malha_moveis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malha_moveis)


func definir_terreno(faixas: Array[Rect2]) -> void:
	_terreno = faixas
	_versao_feita = -1


func _mudou_opcao() -> void:
	visible = contato or do_sol
	_versao_feita = -1
	_espera = 0.0


func _process(delta: float) -> void:
	if construtor == null or not visible:
		return
	_espera -= delta
	if construtor.versao != _versao_feita:
		if _espera <= 0.0:
			reconstruir()
	elif not _moveis.is_empty() and Boneco.ativos:
		_tempo_moveis -= delta
		if _tempo_moveis <= 0.0:
			_reconstruir_moveis()


func _aabb(id: String, esc: Vector3) -> AABB:
	if not _aabbs.has(id):
		_aabbs[id] = Catalogo.aabb(id)
	var b: AABB = _aabbs[id]
	return AABB(b.position * esc, b.size * esc)


## Refaz todas as sombras a partir das peças visíveis do mapa.
func reconstruir() -> void:
	_versao_feita = construtor.versao
	_espera = INTERVALO
	_moveis.clear()
	_coletar_receptores()
	var st := _nova_malha()
	for i in construtor.pecas.size():
		var no: Node3D = construtor._nos[i]
		if soltas.has(i):
			continue
		if Boneco.ativos and no is Boneco and no.movel:
			_moveis.append(i)
		else:
			_sombra_peca(st, i)
	mesh = st.commit() if _recortes > 0 else null
	_reconstruir_moveis()


func _nova_malha() -> SurfaceTool:
	_recortes = 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _reconstruir_moveis() -> void:
	_tempo_moveis = INTERVALO
	if _moveis.is_empty():
		_malha_moveis.mesh = null
		return
	var st := _nova_malha()
	for i in _moveis:
		if i >= construtor._nos.size():
			continue
		var b := construtor._nos[i] as Boneco
		if not is_instance_valid(b) or not b.is_inside_tree():
			continue
		var desl := b.global_basis * b._pivo.position
		_sombra_peca(st, i, Vector2(desl.x, desl.z))
	_malha_moveis.mesh = st.commit() if _recortes > 0 else null


func _sombra_peca(st: SurfaceTool, i: int, desl: Vector2 = Vector2.ZERO) -> void:
	var d: Dictionary = construtor.pecas[i]
	var no: Node3D = construtor._nos[i]
	if not _visivel_no_mapa(no) or d["id"] in SEM_SOMBRA:
		return
	var caixa := _aabb(d["id"], construtor._esc(d))
	var alt := float(d.get("alt", 0.0))
	if caixa.position.y + alt > ALTURA_PENDURADA or caixa.size.y < 0.02:
		return
	var origem := no.global_transform * Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
	var centro := Vector2(origem.x, origem.z) + desl
	var giro := deg_to_rad(float(d["giro"]))
	var eixo_x := Vector2.RIGHT.rotated(-giro)
	var eixo_z := Vector2.DOWN.rotated(-giro)
	var meia := Vector2(caixa.size.x, caixa.size.z) * 0.5
	var altura := caixa.end.y - maxf(caixa.position.y, 0.0)
	var transparente := Catalogo.cor_principal(d["id"], int(d["variante"])).a < 1.0
	if contato:
		_sombra_contato(st, i, origem.y, centro, eixo_x, eixo_z, meia, altura, transparente)
	if do_sol:
		var projecao := Vector2(direcao_sol.x, direcao_sol.z) * (altura / maxf(-direcao_sol.y, 0.2))
		_sombra_sol(st, i, origem.y, centro, eixo_x, eixo_z, meia, projecao, transparente)


## Mancha embaixo da peça: um pouco maior que a "pegada", mais escura para peças altas.
func _sombra_contato(st: SurfaceTool, i: int, y: float, centro: Vector2, ex: Vector2, ez: Vector2,
		meia: Vector2, altura: float, transparente: bool) -> void:
	# borda suave proporcional ao tamanho, entre 8 e 30 cm
	var borda := clampf(minf(meia.x, meia.y) * 0.9 + 0.06, 0.08, 0.3)
	var tam := meia * 2.0 + Vector2(borda, borda) * 1.6
	var forca := clampf(0.22 + altura * 0.14, 0.22, 0.55) * (0.5 if transparente else 1.0)
	_recortar_sombra(st, i, y, ALCANCE_CONTATO, Transform2D(ex * tam.x, ez * tam.y, centro), forca, borda)


## Sombra do sol: paralelogramo que vai da base da peça até onde o topo "cai" no chão.
func _sombra_sol(st: SurfaceTool, i: int, y: float, centro: Vector2, ex: Vector2, ez: Vector2,
		meia: Vector2, s: Vector2, transparente: bool) -> void:
	var comprimento := s.length()
	if comprimento < 0.05:
		return
	# um lado do paralelogramo é um eixo da peça; o outro é o outro eixo esticado pela sombra.
	# Escolhe o eixo que a sombra menos "entorta" em relação ao tamanho (parede: o comprimento).
	var a1 := ex
	var e1 := meia.x
	var a2 := ez
	var e2 := meia.y
	if meia.y / (absf(ez.dot(s)) + 0.01) > meia.x / (absf(ex.dot(s)) + 0.01):
		a1 = ez
		e1 = meia.y
		a2 = ex
		e2 = meia.x
	if a2.dot(s) < 0.0:
		a2 = -a2
	var borda := clampf(0.08 + comprimento * 0.12, 0.08, 0.45)
	var lado := a1 * (e1 * 2.0 + borda)
	var frente := a2 * (e2 * 2.0) + s
	frente += frente.normalized() * borda
	var forca := FORCA_SOL * (0.4 if transparente else 1.0)
	_recortar_sombra(st, i, y, ALCANCE_SOL, Transform2D(lado, frente, centro + s * 0.5), forca, borda)


func _visivel_no_mapa(no: Node3D) -> bool:
	return is_instance_valid(no) and no.is_visible_in_tree() and no.get_meta("fantasma", "") == ""


func _coletar_receptores() -> void:
	_receptores.clear()
	if not construtor.ativo or construtor.andar() >= 0:
		for r in _terreno:
			_guardar_receptor(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y),
				r.end, Vector2(r.position.x, r.end.y)]), 0.0, -1)
	for i in construtor.pecas.size():
		var no: Node3D = construtor._nos[i]
		if String(construtor.pecas[i]["id"]) == "npc_gato":
			continue  # o modelo se mexe: não recorta a sombra dos outros
		if not _visivel_no_mapa(no) or not Catalogo.pecas()[construtor.pecas[i]["id"]].get("solido", false):
			continue
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if mi.mesh == null or mi.name == "Teto" or (not mi.visible and not mi.has_meta("agrupada")):
				continue
			if mi.mesh is BoxMesh and mi.global_basis.y.normalized().is_equal_approx(Vector3.UP):
				var t := mi.global_transform
				var a := mi.get_aabb().position
				var b := mi.get_aabb().end
				var topo := t * Vector3(a.x, b.y, a.z)
				_guardar_receptor(PackedVector2Array([_xz(topo), _xz(t * Vector3(b.x, b.y, a.z)),
					_xz(t * b), _xz(t * Vector3(a.x, b.y, b.z))]), topo.y, i)
			else:
				# Os triângulos de cima também cobrem os degraus e tampos chanfrados reais.
				var faces := mi.mesh.get_faces()
				var t := mi.global_transform
				for k in range(0, faces.size(), 3):
					var a := t * faces[k]
					var b := t * faces[k + 1]
					var c := t * faces[k + 2]
					if absf(a.y - b.y) < EPS and absf(a.y - c.y) < EPS and (b - a).cross(c - a).y < -EPS:
						_guardar_receptor(PackedVector2Array([_xz(a), _xz(b), _xz(c)]), a.y, i)
	_receptores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["y"] > b["y"])
	_grade.clear()
	_receptores_grandes.clear()
	for i in _receptores.size():
		var celulas := _celulas(_receptores[i]["limites"])
		if celulas.size.x * celulas.size.y > MAX_CELULAS:
			_receptores_grandes.append(i)
			continue
		for x in range(celulas.position.x, celulas.end.x):
			for z in range(celulas.position.y, celulas.end.y):
				var chave := Vector2i(x, z)
				if not _grade.has(chave):
					_grade[chave] = []
				_grade[chave].append(i)


func _celulas(r: Rect2) -> Rect2i:
	var inicio := Vector2i((r.position / CELULA).floor())
	var fim := Vector2i((r.end / CELULA).floor())
	return Rect2i(inicio, fim - inicio + Vector2i.ONE)


func _candidatos(limites: Rect2) -> Array:
	var celulas := _celulas(limites)
	if celulas.size.x * celulas.size.y > MAX_CELULAS:
		return range(_receptores.size())
	var ids: Dictionary = {}
	for i in _receptores_grandes:
		ids[i] = true
	for x in range(celulas.position.x, celulas.end.x):
		for z in range(celulas.position.y, celulas.end.y):
			for i in _grade.get(Vector2i(x, z), []):
				ids[i] = true
	var ordenados := ids.keys()
	ordenados.sort()
	return ordenados


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _guardar_receptor(poligono: PackedVector2Array, y: float, peca: int) -> void:
	var limites := Rect2(poligono[0], Vector2.ZERO)
	for p in poligono:
		limites = limites.expand(p)
	_receptores.append({"poligono": poligono, "limites": limites, "y": y, "peca": peca})


## As superfícies mais altas dentro da faixa recebem a sombra primeiro. Os pedaços
## que ficam de fora seguem para os degraus e pisos mais baixos, sem sobrepor manchas.
func _recortar_sombra(st: SurfaceTool, peca: int, base: float, alcance: float, t: Transform2D,
		forca: float, borda: float) -> void:
	if _recortes >= MAX_RECORTES or absf(t.determinant()) < EPS:
		return
	var contorno := PackedVector2Array([t * Vector2(-0.5, -0.5), t * Vector2(0.5, -0.5),
		t * Vector2(0.5, 0.5), t * Vector2(-0.5, 0.5)])
	if t.determinant() < 0.0:
		contorno.reverse()
	var limites := Rect2(contorno[0], Vector2.ZERO)
	for p in contorno:
		limites = limites.expand(p)
	var restantes: Array[PackedVector2Array] = [contorno]
	var uv := t.affine_inverse()
	st.set_uv2(Vector2(t.x.length(), t.y.length()))
	st.set_color(Color(forca, borda, 0, 1))
	for indice in _candidatos(limites):
		var r := _receptores[indice]
		var y: float = r["y"]
		if y < base - alcance or restantes.is_empty() or _recortes >= MAX_RECORTES:
			break
		if y > base + FOLGA_APOIO or r["peca"] == peca or not limites.intersects(r["limites"]):
			continue
		var receptor: PackedVector2Array = r["poligono"]
		var fora: Array[PackedVector2Array] = []
		for poligono in restantes:
			var dentro := poligono
			var sobras: Array[PackedVector2Array] = []
			for k in receptor.size():
				var ponto := receptor[k]
				var lado := receptor[(k + 1) % receptor.size()] - ponto
				var partes := _dividir(dentro, ponto, lado)
				dentro = partes[0]
				if dentro.size() < 3:
					break
				if partes[1].size() >= 3:
					sobras.append(partes[1])
			if dentro.size() >= 3 and _recortes < MAX_RECORTES and _emitir_recorte(st, dentro, y + FOLGA_Y, uv):
				fora.append_array(sobras)
			else:
				fora.append(poligono)
		restantes = fora


func _dividir(p: PackedVector2Array, origem: Vector2, lado: Vector2) -> Array[PackedVector2Array]:
	var dentro := PackedVector2Array()
	var fora := PackedVector2Array()
	var anterior := p[-1]
	var dist_anterior := lado.cross(anterior - origem)
	for atual in p:
		var dist := lado.cross(atual - origem)
		if (dist < 0.0) != (dist_anterior < 0.0):
			var meio := anterior.lerp(atual, dist_anterior / (dist_anterior - dist))
			dentro.append(meio)
			fora.append(meio)
		if dist < 0.0:
			fora.append(atual)
		else:
			dentro.append(atual)
		anterior = atual
		dist_anterior = dist
	return [dentro, fora]


func _emitir_recorte(st: SurfaceTool, p: PackedVector2Array, y: float, uv: Transform2D) -> bool:
	var gerou := false
	for k in range(1, p.size() - 1):
		if (p[k] - p[0]).cross(p[k + 1] - p[0]) < EPS * EPS:
			continue
		for v in [p[0], p[k], p[k + 1]]:
			st.set_uv(uv * v + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(v.x, y, v.y))
		gerou = true
	if gerou:
		_recortes += 1
	return gerou
