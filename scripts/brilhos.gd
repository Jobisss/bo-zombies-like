class_name Brilhos
extends MeshInstance3D
## Brilhos falsos das luminárias (clima "noite"): o cone de luz que sai do painel e do spot,
## e um halo virado para a câmera em cada luminária. Nada de luz de verdade: é uma malha só,
## transparente e somando cor (1 draw call para o mapa inteiro, custo quase zero na GT 710).

const ESPERA := 0.4
## Cone do painel: quanto desce e o quanto abre embaixo (metros).
const CONE_ALTURA := 1.7
const CONE_ABRE := 0.55
## Cone do spot.
const SPOT_COMPRIMENTO := 1.1
const SPOT_RAIO := 0.28
## Lados dos cones (redondos: mais lados = mais liso; 12 lados são 24 triângulos por luminária).
const LADOS_PAINEL := 12
const LADOS_SPOT := 10
## Força do brilho no topo do cone e do halo.
const FORCA_CONE := 0.15
const FORCA_SPOT := 0.07
const HALO_PAINEL := 0.75
const HALO_SPOT := 0.22
const FORCA_HALO := 0.35
## Halo das telas (monitores): menor e mais fraco que o da luminária.
const HALO_TELA := 0.6
const FORCA_TELA := 0.3

const _SHADER := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying float v_halo;
varying vec2 v_canto;
void vertex() {
	v_halo = UV2.x;
	v_canto = UV;
	// tudo em espaço de câmera (skip_vertex_transform): o halo se abre de frente para a câmera
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (UV2.x > 0.5) {
		VERTEX.xy += UV * UV2.y;
		VERTEX.z += 0.05;
	}
}
void fragment() {
	float a = COLOR.a;
	if (v_halo > 0.5) {
		float r = 1.0 - clamp(length(v_canto), 0.0, 1.0);
		a *= r * r;
	} else {
		// lado do cone visto de raspão some (borda macia, sem linha dura). As normais são
		// redondas (de cada vértice, não de cada face): o cone vira um volume liso, sem facetas.
		a *= pow(abs(dot(normalize(NORMAL), VIEW)), 1.3);
		// com a câmera dentro ou colada no cone, ele some devagar (não vira uma parede de luz)
		a *= smoothstep(0.4, 1.8, length(VERTEX));
	}
	ALBEDO = COLOR.rgb;
	ALPHA = a;
}
"""

var construtor: Construtor
var cor := Color(1.0, 0.78, 0.48)
var _versao := -1
var _maior_halo := 0.0
var _espera := -1.0


func _ready() -> void:
	name = "Brilhos"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = _SHADER
	m.shader = sh
	material_override = m


func _process(delta: float) -> void:
	if not visible or construtor == null:
		return
	if construtor.versao != _versao:
		_versao = construtor.versao
		_espera = ESPERA
	if _espera >= 0.0:
		_espera -= delta
		if _espera < 0.0:
			reconstruir()


func ligar(sim: bool) -> void:
	visible = sim
	if sim:
		_versao = -1


## Monta a malha com todos os cones e halos das luminárias do mapa.
func reconstruir() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	_maior_halo = 0.0
	for i in construtor._nos.size():
		var no := construtor._nos[i]
		if not is_instance_valid(no) or not no.is_inside_tree() or not no.is_visible_in_tree():
			continue
		var def: Dictionary = Catalogo.pecas()[construtor.pecas[i]["id"]]
		if not (def.has("luzes") or def.has("luz_tela")):
			continue
		for filho in no.get_children():
			if not (filho is Node3D and filho.has_meta("tipo")):
				continue
			var t: Transform3D = (filho as Node3D).global_transform
			var tipo := String(filho.get_meta("tipo", "omni"))
			if tipo == "tela":
				# a tela não tem cone: só um halo frio e fraco na frente dela
				var tam := float(filho.get_meta("tam", 1.0))
				_maior_halo = maxf(_maior_halo, HALO_TELA * tam)
				_halo(st, t.origin - t.basis.z.normalized() * 0.08, HALO_TELA * tam, filho.get_meta("cor", Color.WHITE), FORCA_TELA)
			elif tipo == "spot":
				_cone_spot(st, t.origin, (-t.basis.z).normalized())
				_halo(st, t.origin, HALO_SPOT)
			else:
				_cone_painel(st, t.origin)
				_halo(st, t.origin + Vector3.DOWN * 0.2, HALO_PAINEL)
			n += 1
	if n == 0:
		mesh = null
		return
	var am := st.commit()
	# o halo se abre além dos vértices (no shader): a caixa de recorte cresce para ele não sumir na borda
	# (extra_cull_margin derruba o Godot 4.3 no modo Compatibility)
	am.custom_aabb = am.get_aabb().grow(maxf(HALO_PAINEL, _maior_halo) + 0.1)
	mesh = am


func _vert(st: SurfaceTool, p: Vector3, nrm: Vector3, a: float, uv := Vector2.ZERO, uv2 := Vector2.ZERO, c := Color(-1, 0, 0)) -> void:
	if c.r < 0.0:
		c = cor
	st.set_color(Color(c.r, c.g, c.b, a))
	st.set_normal(nrm)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.add_vertex(p)


## Tronco de pirâmide de 4 lados, do painel até perto do chão, sumindo para baixo.
func _cone_painel(st: SurfaceTool, topo: Vector3) -> void:
	var y0 := topo.y - 0.03
	var y1 := y0 - CONE_ALTURA
	_cone(st, Vector3(topo.x, y0, topo.z), Vector3(topo.x, y1, topo.z), 0.3, 0.3 + CONE_ABRE, FORCA_CONE, LADOS_PAINEL)


## Cone ao longo da direção do spot.
func _cone_spot(st: SurfaceTool, p: Vector3, d: Vector3) -> void:
	_cone(st, p, p + d * SPOT_COMPRIMENTO, 0.05, SPOT_RAIO, FORCA_SPOT, LADOS_SPOT)


## Cone redondo de a (raio r0, brilho forca) até b (raio r1, brilho 0). Cada vértice leva a
## normal que aponta para fora do eixo: a luz muda lisa em volta, sem facetas.
func _cone(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, forca: float, lados: int) -> void:
	var d := (b - a).normalized()
	var t1 := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := d.cross(t1)
	# a parede do cone inclina: a normal leva um pouco do eixo
	var incl := (r1 - r0) / maxf(a.distance_to(b), 0.01)
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		var da := t1 * cos(a0) + t2 * sin(a0)
		var db := t1 * cos(a1) + t2 * sin(a1)
		var na := (da - d * incl).normalized()
		var nb := (db - d * incl).normalized()
		var ta := a + da * r0
		var tb := a + db * r0
		var ba := b + da * r1
		var bb := b + db * r1
		for v in [[ta, na, forca], [tb, nb, forca], [bb, nb, 0.0], [ta, na, forca], [bb, nb, 0.0], [ba, na, 0.0]]:
			_vert(st, v[0], v[1], v[2])


## Quadrado que o shader abre de frente para a câmera (UV2.x = 1 marca halo, UV2.y = tamanho).
func _halo(st: SurfaceTool, c: Vector3, tam: float, cor_h := Color(-1, 0, 0), forca := FORCA_HALO) -> void:
	var q := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for uv in q:
		_vert(st, c, Vector3.BACK, forca, uv, Vector2(1.0, tam), cor_h)
