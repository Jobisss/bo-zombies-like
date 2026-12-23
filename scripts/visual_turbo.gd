class_name VisualTurbo
extends RefCounted
## Roupa das armas turbinadas. Nível 1: a pintura ganha um desenho leve. Nível 2: pintura forte e
## animada mais peças novas encaixadas na arma (tambor, halo, bobinas, prisma...).
## A pintura é um material_overlay por malha, então serve para qualquer modelo, na mão ou no amigo.

enum { OURO, CIRCUITO, VEIAS, CHAMAS, LISTRAS, HOLOGRAMA, BOLINHAS, RGB }

const OURO_CLARO := Color("#FFE08A")
const OURO_COR := Color("#F2B632")
const TINTA := Color("#2A1B2E")
const METAL := Color("#5B5568")

## id: base (cor que cobre a pintura, alfa = quanto), brilho (cor do desenho), padrao, e a malha
## principal, onde as peças se encaixam.
const ROUPAS := {
	"pistola": {"base": Color(0.96, 0.69, 0.16, 0.94), "brilho": Color("#FFF3B8"), "padrao": OURO, "malha": ""},  # nível 2: MODELOS
	"smg": {"base": Color(0.09, 0.13, 0.32, 0.5), "brilho": Color("#5FE3FF"), "padrao": CIRCUITO, "malha": ""},  # nível 2: MODELOS
	"lutogun": {"base": Color(0.16, 0.09, 0.27, 0.55), "brilho": Color("#C79BFF"), "padrao": VEIAS, "malha": "Carcaca"},
	"biatrix": {"base": Color(0.12, 0.08, 0.2, 0.55), "brilho": Color("#74FF38"), "padrao": VEIAS, "malha": "Carcaca"},
	"escopta": {"base": Color(0.17, 0.11, 0.16, 0.6), "brilho": Color("#FF8A2B"), "padrao": CHAMAS, "malha": "EscoPTa"},
	"pingpong": {"base": Color(1.0, 0.96, 0.86, 0.3), "brilho": Color("#FF7A4D"), "padrao": LISTRAS, "malha": "Malha"},
	"katana": {"base": Color(0.86, 0.09, 0.2, 0.72), "brilho": Color("#FFB3BD"), "padrao": VEIAS, "malha": "KatanaFibra"},
	"grampeador": {"base": Color(0.98, 0.78, 0.2, 0.45), "brilho": Color("#3A3340"), "padrao": LISTRAS, "malha": "Corpo"},
	"mouse_bumerangue": {"base": Color(0.13, 0.1, 0.25, 0.55), "brilho": Color("#FF66C4"), "padrao": CIRCUITO, "malha": "MouseBumerangue"},
	"cafeteira": {"base": Color(0.4, 0.2, 0.12, 0.45), "brilho": Color("#FFD27A"), "padrao": BOLINHAS, "malha": "Papel"},
	"chicote_rede": {"base": Color(0.08, 0.16, 0.2, 0.5), "brilho": Color("#92F898"), "padrao": CIRCUITO, "malha": "Alicate"},
	"latencia_zero": {"base": Color(0.1, 0.3, 0.42, 0.45), "brilho": Color("#A8FFF0"), "padrao": HOLOGRAMA, "malha": "Carcaca"},
	"fibra_laser": {"base": Color(0.27, 0.08, 0.3, 0.5), "brilho": Color("#FF62AD"), "padrao": CIRCUITO, "malha": "Ponteira"},
	"teclado_mecanico": {"base": Color(0.2, 0.14, 0.3, 0.62), "brilho": Color("#FF9A3C"), "padrao": RGB, "malha": "CarcacaETeclas"},
	"carimbo_demitido": {"base": Color(0.28, 0.05, 0.12, 0.45), "brilho": Color("#FFD35C"), "padrao": BOLINHAS, "malha": "CaboEMatriz"},
}
## Armas que no nível 2 trocam de modelo inteiro (em vez de pintura e peças).
const MODELOS := {
	"pistola": preload("res://scripts/modelo_pistola_ouro.gd"),
	"smg": preload("res://scripts/modelo_metralhaping_turbo.gd"),
}
## Malhas que ficam como são: letreiros, telas, luz do feixe, sangue da lâmina, líquido.
const FORA := ["Marfim", "Tela", "Painel", "Energia", "EnergiaVerde", "EnergiaEscura", "Abertura", "SangueNaLamina",
	"RastroCorte", "Liquido", "CafeDaChaleira", "Bitonet", "BordaRGB", "Nucleo", "Halo", "PulsoDeLuz", "Lente",
	"BarraDeGrampos", "CascaTranslucida", "Tinta"]

