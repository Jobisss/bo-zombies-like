class_name ModeloKatanaTurbo
extends ModeloTurbo
## Katana Fibra do 2º turbo: uma katana vampira. O morceguinho é a guarda e segura a lâmina entre as
## orelhas; o canal de vidro no meio enche de sangue a cada corte e fica cheio quando vem o golpe
## forte. As asas batem nos cortes, o coração do cabo pulsa quando a arma cura, e na Onda de Fibra (G)
## as asas abrem inteiras com os olhos e o sangue acesos.
## Medidas e lugar da mão iguais aos de ModeloKatana: lâmina para -Z, cabo para +Z, fio para -Y.
## 5 malhas (corpo, duas asas, coração, sangue por cima), um material só fora o sangue.

const PONTA := Vector3(0, 0.055, -0.895)
## Ombro de cada asa e de onde o coração pende.
const OMBRO := Vector3(0, 0.026, -0.022)
const GANCHO := Vector3(0, -0.004, 0.262)
const CABECA := Vector3(0, 0, -0.030)

enum { VINHO, PRATA, OURO, PELO, ASA, OSSO, SANGUE, OLHO }
## Pedaços da textura: [z frente, z trás, y baixo, y cima, u0, v0, u1, v1]
const REGIOES := {
	"lamina": [-0.92, -0.03, -0.04, 0.10, 0.0, 0.0, 1.0, 322.0 / 1024.0],
	"corpo": [-0.92, -0.03, -0.04, 0.10, 0.0, 330.0 / 1024.0, 1.0, 652.0 / 1024.0],
	"asa": [-0.075, 0.045, 0.0, 0.135, 0.0, 660.0 / 1024.0, 324.0 / 2048.0, 1.0],
}

const TONS := """
	vec3(0.24, 0.04, 0.15), vec3(0.40, 0.06, 0.22), vec3(0.58, 0.10, 0.29), vec3(0.80, 0.22, 0.41), vec3(1.0, 0.70, 0.77),
	vec3(0.52, 0.46, 0.60), vec3(0.70, 0.64, 0.76), vec3(0.88, 0.83, 0.90), vec3(0.97, 0.94, 0.98), vec3(1.0, 1.0, 1.0),
	vec3(0.52, 0.28, 0.10), vec3(0.76, 0.47, 0.14), vec3(0.95, 0.70, 0.24), vec3(1.0, 0.86, 0.45), vec3(1.0, 0.97, 0.80),
	vec3(0.15, 0.10, 0.23), vec3(0.24, 0.17, 0.35), vec3(0.36, 0.27, 0.50), vec3(0.50, 0.39, 0.66), vec3(0.74, 0.64, 0.88),
	vec3(0.45, 0.07, 0.20), vec3(0.65, 0.12, 0.26), vec3(0.87, 0.22, 0.34), vec3(0.98, 0.42, 0.48), vec3(1.0, 0.74, 0.74),
	vec3(0.60, 0.50, 0.55), vec3(0.80, 0.71, 0.70), vec3(0.97, 0.92, 0.84), vec3(1.0, 0.98, 0.92), vec3(1.0, 1.0, 1.0),
	vec3(0.55, 0.02, 0.10), vec3(0.76, 0.04, 0.14), vec3(0.95, 0.10, 0.20), vec3(1.0, 0.32, 0.36), vec3(1.0, 0.82, 0.80),
	vec3(0.88, 0.48, 0.08), vec3(0.98, 0.66, 0.12), vec3(1.0, 0.82, 0.22), vec3(1.0, 0.92, 0.45), vec3(1.0, 1.0, 0.86)
"""
const PINTURA := """if (gravada > 0.5) {
		cor = mix(cor, cor_de(0, t), g.r * (1.0 - g.g));
		cor = mix(cor, cor_de(2, max(t, 0.45)), g.g * (1.0 - g.r));
		cor = mix(cor, rgb(0.12, 0.02, 0.10), g.b);
	}
	claridade = tipo == 7 ? 0.95 : 0.76;
	if (tipo == 6) {
		// canal de vidro: o sangue sobe da guarda até a ponta conforme o medidor
		float sobe = (-p.z - 0.105) / 0.635;
		float cheio = p.z > -0.09 ? 1.0 : step(sobe, medidor + sin(p.y * 900.0 + TIME * 6.0) * 0.006);
		float bolha = step(0.86, sin(p.z * 95.0 + TIME * 5.0) * sin(p.z * 41.0 + 1.3 + TIME * 2.2)) * step(p.z, -0.09);
		cor = mix(rgb(0.24, 0.05, 0.16) + cor * 0.12, mix(cor, rgb(1.0, 0.55, 0.55), bolha), cheio);
		claridade = 0.76 + 0.20 * cheio;
	}
	if (febre > 0.0) {
		// na Onda de Fibra os olhos ficam em brasa e o sangue corre aceso pelo canal e pelas nervuras
		if (tipo == 7) cor = mix(cor, rgb(1.0, 0.25, 0.22), febre * step(t, 0.86));
		float corre = step(0.55, fract(p.z * 5.0 + TIME * 3.2));
		if (tipo == 6) cor = mix(cor, mix(rgb(1.0, 0.20, 0.28), rgb(1.0, 0.56, 0.58), corre), febre);
		cor = mix(cor, mix(rgb(1.0, 0.30, 0.36), rgb(1.0, 0.86, 0.80), corre), febre * gravada * g.g);
		acesa = tipo >= 6 ? 1.0 : gravada * g.g;
	}"""

