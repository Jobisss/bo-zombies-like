class_name Sombras
extends MultiMeshInstance3D
## Sombras falsas e leves (nada de sombra de luz de verdade, que pesa na GT 710).
##
## Dois tipos, os dois no MESMO MultiMesh (o mapa inteiro = 1 draw call):
##   contato — mancha escura e suave embaixo de cada peça (dá "peso", a peça não parece flutuar).
##   sol     — sombra esticada no chão na direção do sol (comprimento = altura da peça).
## São quadradinhos deitados e transparentes nas bordas. Ficam no nível onde a peça está apoiada
## (no chão, no tampo da mesa, no piso do andar).
##
## É refeito sozinho quando o mapa muda (o Construtor aumenta `versao`).
## Bonecos que andam têm a sombra atualizada a cada quadro.

## Peças que não ganham sombra (pisos, marcadores, coisas sem volume).
const SEM_SOMBRA := ["chao", "laje", "marcador_zona", "spawn_jogador", "ponto_nascimento"]
## Peças que começam acima disto (em metros, a partir da base) estão penduradas: sem sombra.
const ALTURA_PENDURADA := 0.3
## Pisos (chão) têm 5 cm de espessura: a sombra sobe um pouco para aparecer em cima deles.
const TOPO_PISO := 0.05
const FOLGA_Y := 0.006
## No máximo uma reconstrução a cada 0,05 s (arrastar peças não pesa).
const INTERVALO := 0.05
const MAX_INSTANCIAS := 10000
const FORCA_SOL := 0.3

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;

varying vec4 dados;