const SHADER := """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_toon, specular_disabled;
uniform vec4 base : source_color = vec4(1.0);
uniform vec4 brilho : source_color = vec4(1.0);
uniform int padrao = 0;
uniform float forca = 1.0;
varying vec3 p;
varying vec3 nm;
float acaso(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 v) {
	vec2 i = floor(v); vec2 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1, 0)), f.x), mix(acaso(i + vec2(0, 1)), acaso(i + vec2(1, 1)), f.x), f.y);
}
// um fio para fora, senão a pintura e a malha disputam o mesmo ponto e a arma fica rajada
void vertex() { p = VERTEX; nm = NORMAL; VERTEX += NORMAL * 0.0004; }
void fragment() {
	// desenho no plano mais de frente para a face (lados: z,y; topo: z,x; ponta: x,y)
	// (os pesos desempatam as quinas a 45 graus)
	vec3 n = abs(nm) * vec3(1.0, 1.09, 0.92);
	vec2 q = n.x > n.y && n.x > n.z ? p.zy : (n.y > n.z ? p.zx : p.xy);
	float d = 0.0;
	vec3 cor = base.rgb;
	if (padrao == 0) {
		float faixa = fract((p.z + p.y * 0.6) * 1.6 - TIME * 0.35);
		d = step(0.90, faixa) * 0.85;
		float luz = dot(normalize(NORMAL), normalize(vec3(0.35, 0.8, 0.5)));
		cor *= luz > 0.72 ? 1.25 : (luz > 0.15 ? 1.0 : 0.72);
	} else if (padrao == 1) {
		vec2 g = q * 34.0; vec2 c = floor(g); vec2 f = abs(fract(g) - 0.5);
		float r = acaso(c);
		float linha = r > 0.5 ? step(f.y, 0.09) : step(f.x, 0.09);
		linha = max(linha, step(length(f), 0.2) * step(0.72, acaso(c + 7.0)));
		linha *= step(0.3, acaso(c + 3.0));
		d = linha * (0.55 + 0.45 * step(0.75, fract(q.x * 3.0 - TIME * 0.7)));
	} else if (padrao == 2) {
		float v = abs(ruido(q * 26.0 + vec2(TIME * 0.12, 0.0)) - 0.5) + 0.35 * abs(ruido(q * 55.0) - 0.5);
		d = step(v, 0.075) * (0.7 + 0.3 * sin(TIME * 3.0 + q.x * 20.0));
	} else if (padrao == 3) {
		float h = ruido(vec2(q.x * 16.0 + TIME * 0.9, q.y * 34.0));
		float onda = 0.5 + 0.5 * sin(q.x * 13.0 + TIME * 1.1);
		d = step(0.62, h * 0.75 + onda * 0.35);
	} else if (padrao == 4) {
		d = step(0.62, fract((q.x + q.y) * 13.0));
	} else if (padrao == 5) {
		d = step(0.8, fract(q.y * 60.0)) * 0.5 + step(0.93, fract(q.x * 1.8 - TIME * 0.45));
	} else if (padrao == 7) {
		float h = floor(fract(p.z * 1.1 + p.x * 0.9 - TIME * 0.25) * 9.0) / 9.0;
		cor = mix(base.rgb, 0.62 + 0.38 * cos(6.2832 * (h + vec3(0.0, 0.33, 0.67))), 0.85);
	} else {
		vec2 g = q * 24.0; g.x += 0.5 * mod(floor(g.y), 2.0);
		d = step(length(fract(g) - 0.5), 0.24);
	}
	d = clamp(d, 0.0, 1.0) * brilho.a;
	ALBEDO = mix(cor, brilho.rgb, d);
	EMISSION = padrao == 4 ? vec3(0.0) : brilho.rgb * d * 0.55 * forca;
	ALPHA = clamp(max(base.a * forca, d * mix(0.45, 1.0, forca)), 0.0, 1.0);
}
"""