var _asas: Array[MeshInstance3D] = []
var _coracao: MeshInstance3D
var _sujeira: MeshInstance3D
var _batida := 0.0  # asas no corte
var _pulso := 0.0  # coração na cura
var _medidor := 0.0
var _alvo := 0.0  # medidor pedido pelo combo
var _balanco := Vector2.ZERO  # giro do coração pendurado e a velocidade
var _t := 0.0


func _init() -> void:
	_preparar("KatanaTurbo")
	_parte("Corpo")
	for lado in [-1.0, 1.0]:
		var asa := _parte("AsaBaixo" if lado < 0.0 else "AsaCima")
		asa.position = Vector3(0, OMBRO.y * lado, OMBRO.z)
		_asas.append(asa)
	_coracao = _parte("Coracao")
	_coracao.position = GANCHO
	_sujeira = _parte("SangueNaLamina")
	_sujeira.visible = false  # aparece quando a arma na mão empresta o material
	_medir_ja(0.15)
	_mexer()


func _receita() -> Dictionary:
	return {"tons": TONS, "lustram": 3, "fosco": PELO, "pintura": PINTURA,
		"gravura": preload("res://dados/armas_tex/katana_turbo.png")}


func _fazer_malhas() -> Dictionary:
	return {"Corpo": _corpo(), "AsaBaixo": _asa(-1.0), "AsaCima": _asa(1.0), "Coracao": _fazer_coracao(),
		"SangueNaLamina": _malha_sangue()}


func boca() -> Vector3:
	return PONTA


## A lâmina suja usa o mesmo material da katana normal (Atirador cuida de quanto).
func sujar_com(material: Material) -> void:
	_sujeira.material_override = material
	_sujeira.visible = true


## Um corte começou: as asas batem.
func disparar() -> void:
	_batida = 1.0
	_balanco.y += 9.0


## Cortou alguém e curou: o coração pulsa.
func beber() -> void:
	_pulso = 1.0


## 0 a 1: quanto falta para o golpe forte.
func medir(quanto: float) -> void:
	_alvo = lerpf(0.15, 1.0, quanto)


func _medir_ja(quanto: float) -> void:
	_medidor = quanto
	_alvo = quanto
	_mat.set_shader_parameter("medidor", quanto)


func posar_tiro(ligada: bool) -> void:
	_batida = 0.5 if ligada else 0.0
	_pulso = 0.5 if ligada else 0.0
	_medir_ja(0.7 if ligada else 0.15)
	_mexer()


func acender(quanto: float) -> void:
	super(quanto)
	_mexer()


func _process(dt: float) -> void:
	super(dt)
	_t += dt
	_batida = maxf(_batida - dt * 3.4, 0.0)
	_pulso = maxf(_pulso - dt * 2.6, 0.0)
	var alvo := maxf(_alvo, _febre_agora)
	if not is_equal_approx(_medidor, alvo):
		# enche ligeiro e esvazia mais devagar
		_medidor = move_toward(_medidor, alvo, dt * (2.2 if alvo > _medidor else 1.4))
		_mat.set_shader_parameter("medidor", _medidor)
	_balanco.y += (-_balanco.x * 60.0 - _balanco.y * 3.5) * dt
	_balanco.x = clampf(_balanco.x + _balanco.y * dt, -1.1, 1.1)
	_mexer()