void vertex() {
	// x, y = tamanho do quadrado em metros; z = opacidade; w = largura da borda suave
	dados = INSTANCE_CUSTOM;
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
var _aabbs := {}
var _transf: Array[Transform3D] = []
var _custom: Array[Color] = []
## Bonecos que andam: {no, primeiro, quantos, base: Array[Transform3D]}
var _moveis: Array[Dictionary] = []


func _ready() -> void:
	name = "Sombras"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	quad.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	# o MultiMesh cobre o mapa todo; sem isto a câmera poderia "perder" as sombras
	custom_aabb = AABB(Vector3(-500, -10, -500), Vector3(1000, 100, 1000))


func _mudou_opcao() -> void:
	visible = contato or do_sol
	_versao_feita = -1
	_espera = 0.0


func _process(delta: float) -> void:
	if construtor == null or not visible:
		return
	_espera -= delta
	if construtor.versao != _versao_feita and _espera <= 0.0:
		reconstruir()
	for m in _moveis:
		_atualizar_movel(m)


func _aabb(id: String, esc: Vector3) -> AABB:
	if not _aabbs.has(id):
		_aabbs[id] = Catalogo.aabb(id)
	var b: AABB = _aabbs[id]
	return AABB(b.position * esc, b.size * esc)


## Refaz todas as sombras a partir das peças visíveis do mapa.
## Alturas (y da base) dos pisos do mapa: a sombra fica em cima deles.
var _pisos: Array[float] = []


func reconstruir() -> void:
	_versao_feita = construtor.versao
	_pisos.clear()
	for p in construtor.pecas:
		if p["id"] == "chao" and not _pisos.has(float(p["y"])):
			_pisos.append(float(p["y"]))
	_espera = INTERVALO
	_moveis.clear()
	_transf.clear()
	_custom.clear()
	var sol_h := Vector3(direcao_sol.x, 0, direcao_sol.z)
	# metros de sombra por metro de altura
	var sol_k := sol_h.length() / maxf(-direcao_sol.y, 0.2)
	var sol_dir := sol_h.normalized() if sol_h.length() > 0.001 else Vector3.FORWARD
	for i in construtor.pecas.size():
		if _transf.size() >= MAX_INSTANCIAS - 2:
			break
		var d: Dictionary = construtor.pecas[i]
		var no: Node3D = construtor._nos[i] if i < construtor._nos.size() else null
		if no == null or not no.visible or SEM_SOMBRA.has(d["id"]):
			continue
		var esc := Vector3(d["sx"], d["sy"], d["sz"])
		var caixa := _aabb(d["id"], esc)
		var alt := float(d.get("alt", 0.0))
		if caixa.position.y + alt > ALTURA_PENDURADA or caixa.size.y < 0.02:
			continue
		var giro := deg_to_rad(float(d["giro"]))
		var eixo_x := Vector3.RIGHT.rotated(Vector3.UP, giro)
		var eixo_z := Vector3.BACK.rotated(Vector3.UP, giro)
		var centro_local := caixa.get_center()
		var y := _altura_sombra(float(d["y"]) + alt + caixa.position.y)
		var centro := Vector3(d["x"], 0, d["z"]) + eixo_x * centro_local.x + eixo_z * centro_local.z
		centro.y = y
		var meia := Vector2(caixa.size.x, caixa.size.z) * 0.5
		var altura := caixa.end.y - maxf(caixa.position.y, 0.0)
		var transparente := Catalogo.cor_principal(d["id"], int(d["variante"])).a < 1.0
		var primeiro := _transf.size()
		_id_atual_elevada = _elevada(d["id"])
		if contato:
			_sombra_contato(centro, eixo_x, eixo_z, meia, altura, transparente)
		# na luz assada não tem sol dentro do prédio: quem faz a sombra é a luz das luminárias
		if do_sol and not Catalogo.luz_assada:
			_sombra_sol(centro, eixo_x, eixo_z, meia, altura * sol_k, sol_dir, transparente)
		if no is Boneco and (no as Boneco).movel and _transf.size() > primeiro:
			_moveis.append({"no": no, "primeiro": primeiro, "quantos": _transf.size() - primeiro,
				"base": _transf.slice(primeiro)})
	multimesh.instance_count = _transf.size()
	for k in _transf.size():
		multimesh.set_instance_transform(k, _transf[k])
		multimesh.set_instance_custom_data(k, _custom[k])


## Peça "de mesa": grande e com o tampo (maior parte) longe do chão. Embaixo dela a luz assada já
## escurece o chão; a mancha de contato fica mais fraca para não escurecer duas vezes.
var _id_atual_elevada := false
var _elevadas := {}


func _elevada(id: String) -> bool:
	if not _elevadas.has(id):
		var partes: Array = Catalogo.pecas()[id].get("partes", [])
		var maior := 0.0
		var base := 0.0
		for parte in partes:
			var tam: Vector3 = parte["tam"]
			if tam.x * tam.z > maior:
				maior = tam.x * tam.z
				base = (parte["pos"] as Vector3).y - tam.y * 0.5
		# tem um corpo largo que vai até o chão (balcão, armário)? então não é "de mesa"
		var corpo_no_chao := false
		for parte in partes:
			var tam: Vector3 = parte["tam"]
			if (parte["pos"] as Vector3).y - tam.y * 0.5 < 0.15 and tam.x * tam.z >= maior * 0.3:
				corpo_no_chao = true
		_elevadas[id] = maior >= 1.0 and base > 0.3 and not corpo_no_chao
	return _elevadas[id]


## Mancha embaixo da peça: um pouco maior que a "pegada", mais escura para peças altas.
func _sombra_contato(centro: Vector3, ex: Vector3, ez: Vector3, meia: Vector2, altura: float,
		transparente: bool) -> void:
	# borda suave proporcional ao tamanho, entre 8 e 30 cm
	var borda := clampf(minf(meia.x, meia.y) * 0.9 + 0.06, 0.08, 0.3)
	var tam := meia * 2.0 + Vector2(borda, borda) * 1.6
	var forca := clampf(0.22 + altura * 0.14, 0.22, 0.55) * (0.5 if transparente else 1.0)
	# na luz assada a mancha é a única sombra das peças pequenas: um pouco mais forte.
	# As grandes (mesa, balcão) já escurecem o chão na luz assada: mancha mais fraca, senão o
	# chão embaixo delas escurece duas vezes
	if Catalogo.luz_assada:
		forca = forca * 0.6 if _id_atual_elevada else minf(forca * 1.4, 0.7)
	_add(centro, ex * tam.x, ez * tam.y, Color(tam.x, tam.y, forca, borda))


## Sombra do sol: paralelogramo que vai da base da peça até onde o topo "cai" no chão.
func _sombra_sol(centro: Vector3, ex: Vector3, ez: Vector3, meia: Vector2, comprimento: float,
		dir: Vector3, transparente: bool) -> void:
	if comprimento < 0.05:
		return
	var s := dir * comprimento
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
	_add(centro + s * 0.5, lado, frente, Color(lado.length(), frente.length(), forca, borda))


## Um quadradinho: centro + dois lados (vetores no chão). Pode ser torto (paralelogramo).
func _add(centro: Vector3, lado_x: Vector3, lado_z: Vector3, c: Color) -> void:
	_transf.append(Transform3D(Basis(lado_x, Vector3.UP, lado_z), centro))
	_custom.append(c)


## Sobe a sombra para cima do piso (chão de 5 cm) quando a peça está apoiada num nível de andar.
func _altura_sombra(base: float) -> float:
	# apoiada num piso fora da altura dos andares (mezanino, piso rebaixado): sobe para o topo dele
	for y_piso in _pisos:
		if absf(base - y_piso) < 0.01:
			return y_piso + TOPO_PISO + FOLGA_Y
	var nivel := roundf(base / Construtor.ALTURA_ANDAR) * Construtor.ALTURA_ANDAR
	if base >= nivel - 0.001 and base <= nivel + TOPO_PISO + 0.001:
		return nivel + TOPO_PISO + FOLGA_Y
	return base + FOLGA_Y


func _atualizar_movel(m: Dictionary) -> void:
	var b: Boneco = m["no"]
	if not is_instance_valid(b) or m["primeiro"] + m["quantos"] > multimesh.instance_count:
		return
	var desl := b.to_global(Vector3(b._pivo.position.x, 0, b._pivo.position.z)) - b.global_position
	desl.y = 0.0
	var base: Array = m["base"]
	for k in m["quantos"]:
		var t: Transform3D = base[k]
		multimesh.set_instance_transform(m["primeiro"] + k, t.translated(desl))