static var _shader: Shader
static var _pinturas := {}
static var _aquecido := false


## Veste o modelo. Pode ser chamado de novo no mesmo modelo (troca a roupa).
static func vestir(raiz: Node3D, id: String, nivel: int) -> void:
	for velho in raiz.find_children("RoupaTurbo", "", true, false):
		velho.free()
	if not ROUPAS.has(id):
		return
	if MODELOS.has(id) and _trocar_modelo(raiz, id, nivel >= Turbo.NIVEL_MAX):
		return
	var roupa: Dictionary = ROUPAS[id]
	var pintura: ShaderMaterial = _pintura(id, nivel) if nivel > 0 else null
	var nos := raiz.find_children("*", "MeshInstance3D", true, false)
	if raiz is MeshInstance3D:
		nos.append(raiz)
	for mi: MeshInstance3D in nos:
		if String(mi.name) not in FORA and not mi.find_parent("Maos"):
			mi.material_overlay = pintura
	if nivel < Turbo.NIVEL_MAX:
		return
	var k := 0
	for mi: MeshInstance3D in nos:
		if String(mi.name) == roupa["malha"]:
			var pecas := Node3D.new()
			pecas.name = "RoupaTurbo"
			mi.add_child(pecas)
			_pecas(id, pecas, k)
			k += 1


## Estas não ganham pintura no 2º turbo: o modelo inteiro dá lugar a um feito só para ele.
static func _trocar_modelo(raiz: Node3D, id: String, ligada: bool) -> bool:
	var carcaca := raiz.find_child("Carcaca", true, false)
	if carcaca == null:
		return false
	var velho := carcaca.get_parent()
	for parte in velho.get_children():
		if parte is GeometryInstance3D:
			parte.visible = not ligada
	if ligada:
		var novo := modelo_novo(id)
		novo.name = "RoupaTurbo"
		velho.add_child(novo)
	return ligada


## Desenha uma vez, num pontinho na frente da câmera, tudo que é novo do 2º turbo. A placa de vídeo
## prepara as pinturas aqui, na entrada do jogo, e não no meio da luta (era um engasgo).
static func aquecer(na_camera: Node3D) -> void:
	if _aquecido:
		return
	_aquecido = true
	var ponto := Node3D.new()
	ponto.name = "AquecimentoTurbo"
	ponto.position.z = -1.0
	ponto.scale = Vector3.ONE * 0.002
	for id: String in MODELOS:
		ponto.add_child(modelo_novo(id))
	ponto.add_child(Moedas.amostra())
	na_camera.add_child(ponto)
	for i in 4:
		await na_camera.get_tree().process_frame
		if not is_instance_valid(na_camera) or not na_camera.is_inside_tree():
			return
	ponto.queue_free()


## O modelo próprio do 2º turbo, ou null se a arma ainda usa pintura e peças.
static func modelo_novo(id: String) -> ModeloTurbo:
	return MODELOS[id].new() if MODELOS.has(id) else null


static func _pintura(id: String, nivel: int) -> ShaderMaterial:
	var chave := "%s%d" % [id, nivel]
	if not _pinturas.has(chave):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		var roupa: Dictionary = ROUPAS[id]
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("base", roupa["base"])
		m.set_shader_parameter("brilho", roupa["brilho"])
		m.set_shader_parameter("padrao", roupa["padrao"])
		m.set_shader_parameter("forca", 1.0 if nivel >= 2 else 0.35)
		_pinturas[chave] = m
	return _pinturas[chave]