func _mexer() -> void:
	var abre := smoothstep(0.0, 1.0, _febre_agora)
	var bate := sin(_batida * PI * 2.0) * _batida
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		# parado as asas ficam meio recolhidas; no corte batem e no G abrem inteiras
		var aberta := clampf(0.72 + sin(_t * 2.1) * 0.015 + absf(bate) * 0.30 + abre * 0.55, 0.0, 1.35)
		var giro_plano := lado * (0.30 - absf(bate) * 0.30 - abre * 0.42)
		var giro_asa := bate * 0.55 + abre * sin(_t * 16.0) * 0.30
		_asas[i].basis = Basis(Vector3.BACK, lado * giro_asa) * Basis(Vector3.RIGHT, giro_plano) \
			* Basis.from_scale(Vector3(1.0, aberta, 0.86 + abre * 0.24))
	# dois toques por batida, como coração de verdade
	var ritmo := 1.4 + abre * 2.6
	var f := fmod(_t * ritmo, 1.0)
	var tum := maxf(1.0 - absf(f - 0.10) * 12.0, 0.0) + 0.6 * maxf(1.0 - absf(f - 0.32) * 12.0, 0.0)
	_coracao.scale = Vector3.ONE * (1.0 + tum * 0.07 + sin(_pulso * PI) * 0.38 + abre * 0.12)
	_coracao.rotation = Vector3(_balanco.x, 0.0, sin(_t * 1.3) * 0.06)


# ------------------------------------------------------------------ malhas
## Quanto a lâmina sobe em z (igual ao de ferramentas/gerar_textura_katana_turbo.py).
static func _curva(z: float) -> float:
	var t := (-z - 0.05) / 0.85
	return 0.046 * t * t


static func _c(z: float, y: float, raio := 0.0) -> Vector3:
	return Vector3(z, y + _curva(z), raio)


## Costas da lâmina, da guarda para a ponta: arcos com espinhos virados para trás, como beira de asa.
static func _costas() -> Array:
	return [
		_c(-0.045, 0.021), _c(-0.150, 0.021, 0.05), _c(-0.225, 0.0245, 0.03), _c(-0.250, 0.046, 0.002),
		_c(-0.300, 0.0235, 0.05), _c(-0.385, 0.0245, 0.03), _c(-0.415, 0.052, 0.002),
		_c(-0.470, 0.0245, 0.05), _c(-0.548, 0.0250, 0.03), _c(-0.580, 0.056, 0.002),
		_c(-0.635, 0.0240, 0.05), _c(-0.703, 0.0245, 0.03), _c(-0.735, 0.056, 0.002),
		_c(-0.785, 0.0230, 0.05),
	]


static func _corpo() -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	# lâmina de prata: a silhueta inteira
	var lamina := _costas()
	lamina.append(Vector3(PONTA.z, PONTA.y, 0.001))
	for z: float in [-0.860, -0.800, -0.720, -0.620, -0.510, -0.390, -0.260, -0.150]:
		lamina.append(_c(z, -0.028 if z > -0.83 else -0.022, 0.12))
	lamina.append(_c(-0.045, -0.022))
	f.macio(lamina, 0.0, 0.0050, 0.0044, PRATA, "lamina", 1)
	# corpo cor de vinho, mais alto, das costas até o meio
	var vinho := _costas()
	vinho.append(_c(-0.832, 0.0130, 0.003))
	for z: float in [-0.780, -0.660, -0.540, -0.420, -0.300, -0.180, -0.045]:
		vinho.append(_c(z, -0.0060))
	f.macio(vinho, 0.0, 0.0082, 0.0026, VINHO, "corpo", 1)
	# canal de vidro dos dois lados, com anéis de ouro nas pontas
	var canal: Array = []
	for k in 11:
		var z := lerpf(-0.105, -0.740, k / 10.0)
		canal.append(Vector2(z, 0.0050 + _curva(z)))
	f.tubo(canal, 0.0112, 0.0052, SANGUE)
	for z: float in [-0.108, -0.420, -0.737]:
		f.macio([_c(z + 0.007, -0.0030, 0.002), _c(z + 0.007, 0.0130, 0.002), _c(z - 0.007, 0.0130, 0.002), _c(z - 0.007, -0.0030, 0.002)],
			0.0, 0.0126, 0.002, OURO, "", 1)
	# colarinho de ouro onde a lâmina sai da cabeça
	f.macio([Vector3(-0.086, -0.0260, 0.004), Vector3(-0.086, 0.0260, 0.004), Vector3(-0.056, 0.0280, 0.0), Vector3(-0.056, -0.0280, 0.0)],
		0.0, 0.0135, 0.004, OURO, "", 1)
	_morcego(f)
	_cabo(f)
	return f.fechar()


