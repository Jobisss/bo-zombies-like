class_name Brilhos
extends MeshInstance3D
## Brilhos falsos das luminárias (clima "noite"): o cone de luz que sai do painel e do spot,
## e um halo virado para a câmera em cada luminária. Nada de luz de verdade: é uma malha só,
## transparente e somando cor (1 draw call para o mapa inteiro, custo quase zero na GT 710).
## Também na mesma malha: o clarão no teto em volta do painel, o facho da arandela na parede dela e o
## espelho da luminária no piso: a própria placa acesa refletida, no lugar certo e do tamanho certo
## (a conta é feita no vértice, canto por canto), para nunca parecer uma mancha solta no chão.

const ESPERA := 0.4
## Cone do painel: quanto desce e o quanto abre embaixo (metros).
const CONE_ALTURA := 1.25
const CONE_ABRE := 0.48
## Cone do spot.
const SPOT_COMPRIMENTO := 1.15
const SPOT_RAIO := 0.29
## Força do brilho no topo do cone e do halo.
const FORCA_CONE := 0.06
const FORCA_SPOT := 0.022
const HALO_PAINEL := 0.55
const HALO_SPOT := 0.19
const FORCA_HALO := 0.35
## Clarão no teto em volta do painel: raio (m) e força.
const CLARAO_RAIO := 1.7
const FORCA_CLARAO := 0.20
## Reflexo no piso: força no piso liso e no carpete (quase nada).
const FORCA_REFLEXO := 0.15
const FORCA_REFLEXO_CARPETE := 0.03
## Lâmpada redonda (pendente, poste): meio tamanho do espelho dela no piso.
const MEIA_LAMPADA := 0.2
## Quanto a borda macia do espelho passa do tamanho da placa.
const FOLGA_ESPELHO := 1.5
## Facho da arandela na parede: meia largura e altura (m), e força.
const FACHO_PAREDE := Vector2(1.05, 1.75)
const FORCA_FACHO := 0.42
## Poste e luminária alta: o facho desce e abre mais.
const ALTURA_POSTE := 3.6
## Halo das telas (monitores): menor e mais fraco que o da luminária.
const HALO_TELA := 0.6
const FORCA_TELA := 0.3