# ------------------------------------------------------------------ peças
static func _mi(pai: Node3D, malha: Mesh, pos: Vector3, cor: Color, luz := false, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.position = pos
	mi.rotation = giro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if luz:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = cor
		mi.material_override = m
	else:
		mi.material_override = Catalogo.material(cor)
	pai.add_child(mi)
	return mi


static func _bloco(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func _tubo(raio: float, altura: float, lados := 12, topo := -1.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = raio
	m.top_radius = raio if topo < 0.0 else topo
	m.height = altura
	m.radial_segments = lados
	m.rings = 1
	return m


static func _aro(raio: float, grossura: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = raio - grossura
	m.outer_radius = raio
	m.rings = 18
	m.ring_segments = 6
	return m


static func _bola(raio: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio * 2.0
	m.radial_segments = 10
	m.rings = 5
	return m


static func _girar(pai: Node3D, pos: Vector3, eixo: Vector3, vel: float) -> Giro:
	var g := Giro.new()
	g.position = pos
	g.eixo = eixo
	g.vel = vel
	pai.add_child(g)
	return g


## Frente da arma = -Z, medidas no espaço da malha principal. k: 0 ou 1 (as duas da Ping & Pong).
static func _pecas(id: String, p: Node3D, k: int) -> void:
	var deitado := Vector3(PI * 0.5, 0, 0)
	var luz: Color = ROUPAS[id]["brilho"]
	match id:
		"lutogun":  # halo que gira em cima da lápide e duas asinhas
			var halo := _girar(p, Vector3(0, 0.098, -0.015), Vector3(0.12, 1, 0), 1.6)
			_mi(halo, _aro(0.052, 0.009), Vector3.ZERO, Color("#FFE9A8"), true)
			for lado in [-1.0, 1.0]:
				for i in 3:
					_mi(p, _bloco(0.006, 0.02, 0.085 - i * 0.018), Vector3(lado * (0.047 + i * 0.006), 0.022 - i * 0.02, 0.075 + i * 0.006),
						Color("#EFE4FF"), false, Vector3(0.45 - i * 0.12, lado * 0.42, 0))
		"biatrix":  # três bobinas no cano, a do meio girando com bolinhas
			for i in 3:
				_mi(p, _aro(0.122, 0.018), Vector3(0, 0.025, -0.44 + i * 0.075), Color("#6B3FA8") if i != 1 else luz, i == 1, deitado)
			var volta := _girar(p, Vector3(0, 0.025, -0.40), Vector3.FORWARD, 3.0)
			for i in 4:
				var ang := TAU * i / 4.0
				_mi(volta, _bola(0.017), Vector3(cos(ang), sin(ang), 0) * 0.137, Color("#C9FF9E"), true)
		"escopta":  # tambor de 30, camisa furada no cano e boca larga
			_mi(p, _tubo(0.074, 0.07, 16), Vector3(0, -0.098, -0.135), Color("#4A4152"), false, deitado)
			_mi(p, _tubo(0.052, 0.078, 16), Vector3(0, -0.098, -0.135), Color("#FF9A3C"), false, deitado)
			for i in 6:
				var ang := TAU * i / 6.0
				_mi(p, _tubo(0.011, 0.084, 8), Vector3(cos(ang) * 0.034, -0.098 + sin(ang) * 0.034, -0.135), Color("#F3DB9D"), false, deitado)
			_mi(p, _tubo(0.031, 0.085, 10, 0.024), Vector3(0, 0.022, -0.655), Color("#4A4152"), false, deitado)
			for i in 4:
				_mi(p, _bloco(0.052, 0.010, 0.022), Vector3(0, 0.032, -0.22 - i * 0.05), luz, true)
		"pingpong":  # raquete na coronha e bolinha rodando no cano
			var cor := Color("#EF5B4C") if k == 0 else Color("#4C7FEF")
			_mi(p, _tubo(0.052, 0.012, 16), Vector3(0, 0.078, 0.02), cor, false, Vector3(0.25, 0, 0))
			_mi(p, _tubo(0.044, 0.016, 16), Vector3(0, 0.078, 0.02), cor.lightened(0.25), false, Vector3(0.25, 0, 0))
			var orbita := _girar(p, Vector3(0, 0.021, -0.21), Vector3.FORWARD, 7.0 if k == 0 else -7.0)
			_mi(orbita, _bola(0.016), Vector3(0, 0.058, 0), Color("#FFF7E6"), true)
			_mi(p, _aro(0.034, 0.008), Vector3(0, 0.021, -0.27), Color("#FFF7E6"), false, deitado)
		"katana":  # guarda de coração vermelho, garras e fita
			_mi(p, _bola(0.026), Vector3(0, 0.0, -0.012), Color("#FF3B55"), true)
			for lado in [-1.0, 1.0]:
				_mi(p, _tubo(0.014, 0.085, 6, 0.0), Vector3(lado * 0.040, 0.0, -0.040), Color("#E9C47E"), false, Vector3(-PI * 0.5, 0, -lado * 0.3))
				_mi(p, _tubo(0.010, 0.06, 6, 0.0), Vector3(0, lado * 0.052, -0.03), Color("#E9C47E"), false, Vector3(-PI * 0.5 + lado * 0.3, 0, 0))
			var fita := _girar(p, Vector3(0, 0, 0.262), Vector3.RIGHT, 0.0)
			fita.balanco = 0.35
			_mi(fita, _bloco(0.004, 0.13, 0.022), Vector3(0.008, -0.065, 0.0), Color("#E8465A"))
			_mi(fita, _bloco(0.004, 0.10, 0.020), Vector3(-0.008, -0.05, 0.012), Color("#B8283E"))
		"grampeador":  # segundo trilho de grampos, corrente e giroflex
			for lado in [-1.0, 1.0]:
				_mi(p, _bloco(0.014, 0.022, 0.25), Vector3(lado * 0.050, -0.012, -0.17), METAL)
				_mi(p, _bloco(0.010, 0.028, 0.03), Vector3(lado * 0.050, -0.012, -0.30), Color("#D8DCE6"))
				for i in 6:
					_mi(p, _aro(0.014, 0.005), Vector3(lado * 0.059, -0.012, -0.075 - i * 0.021), Color("#D8DCE6"), false,
						Vector3(0, 0, PI * 0.5) if i % 2 == 0 else Vector3(PI * 0.5, 0, 0))
			var giro := _girar(p, Vector3(-0.052, 0.022, 0.06), Vector3.UP, 6.0)
			_mi(giro, _tubo(0.018, 0.026, 10), Vector3.ZERO, Color("#FF7A2E"), true)
			_mi(giro, _bloco(0.012, 0.018, 0.04), Vector3.ZERO, Color("#FFF0B0"), true)
		"mouse_bumerangue":  # cantos de seleção girando em volta e duas aletas
			var sel := _girar(p, Vector3(0, 0.02, -0.01), Vector3.UP, 1.2)
			for i in 4:
				var b := Basis(Vector3.UP, TAU * i / 4.0)
				for eixo in 2:
					var peca := _mi(sel, _bloco(0.052, 0.009, 0.009), b * (Vector3(0.112, 0, 0.138) if eixo == 0 else Vector3(0.134, 0, 0.116)), luz, true)
					peca.basis = b * Basis(Vector3.UP, 0.0 if eixo == 0 else PI * 0.5)
			for lado in [-1.0, 1.0]:
				_mi(p, _bloco(0.008, 0.034, 0.095), Vector3(lado * 0.070, 0.045, 0.02), Color("#FF8FD3"), false, Vector3(0.3, lado * 0.2, -lado * 0.5))
		"cafeteira":  # chantilly, canudo e aro dourado
			for i in 7:
				var ang := TAU * i / 7.0
				_mi(p, _bola(0.024), Vector3(cos(ang) * 0.054, 0.098, sin(ang) * 0.054), Color("#FFF7E6"))
			_mi(p, _tubo(0.0065, 0.15, 7), Vector3(0.030, 0.135, -0.02), Color("#EF5B7B"), false, Vector3(0.25, 0, -0.3))
			_mi(p, _aro(0.074, 0.010), Vector3(0, 0.050, 0), OURO_COR)
			_mi(p, _aro(0.064, 0.010), Vector3(0, -0.070, 0), OURO_COR)
		"chicote_rede":  # mais dois plugues na ponta e um anel de luz
			for lado in [-1.0, 1.0]:
				_mi(p, _bloco(0.026, 0.022, 0.055), Vector3(lado * 0.074, 0.018, -0.105), Color("#BFE9FF"), false, Vector3(0, -lado * 0.35, 0))
				_mi(p, _bloco(0.020, 0.006, 0.018), Vector3(lado * 0.084, 0.031, -0.13), OURO_COR, false, Vector3(0, -lado * 0.35, 0))
				_mi(p, _bola(0.008), Vector3(lado * 0.066, 0.034, -0.082), luz, true)
			var anel := _girar(p, Vector3(0, 0.005, -0.02), Vector3.FORWARD, 2.0)
			_mi(anel, _aro(0.050, 0.008), Vector3.ZERO, luz, true, deitado)
			_mi(anel, _bloco(0.018, 0.018, 0.018), Vector3(0, 0.048, 0), Color("#FFFFFF"), true)
		"latencia_zero":  # relógio de ecos: três aros no cano e uma antena parabólica
			for i in 3:
				_mi(p, _aro(0.040 + i * 0.011, 0.007), Vector3(0, 0.034, -0.56 - i * 0.065), luz.lerp(Color("#B593DF"), i * 0.5), true, deitado)
			_mi(p, _tubo(0.010, 0.05, 6), Vector3(-0.068, 0.10, -0.03), METAL)
			var prato := _girar(p, Vector3(-0.068, 0.135, -0.03), Vector3.UP, 1.5)
			_mi(prato, _tubo(0.012, 0.022, 12, 0.042), Vector3(0, 0, -0.012), Color("#F5FAFB"), false, Vector3(-PI * 0.42, 0, 0))
			_mi(prato, _bola(0.009), Vector3(0, 0.006, -0.036), Color("#FF9CCE"), true)
		"fibra_laser":  # prisma que gira na ponta e três fibras coloridas
			var prisma := _girar(p, Vector3(0, 0.062, -0.215), Vector3.UP, 2.6)
			var tri := PrismMesh.new()
			tri.size = Vector3(0.056, 0.052, 0.030)
			_mi(prisma, tri, Vector3.ZERO, Color("#E9FBFF"), true)
			_mi(prisma, _bloco(0.060, 0.007, 0.034), Vector3(0, -0.028, 0), Color("#7A3FA0"))
			for i in 3:
				_mi(p, _tubo(0.0055, 0.19, 6), Vector3(-0.026 + i * 0.026, 0.030 if i == 1 else 0.022, -0.115),
					[Color("#FF5D7E"), Color("#FFE06B"), Color("#63E6FF")][i], true, deitado)
		"teclado_mecanico":  # dois escapamentos e as teclas G A M E em chamas, mais altas
			for lado in [-1.0, 1.0]:
				_mi(p, _tubo(0.021, 0.30, 10), Vector3(lado * 0.170, -0.010, -0.30), METAL, false, deitado)
				_mi(p, _tubo(0.026, 0.05, 10, 0.020), Vector3(lado * 0.170, -0.010, -0.135), Color("#3A3340"), false, Vector3(-PI * 0.5, 0, 0))
				_mi(p, _tubo(0.019, 0.07, 8, 0.0), Vector3(lado * 0.170, -0.010, -0.09), Color("#FF9A3C"), true, deitado)
			for i in 4:
				_mi(p, _bloco(0.042, 0.030, 0.042), Vector3(-0.075 + (i % 2) * 0.05, 0.048, -0.52 + (i / 2) * 0.05),
					[Color("#FF5D3C"), Color("#FFB03C"), Color("#FFD35C"), Color("#FF7A4D")][i])
		"carimbo_demitido":  # coroa de chefe no cabo e cantoneiras douradas
			_mi(p, _tubo(0.050, 0.022, 12), Vector3(0, 0.205, 0), OURO_COR)
			for i in 6:
				var ang := TAU * i / 6.0
				_mi(p, _tubo(0.014, 0.040, 5, 0.0), Vector3(cos(ang) * 0.042, 0.235, sin(ang) * 0.042), OURO_COR)
				_mi(p, _bola(0.0075), Vector3(cos(ang) * 0.042, 0.257, sin(ang) * 0.042), Color("#FF5D7E"), true)
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_mi(p, _bloco(0.040, 0.050, 0.034), Vector3(x * 0.156, -0.092, z * 0.072), OURO_CLARO)


## Peça que gira sozinha (ou balança, com vel 0).
class Giro:
	extends Node3D
	var eixo := Vector3.UP
	var vel := 1.0
	var balanco := 0.0
	var _t := 0.0

	func _ready() -> void:
		eixo = eixo.normalized()

	func _process(dt: float) -> void:
		if balanco > 0.0:
			_t += dt
			rotation = eixo * (0.5 + sin(_t * 3.1) * balanco)
		else:
			rotate(eixo, vel * dt)