## Cabeça do morcego: uma cara de cada lado da lâmina, com a testa virada para a ponta.
static func _morcego(f: FormaArma) -> void:
	var deitado := Basis(Vector3.UP, PI * 0.5)  # o torno passa a girar em volta de X
	for lado in [-1.0, 1.0]:
		f.mover = Transform3D(deitado.rotated(Vector3.UP, 0.0 if lado > 0.0 else PI), CABECA)
		f.torno(0.0, [[0.0300, 0.0], [0.0285, 0.0130], [0.0235, 0.0245], [0.0150, 0.0335], [0.0050, 0.0375], [0.0, 0.0380]], PELO, 18)
	f.mover = Transform3D.IDENTITY
	for y: float in [-1.0, 1.0]:
		# orelhas altas, uma de cada lado da lâmina
		f.mover = Transform3D(Basis.from_scale(Vector3(1, y, 1)), Vector3.ZERO)
		f.macio([Vector3(-0.040, 0.0100, 0.0), Vector3(-0.070, 0.0290, 0.02), Vector3(-0.118, 0.0480, 0.003), Vector3(-0.088, 0.0560, 0.03), Vector3(-0.030, 0.0370, 0.0)],
			0.0, 0.0130, 0.006, PELO)
		f.macio([Vector3(-0.055, 0.0290, 0.003), Vector3(-0.076, 0.0375, 0.02), Vector3(-0.104, 0.0480, 0.002), Vector3(-0.084, 0.0500, 0.02), Vector3(-0.052, 0.0400, 0.003)],
			0.0, 0.0150, 0.003, ASA, "", 1)
	f.mover = Transform3D.IDENTITY
	for lado: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			_na_cara(f, lado, Vector2(-0.040, y * 0.0150), 0.0105, 0.0125, 0.0060, 0.0, OLHO)
			_na_cara(f, lado, Vector2(-0.0385, y * 0.0120), 0.0042, 0.0070, 0.0050, 0.0032, PELO)
			_na_cara(f, lado, Vector2(-0.0435, y * 0.0165), 0.0026, 0.0028, 0.0040, 0.0052, OSSO)
			# sobrancelha brava, caída para o meio
			_na_cara(f, lado, Vector2(-0.0510, y * 0.0155), 0.0135, 0.0052, 0.0070, 0.0040, PELO, y * lado * -0.42)
			# presas
			f.mover = Transform3D(Basis.IDENTITY, Vector3(lado * 0.0235, y * 0.0085, -0.012))
			f.torno(0.0, [[0.0170, 0.0], [0.0080, 0.0030], [0.0, 0.0048], [-0.0040, 0.0030]], OSSO, 6)
			f.mover = Transform3D.IDENTITY
		_na_cara(f, lado, Vector2(-0.0240, 0.0), 0.0058, 0.0042, 0.0050, 0.0010, ASA)
		_na_cara(f, lado, Vector2(-0.0140, 0.0), 0.0125, 0.0050, 0.0040, 0.0, VINHO)


## Mancha oval na cara, em (z, y). largo = para os lados da cara (Y), alto = para a testa (Z).
static func _na_cara(f: FormaArma, lado: float, onde: Vector2, largo: float, alto: float, grosso: float, sai: float, tipo: int, giro := 0.0) -> void:
	var d := Vector2(onde.x - CABECA.z, onde.y)
	var r := d.length() / 0.038
	var x := 0.030 * sqrt(maxf(1.0 - r * r, 0.05))
	# normal da cabeça oval naquele ponto
	var n := Vector3(lado * x / 0.0009, d.y / 0.001444, d.x / 0.001444).normalized()
	var cima := Vector3.FORWARD.slide(n).normalized()
	var base := Basis(n, cima.cross(n) * -1.0, cima * -1.0).rotated(n, giro)
	f.mover = Transform3D(base * Basis.from_scale(Vector3(grosso, largo, alto) * 100.0), Vector3(lado * x, onde.y, onde.x) + n * (sai - 0.001))
	f.bola(Vector3.ZERO, 0.01, tipo)
	f.mover = Transform3D.IDENTITY