const _SHADER := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying float v_halo;
varying vec2 v_canto;
varying float v_some;
varying float v_redondo;
// TRECHO_ESCURO
void vertex() {
	v_halo = UV2.x;
	v_canto = UV;
	v_some = 1.0;
	v_redondo = 0.0;
	v_escuro = escuro_no_ponto(VERTEX, vec3(0.0));
	if (UV2.x > 1.5 && UV2.x < 2.5) {
		// espelho no piso: VERTEX = canto da placa, UV2.y = altura do piso, CUSTOM0 = retângulo do piso
		vec3 cam = CAMERA_POSITION_WORLD;
		float h = VERTEX.y - UV2.y;
		float olho = max(cam.y - UV2.y, 0.05);
		vec2 ate = cam.xz - VERTEX.xz;
		float dist = length(ate);
		vec2 p = VERTEX.xz + ate * (h / (h + olho));
		v_redondo = step(2.1, UV2.x);
		// some fora do piso da própria sala, longe demais e bem embaixo dos pés
		vec2 dentro = min(p - CUSTOM0.xy, CUSTOM0.zw - p);
		v_some = smoothstep(0.1, 0.9, min(dentro.x, dentro.y)) * smoothstep(20.0, 11.0, dist) * mix(0.3, 1.0, smoothstep(0.5, 7.0, dist));
		VERTEX = vec3(p.x, UV2.y + 0.015, p.y);
	}
	// tudo em espaço de câmera (skip_vertex_transform): o halo se abre de frente para a câmera
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (UV2.x > 1.5) {
		VERTEX.z += 0.015;
	} else if (UV2.x > 0.5) {
		VERTEX.xy += UV * UV2.y;
		VERTEX.z += 0.05;
	}
}
void fragment() {
	float a = COLOR.a * v_some * (1.0 - v_escuro);
	if (v_halo > 3.5) {
		// facho na parede: nasce estreito na arandela e abre para baixo
		float y = v_canto.y;
		float w = 0.2 + 0.8 * sqrt(clamp(y, 0.0, 1.0));
		a *= smoothstep(w, w * 0.78, abs(v_canto.x)) * (1.0 - y) * (1.0 - y * 0.5) * smoothstep(0.0, 0.03, y);
	} else if (v_halo > 1.5 && v_halo < 2.5) {
		// a placa refletida: quadrada (ou redonda) com a borda macia
		vec2 q = abs(v_canto) * #FOLGA#;
		float m = mix(max(q.x, q.y), length(q), v_redondo);
		a *= smoothstep(#FOLGA#, 0.72, m);
	} else if (v_halo > 1.5) {
		float r = 1.0 - clamp(length(v_canto), 0.0, 1.0);
		a *= r * r * (3.0 - 2.0 * r);
	} else if (v_halo > 0.5) {
		float r = 1.0 - clamp(length(v_canto), 0.0, 1.0);
		a *= 0.45 * r * r;
	} else {
		// lado do cone visto de raspão some (borda macia, sem linha dura)
		float frente = abs(dot(NORMAL, VIEW));
		a *= frente * frente;
	}
	ALBEDO = COLOR.rgb;
	ALPHA = a;
}
"""

var construtor: Construtor
var cor := Color(1.0, 0.84, 0.58)
var _versao := -1
var _maior_halo := 0.0
var _espera := -1.0


func _ready() -> void:
	name = "Brilhos"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = codigo()
	m.shader = sh
	material_override = m


## O código do shader (telas.gd usa o mesmo nos halos dos monitores).
static func codigo() -> String:
	SalasLonge.registrar()
	return _SHADER.replace("// TRECHO_ESCURO", SalasLonge.TRECHO).replace("#FOLGA#", str(FOLGA_ESPELHO))


## Uma lâmpada quebrou ou voltou: refaz a malha logo (sem ler o mapa inteiro de novo).
func lampadas_mudaram() -> void:
	if visible and _versao >= 0 and _espera < 0.0:
		_montar()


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


var _lista: Array = []  # nós com luminária: [nó, está no teto]
var _lista_pisos: Array = []


## Acha as luminárias e os pisos do mapa e monta a malha.
func reconstruir() -> void:
	_lista.clear()
	for i in construtor._nos.size():
		var no := construtor._nos[i]
		var def: Dictionary = Catalogo.pecas()[construtor.pecas[i]["id"]]
		if is_instance_valid(no) and def.has("luzes"):
			_lista.append([no, def.get("no_teto", false)])
	_lista_pisos = _pisos()
	_montar()


## Monta a malha com todos os cones e halos das luminárias acesas.
func _montar() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom(0, Color(0, 0, 0, 0))
	var pisos := _lista_pisos
	var n := 0
	_maior_halo = 0.0
	for par in _lista:
		var no: Node3D = par[0] if is_instance_valid(par[0]) else null
		if no == null or not no.is_inside_tree() or not no.is_visible_in_tree() or no.has_meta("luz_apagada"):
			continue
		for filho in no.get_children():
			if not (filho is Node3D and filho.has_meta("tipo")):
				continue
			var t: Transform3D = (filho as Node3D).global_transform
			var tipo := String(filho.get_meta("tipo", "omni"))
			if tipo in ["tela", "objeto"]:
				continue  # o halo da tela anda com o monitor: é feito ao vivo em telas.gd
			elif tipo == "spot":
				_cone_spot(st, t.origin, (-t.basis.z).normalized())
				_halo(st, t.origin, HALO_SPOT)
			else:
				var piso := _piso_embaixo(pisos, t.origin)
				var alto: bool = not piso.is_empty() and t.origin.y - float(piso["y"]) > ALTURA_POSTE
				if filho.get_meta("parede", false):
					_facho_parede(st, t.origin, no.global_transform)
				else:
					_cone_painel(st, t.origin, 2.4 if alto else 1.0)
				_halo(st, t.origin + Vector3.DOWN * 0.1, HALO_PAINEL * (1.7 if alto else 1.0))
				if par[1] and not alto:
					_clarao(st, t.origin + Vector3.UP * 0.09)
				if not piso.is_empty():
					_reflexo(st, t.origin, piso, float(filho.get_meta("placa", 0.0)))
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
func _cone_painel(st: SurfaceTool, topo: Vector3, esc := 1.0) -> void:
	var h0 := 0.28
	var h1 := h0 + CONE_ABRE * esc
	var y0 := topo.y - 0.03
	var y1 := y0 - CONE_ALTURA * esc
	var cantos := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in 4:
		var a: Vector2 = cantos[k]
		var b: Vector2 = cantos[(k + 1) % 4]
		var ta := Vector3(topo.x + a.x * h0, y0, topo.z + a.y * h0)
		var tb := Vector3(topo.x + b.x * h0, y0, topo.z + b.y * h0)
		var ba := Vector3(topo.x + a.x * h1, y1, topo.z + a.y * h1)
		var bb := Vector3(topo.x + b.x * h1, y1, topo.z + b.y * h1)
		var meio := (a + b) * 0.5
		var nrm := Vector3(meio.x, 0.35, meio.y).normalized()
		for v in [[ta, FORCA_CONE], [tb, FORCA_CONE], [bb, 0.0], [ta, FORCA_CONE], [bb, 0.0], [ba, 0.0]]:
			_vert(st, v[0], nrm, v[1])


## Cone de 6 lados ao longo da direção do spot.
func _cone_spot(st: SurfaceTool, p: Vector3, d: Vector3) -> void:
	var t1 := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := d.cross(t1)
	var r0 := 0.05
	var fim := p + d * SPOT_COMPRIMENTO
	var lados := 6
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		var da := t1 * cos(a0) + t2 * sin(a0)
		var db := t1 * cos(a1) + t2 * sin(a1)
		var nrm := (da + db).normalized()
		var ta := p + da * r0
		var tb := p + db * r0
		var ba := fim + da * SPOT_RAIO
		var bb := fim + db * SPOT_RAIO
		for v in [[ta, FORCA_SPOT], [tb, FORCA_SPOT], [bb, 0.0], [ta, FORCA_SPOT], [bb, 0.0], [ba, 0.0]]:
			_vert(st, v[0], nrm, v[1])


## Quadrado que o shader abre de frente para a câmera (UV2.x = 1 marca halo, UV2.y = tamanho).
func _halo(st: SurfaceTool, c: Vector3, tam: float, cor_h := Color(-1, 0, 0), forca := FORCA_HALO) -> void:
	var q := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for uv in q:
		_vert(st, c, Vector3.BACK, forca, uv, Vector2(1.0, tam), cor_h)


## Pisos do mapa: retângulo, altura do topo e quanto espelha.
func _pisos() -> Array:
	var lista: Array = []
	for i in construtor._nos.size():
		var no := construtor._nos[i]
		if String(construtor.pecas[i]["id"]) != "chao" or not is_instance_valid(no) or not no.is_inside_tree():
			continue
		var carpete := String(construtor.pecas[i].get("textura", "")).contains("carpete")
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var c: AABB = (filho as MeshInstance3D).global_transform * (filho as MeshInstance3D).get_aabb()
			lista.append({"r": Rect2(c.position.x, c.position.z, c.size.x, c.size.z), "y": c.end.y,
				"forca": FORCA_REFLEXO_CARPETE if carpete else FORCA_REFLEXO})
	return lista


## O piso mais alto embaixo da luminária ({} = nenhum).
func _piso_embaixo(pisos: Array, p: Vector3) -> Dictionary:
	var melhor := {}
	for c in pisos:
		if float(c["y"]) < p.y and p.y - float(c["y"]) < 9.0 and (c["r"] as Rect2).has_point(Vector2(p.x, p.z)) \
				and (melhor.is_empty() or float(c["y"]) > float(melhor["y"])):
			melhor = c
	return melhor


## Clarão macio no teto (quadrado deitado, UV2.x = 3).
func _clarao(st: SurfaceTool, c: Vector3) -> void:
	for uv: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_vert(st, c + Vector3(uv.x, 0, uv.y) * CLARAO_RAIO, Vector3.DOWN, FORCA_CLARAO, uv, Vector2(3.0, 0.0))


## Facho da arandela na parede em que ela está presa (UV2.x = 4). de = transformação da peça.
func _facho_parede(st: SurfaceTool, p: Vector3, de: Transform3D) -> void:
	var lado := de.basis.x.normalized()
	var frente := de.basis.z.normalized()
	var topo := p - frente * (frente.dot(p - de.origin) - 0.02)
	for uv: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
		_vert(st, topo + lado * uv.x * FACHO_PAREDE.x + Vector3.DOWN * uv.y * FACHO_PAREDE.y, frente, FORCA_FACHO, uv, Vector2(4.0, 0.0))


## Espelho da luminária no piso (UV2.x = 2 quadrada, 2,25 redonda): o shader reflete cada canto a cada
## quadro. meia = meio lado da placa (0 = lâmpada redonda).
func _reflexo(st: SurfaceTool, p: Vector3, piso: Dictionary, meia: float) -> void:
	var r: Rect2 = piso["r"]
	var m := (meia if meia > 0.0 else MEIA_LAMPADA) * FOLGA_ESPELHO
	st.set_custom(0, Color(r.position.x, r.position.y, r.end.x, r.end.y))
	for uv: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_vert(st, p + Vector3(uv.x, 0, uv.y) * m, Vector3.UP, piso["forca"], uv, Vector2(2.0 if meia > 0.0 else 2.25, piso["y"]))
	st.set_custom(0, Color(0, 0, 0, 0))