static func _cabo(f: FormaArma) -> void:
	# gola de pelo, cabo escuro com losangos e ponteira de ouro
	f.torno(0.0, [[0.026, 0.0185], [0.023, 0.0225], [0.016, 0.0225], [0.012, 0.0190]], OURO, 12)
	f.torno(0.0, [[0.236, 0.0170], [0.120, 0.0185], [-0.004, 0.0195]], PELO, 10)
	for k in 4:
		var z := 0.045 + k * 0.050
		for lado: float in [-1.0, 1.0]:
			f.macio([Vector3(z - 0.018, 0.0, 0.0), Vector3(z, 0.0110, 0.003), Vector3(z + 0.018, 0.0, 0.0), Vector3(z, -0.0110, 0.003)],
				lado * 0.0170, 0.0040, 0.002, ASA, "", 1)
	f.torno(0.0, [[0.268, 0.0], [0.266, 0.0120], [0.258, 0.0200], [0.242, 0.0225], [0.230, 0.0205]], OURO, 12)


## Asa com o ombro na origem, aberta para +Y (lado 1) ou -Y (lado -1).
static func _asa(lado: float) -> ArrayMesh:
	var f := FormaArma.new(REGIOES)
	f.mover = Transform3D(Basis.from_scale(Vector3(1, lado, 1)), Vector3.ZERO)
	# pele com a beira em arcos
	f.macio([
		Vector3(0.012, -0.004, 0.0), Vector3(-0.012, 0.004, 0.0), Vector3(-0.046, 0.046, 0.004), Vector3(-0.036, 0.088, 0.05), Vector3(0.010, 0.124, 0.002),
		Vector3(0.002, 0.092, 0.024), Vector3(0.032, 0.076, 0.002), Vector3(0.012, 0.054, 0.022), Vector3(0.036, 0.034, 0.002), Vector3(0.018, 0.016, 0.02),
	], 0.0, 0.0036, 0.0024, ASA, "asa", 1)
	# osso da frente, do ombro ao pulso e do pulso à ponta, e a unha
	f.tubo([Vector2(-0.002, -0.004), Vector2(-0.028, 0.020), Vector2(-0.047, 0.047)], 0.0085, 0.0064, PELO)
	f.tubo([Vector2(-0.047, 0.047), Vector2(-0.034, 0.086), Vector2(0.009, 0.122)], 0.0062, 0.0042, PELO)
	f.mover = Transform3D(Basis.from_scale(Vector3(1, lado, 1)) * Basis(Vector3.RIGHT, -0.35), Vector3(0, lado * 0.047, -0.047))
	f.torno(0.0, [[0.004, 0.0], [0.002, 0.0094], [-0.006, 0.0078], [-0.024, 0.0]], OSSO, 7)
	return f.fechar()


## Coração pendurado numa argola. Origem no gancho; pende para -Y.
static func _fazer_coracao() -> ArrayMesh:
	var f := FormaArma.new()
	f.tubo([Vector2(0.0, 0.004), Vector2(0.007, -0.004), Vector2(0.0, -0.012), Vector2(-0.007, -0.004), Vector2(0.0, 0.004)], 0.0022, 0.0022, OURO)
	f.tubo([Vector2(0.0, -0.010), Vector2(0.006, -0.018), Vector2(0.0, -0.026), Vector2(-0.006, -0.018), Vector2(0.0, -0.010)], 0.0022, 0.0022, OURO)
	f.macio([
		Vector3(0.0, -0.0330, 0.002), Vector3(0.0095, -0.0240, 0.010), Vector3(0.0265, -0.0265, 0.012), Vector3(0.0270, -0.0470, 0.014),
		Vector3(0.0, -0.0760, 0.003), Vector3(-0.0270, -0.0470, 0.014), Vector3(-0.0265, -0.0265, 0.012), Vector3(-0.0095, -0.0240, 0.010),
	], 0.0, 0.0125, 0.009, SANGUE)
	return f.fechar()


## Manchas por cima da lâmina (UV: x ao longo dela, y do fio às costas), com o material de ModeloKatana.
static func _malha_sangue() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 12
	# [x, y de baixo, y de cima, v de baixo, v de cima]: no fio e no corpo, que fica mais alto
	for faixa: Array in [[0.0054, -0.0235, -0.0055, 0.0, 0.45], [0.0086, -0.0040, 0.0205, 0.45, 1.0]]:
		for lado: float in [-1.0, 1.0]:
			for i in N:
				for k: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var t := float(i + int(k[0])) / N
					var z := lerpf(-0.10, -0.80, t)
					st.set_normal(Vector3(lado, 0, 0))
					st.set_uv(Vector2(t, faixa[4] if k[1] else faixa[3]))
					st.add_vertex(Vector3(lado * float(faixa[0]), float(faixa[2] if k[1] else faixa[1]) + _curva(z), z))
	return st.commit()
