extends Node3D
## Luvas de primeira pessoa. Os perfis usam o mesmo espaço local do modelo da arma.

const FORA := Vector3(-0.19, -0.40, 0.10)
const PERFIS := {
	"pistola": {
		"direita": Vector3(0, -0.078, 0.018), "apoio": FORA,
		"recarga": Vector3(-0.014, -0.142, 0.038), "buscar": FORA, "giro_apoio": 0.9,
		"pose": Vector3(-0.35, 0.10, 0.52), "queda": 0.025,
	},
	"smg": {
		"direita": Vector3(0, -0.079, 0.034), "apoio": Vector3(-0.008, -0.045, -0.218),
		"recarga": Vector3(-0.021, -0.146, -0.10), "buscar": Vector3(-0.10, -0.31, -0.015),
		"giro_apoio": 0.98, "pose": Vector3(-0.42, 0.16, 0.28), "queda": 0.03,
	},
	"lutogun": {
		"direita": Vector3(0, -0.104, 0.056), "apoio": Vector3(-0.009, -0.066, -0.223),
		"recarga": Vector3(-0.018, -0.147, -0.111), "buscar": Vector3(-0.16, -0.30, -0.064),
		"giro_apoio": 1.02, "pose": Vector3(-0.31, 0.18, 0.38), "queda": 0.032,
	},
	"escopeta": {
		"direita": Vector3(0, -0.080, 0.074), "apoio": Vector3(-0.012, -0.057, -0.317),
		"recarga": Vector3(-0.004, -0.077, -0.047), "buscar": Vector3(-0.09, -0.31, -0.024),
		"giro_apoio": 1.05, "pose": Vector3(-0.30, 0.14, 0.60), "queda": 0.018,
	},
	"escopta": {
		"direita": Vector3(0, -0.075, 0.085), "apoio": Vector3(-0.012, -0.062, -0.345),
		"recarga": Vector3(-0.004, -0.077, -0.100), "buscar": Vector3(-0.09, -0.31, -0.024),
		"giro_apoio": 1.05, "pose": Vector3(-0.30, 0.14, 0.60), "queda": 0.018,
	},
	"rifle": {
		"direita": Vector3(0, -0.081, 0.119), "apoio": Vector3(-0.01, -0.050, -0.242),
		"recarga": Vector3(-0.020, -0.150, -0.104), "buscar": Vector3(-0.20, -0.23, -0.043),
		"giro_apoio": 1.11, "pose": Vector3(-0.26, -0.12, 0.40), "queda": 0.035,
	},
	"cacabug": {
		"direita": Vector3(0, -0.098, 0.033), "apoio": Vector3(-0.018, -0.089, -0.236),
		"recarga": Vector3(-0.066, -0.009, -0.156), "buscar": Vector3(-0.24, -0.20, -0.17),
		"giro_apoio": 1.28, "pose": Vector3(-0.15, 0.28, 0.40), "queda": 0.04,
	},
	# duas pistolas: a mão esquerda segura a Pong, ao lado (Atirador.SEPARACAO_PP)
	"pingpong": {
		"direita": Vector3(0, -0.08, 0.045), "apoio": Vector3(-0.58, -0.08, 0.045),
		"recarga": Vector3(-0.58, -0.08, 0.045), "buscar": Vector3(-0.58, -0.08, 0.045),
		"giro_apoio": 0.15, "giro_apoio_v": Vector3(-0.25, 0.0, 0.15),
		"pose": Vector3(-0.45, 0.0, 0.0), "queda": 0.05,
	},
	# katana numa mão só, no alto do cabo (cabo girado Atirador.GIRO_KATANA). Com as duas mãos
	# o antebraço esquerdo atravessava a tela inteira nos golpes.
	"katana": {
		"direita": Vector3(0, -0.0593, 0.0266), "apoio": FORA,
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.9,
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	# Grampeador Pneumático: direita no cabo, esquerda segurando a lateral da tampa (desce junto no
	# "tchac"; Atirador.desloc_apoio). Na recarga busca a barra de grampos embaixo e põe no trilho.
	"grampeador": {
		"direita": Vector3(0, -0.072, 0.05), "apoio": Vector3(-0.05, 0.08, -0.12),
		"recarga": Vector3(0.0, 0.05, -0.14), "buscar": Vector3(-0.12, -0.30, -0.02),
		"giro_apoio": 1.57, "giro_apoio_v": Vector3(-0.22, -0.06, 1.57),
		"pose": Vector3(0.2, 0.15, 0.45), "queda": 0.03,
	},
	"mouse_bumerangue": {
		"direita": MaoMouse.PEGADA, "giro_direita_v": MaoMouse.GIRO, "pulso": MaoMouse.PULSO,
		"apoio": FORA,
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.9,
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	"cafeteira": {
		"direita": ModeloCafeteira.POS_COPO + ModeloCafeteira.PEGA_COPO,
		"giro_direita_v": Vector3(-0.20, 0.70, -0.27),
		"apoio": ModeloCafeteira.POS_CHALEIRA + ModeloCafeteira.PEGA_CHALEIRA,
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.32,
		"giro_apoio_v": Vector3(-0.46, -0.15, 0.28),
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	"chicote_rede": {
		"direita": ModeloChicote.PEGA, "apoio": FORA,
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.9,
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	"latencia_zero": {
		"direita": ModeloLatencia.PEGA, "apoio": ModeloLatencia.APOIO,
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.84,
		"pose": Vector3(-0.17, 0.31, 0.30), "queda": 0.033,
	},
	"fibra_laser": {
		"direita": ModeloFibraLaser.PEGA, "apoio": FORA,
		"giro_direita_v": Vector3(-0.28, 0.02, -0.31),
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.9,
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	"teclado_mecanico": {
		"direita": ModeloTecladoMecanico.PEGA_DIREITA, "apoio": ModeloTecladoMecanico.PEGA_ESQUERDA,
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.0,
		"giro_direita_v": Vector3(-0.25, -0.35, -0.55),
		"giro_apoio_v": Vector3(-0.25, 0.38, 0.57),
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	"drone_entrega": {
		"direita": ModeloDroneEntrega.PEGA, "apoio": FORA,
		"giro_direita_v": Vector3(-0.31, -0.21, -0.14),
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.0,
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	"carimbo_demitido": {
		"direita": ModeloCarimbo.PEGA, "apoio": Vector3(-0.59, -0.127, -0.06),
		"giro_direita_v": Vector3(-0.22, -0.35, -0.63),
		"giro_apoio_v": Vector3(-0.11, -0.18, 0.18),
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.0,
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	# item de uma vantagem (InstalarPerk): só a mão direita, o item fica na origem
	"vantagem": {
		"direita": Vector3(0.012, -0.012, 0.045), "apoio": FORA,
		"recarga": FORA, "buscar": FORA, "giro_apoio": 0.9,
		"pose": Vector3.ZERO, "queda": 0.0,
	},
	"biatrix": {
		"direita": Vector3(0, -0.134, -0.017), "apoio": Vector3(-0.012, -0.139, -0.272),
		"recarga": Vector3(-0.077, -0.057, 0.095), "buscar": Vector3(-0.19, -0.36, -0.04),
		"giro_apoio": 0.47, "pose": Vector3(-0.28, 0.40, 0.44), "queda": 0.042,
	},
}

const GRAFITE := Color("#525763")
const REFORCO := Color("#626773")
const PELE := Color("#B88870")
const MANGA := Color("#586171")
const BARRA := Color("#3F4859")
const PUNHO := Color("#818367")
const ANEL_PALMA := [
	Vector2(-1.00, -0.50), Vector2(-0.67, -1.00), Vector2(0.66, -1.00), Vector2(1.00, -0.53),
	Vector2(1.00, 0.49), Vector2(0.59, 1.00), Vector2(-0.61, 1.00), Vector2(-1.00, 0.54),
]
const TONS_MANGA: Array[float] = [0.88, 0.80, 0.94, 1.00, 0.92, 0.82, 0.94, 1.00]
const OMBRO_DIREITO := Vector3(0.39, -0.45, -0.18)
const OMBRO_ESQUERDO := Vector3(-0.21, -0.45, -0.18)

static var _malhas_mao: Dictionary = {}
static var _malhas_antebraco: Dictionary = {}
static var _malhas_manga: Dictionary = {}
static var _malhas_barra: Dictionary = {}
static var _materiais: Dictionary = {}
static var _malha_punho: ArrayMesh
static var _malha_aberta: ArrayMesh

var _perfil: Dictionary
var _direita: Node3D
var _esquerda: Node3D
var _antebraco_direito: MeshInstance3D
var _antebraco_esquerdo: MeshInstance3D
var _punho_direita: MeshInstance3D
var _punho_esquerda: MeshInstance3D
var _luva_aberta: MeshInstance3D
var _apoio_movel: Node3D
var _apoio_reposo := Vector3.ZERO
var _duracao_ciclo := 0.0
var _tempo_ciclo := 0.0
## Deslocamento extra das mãos (Ping & Pong: cada mão acompanha o chute da sua pistola).
var desloc_ombro := Vector3.ZERO
var desloc_direita := Vector3.ZERO
var desloc_apoio := Vector3.ZERO
var abertura_direita := 0.0
## Giro extra da mão direita (o pulso vira no arremesso do Mouse Bumerangue).
var giro_extra_direita := Vector3.ZERO
var mao_mouse: MaoMouse
var pivo_direita: Node3D


func montar(id: String, apoio_movel: Node3D) -> void:
	_perfil = PERFIS.get(id, PERFIS["pistola"])
	_apoio_movel = apoio_movel
	if _apoio_movel:
		_apoio_reposo = _apoio_movel.position
	_preparar_malhas()
	_direita = _criar_mao("Direita", 1)
	if id == "mouse_bumerangue":
		# mão própria, com dedos articulados: troca a luva comum só nesta arma
		for parte in _direita.get_children():
			parte.queue_free()
		mao_mouse = MaoMouse.new()
		_direita.add_child(mao_mouse)
	elif id in ["cafeteira", "drone_entrega"]:
		_luva_aberta = _malha("LuvaAberta", _palma_aberta(), GRAFITE, _direita)
	_esquerda = _criar_mao("Esquerda", -1)
	_antebraco_direito = _criar_antebraco("AntebracoDireito", 1)
	_antebraco_esquerdo = _criar_antebraco("AntebracoEsquerdo", -1)
	_punho_direita = _malha("PunhoDireito", _malha_punho, PUNHO, self)
	_punho_esquerda = _malha("PunhoEsquerdo", _malha_punho, PUNHO, self)
	if mao_mouse:
		_punho_direita.mesh = MaoMouse.punho()
		_punho_direita.material_override = null
		_antebraco_direito.mesh = null  # o punho comprido entra na manga: a pele não aparece
	_direita.position = _perfil["direita"]
	_direita.rotation = _perfil.get("giro_direita_v", Vector3(-0.25, 0.0, -0.15))
	_esquerda.position = _perfil["apoio"]
	atualizar(0.0, false, 0.0)


## Onde está a mão esquerda agora (espaço da arma).
func posicao_esquerda() -> Vector3:
	return _esquerda.position if _esquerda else Vector3.ZERO


func posicao_pulso_direito() -> Vector3:
	return _punho_direita.to_global(MaoMouse.NO_DO_FIO if mao_mouse else Vector3(0.040, 0.0, 0.0))


## Onde o fio do Mouse Bumerangue prende no punho (espaço da arma).
func no_do_fio() -> Vector3:
	return _punho_direita.transform * MaoMouse.NO_DO_FIO


func montagem_antebraco_direito() -> Transform3D:
	var pulso := _punho_direita.transform
	pulso.origin -= pulso.basis.y * 0.092
	return pulso


func montagem_almofada() -> Transform3D:
	var pulso := _punho_esquerda.transform
	pulso.origin -= pulso.basis.y * 0.033
	return pulso


func bater(intervalo: float) -> void:
	if _apoio_movel:
		_duracao_ciclo = minf(0.31, intervalo * 0.9)
		_tempo_ciclo = _duracao_ciclo


func giro_recarga() -> Vector3:
	return _perfil["pose"]


func queda_recarga() -> float:
	return _perfil["queda"]


func atualizar(delta: float, recarregando: bool, progresso: float) -> void:
	var apoio: Vector3 = _perfil["apoio"] + desloc_apoio
	var giro: Vector3 = _perfil.get("giro_apoio_v", Vector3(-0.22, -0.06, float(_perfil["giro_apoio"])))
	var pos_direita: Vector3 = _perfil["direita"] + desloc_direita
	var giro_direita: Vector3 = _perfil.get("giro_direita_v", Vector3(-0.25, 0.0, -0.15))
	if _luva_aberta:
		_luva_aberta.visible = abertura_direita > 0.5
		_direita.get_node("Luva").visible = not _luva_aberta.visible
		_direita.get_node("Reforcos").visible = not _luva_aberta.visible
		giro_direita.x += 0.30 * abertura_direita
	giro_direita += giro_extra_direita
	var pose := Transform3D(Basis.from_euler(giro_direita), pos_direita)
	_direita.transform = pivo_direita.transform * pose if pivo_direita else pose
	if _apoio_movel:
		_tempo_ciclo = maxf(0.0, _tempo_ciclo - delta)
		var fase := 1.0 - _tempo_ciclo / maxf(_duracao_ciclo, 0.001)
		var curso := 0.072 * smoothstep(0.1, 0.47, fase) * (1.0 - smoothstep(0.47, 1.0, fase))
		var deslocamento := Vector3.BACK * curso
		_apoio_movel.position = _apoio_reposo + deslocamento
		apoio += deslocamento

	var uma_mao: bool = _perfil["apoio"] == FORA
	var destino := apoio
	if recarregando:
		var buscar: Vector3 = _perfil["buscar"]
		var contato: Vector3 = _perfil["recarga"]
		destino = apoio.lerp(buscar, smoothstep(0.0, 0.30, progresso))
		destino = destino.lerp(contato, smoothstep(0.32, 0.78, progresso))
		destino = destino.lerp(apoio, smoothstep(0.86, 1.0, progresso))
		giro.z = lerpf(giro.z, 0.32, smoothstep(0.20, 0.76, progresso) * (1.0 - smoothstep(0.85, 1.0, progresso)))
	var acompanha := 1.0 - exp(-65.0 * delta) if delta > 0.0 else 1.0
	_esquerda.position = _esquerda.position.lerp(destino, acompanha)
	_esquerda.rotation = _esquerda.rotation.lerp(giro, acompanha)
	var mostrar_esquerda := not uma_mao or recarregando or _esquerda.position.distance_squared_to(FORA) > 0.0025
	_esquerda.visible = mostrar_esquerda
	_antebraco_esquerdo.visible = mostrar_esquerda
	_punho_esquerda.visible = mostrar_esquerda
	# A arma gira na recarga, mas as mangas continuam vindo da câmera.
	var camera_para_arma := (get_parent() as Node3D).transform.affine_inverse()
	_ligar_antebraco(_direita, _antebraco_direito, _punho_direita, camera_para_arma * (OMBRO_DIREITO + desloc_ombro), 1.0)
	if mostrar_esquerda:
		_ligar_antebraco(_esquerda, _antebraco_esquerdo, _punho_esquerda, camera_para_arma * OMBRO_ESQUERDO, -1.0)


func _ligar_antebraco(mao: Node3D, antebraco: MeshInstance3D, punho: MeshInstance3D, ombro: Vector3, lado: float) -> void:
	var no_pulso := Vector3(lado * 0.037, -0.034, 0.066)
	if lado > 0.0:
		no_pulso = _perfil.get("pulso", no_pulso)
	var pulso := mao.transform * no_pulso
	var eixo := pulso - ombro
	var y := eixo.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	var z := x.cross(y)
	antebraco.transform = Transform3D(Basis(x, eixo, z), ombro.lerp(pulso, 0.5))
	punho.transform = Transform3D(Basis(x, y, z), pulso)


func _criar_mao(nome: String, lado: int) -> Node3D:
	var no := Node3D.new()
	no.name = nome
	add_child(no)
	var meshes: Array = _malhas_mao[lado]
	_malha("Luva", meshes[0], GRAFITE, no)
	_malha("Reforcos", meshes[1], REFORCO, no)
	return no


func _criar_antebraco(nome: String, lado: int) -> MeshInstance3D:
	var braco := _malha(nome, _malhas_antebraco[lado], PELE, self)
	_malha("Manga", _malhas_manga[lado], MANGA, braco)
	_malha("BarraDaManga", _malhas_barra[lado], BARRA, braco)
	return braco


static func _preparar_malhas() -> void:
	if _malha_punho:
		return
	var eixo_manga := Basis(Vector3.RIGHT, -PI * 0.5)
	_malha_punho = _unir_aneis([
		_anel(Vector3(0, 0, -0.027), Vector2(0.044, 0.035), eixo_manga),
		_anel(Vector3(0, 0, -0.020), Vector2(0.048, 0.037), eixo_manga),
		_anel(Vector3(0, 0, 0.001), Vector2(0.043, 0.035), eixo_manga),
		_anel(Vector3(0, 0, 0.007), Vector2(0.039, 0.031), eixo_manga),
	], Vector3.UP)
	for lado: int in [-1, 1]:
		_malhas_antebraco[lado] = _antebraco(lado, eixo_manga)
		_malhas_manga[lado] = _manga(lado, eixo_manga)
		_malhas_barra[lado] = _barra_da_manga(lado, eixo_manga)
		var luva := SurfaceTool.new()
		var reforcos := SurfaceTool.new()
		luva.begin(Mesh.PRIMITIVE_TRIANGLES)
		reforcos.begin(Mesh.PRIMITIVE_TRIANGLES)
		luva.append_from(_palma(lado), 0, Transform3D.IDENTITY)

		# Polegar com duas facetas largas e dedos em camadas na parte visível da luva.
		_parte(luva, Vector3(0.041, 0.033, 0.053),
			Vector3(-lado * 0.026, 0.022, 0.031), Vector3(-0.16, lado * 0.28, -lado * 0.33))
		_parte(luva, Vector3(0.035, 0.030, 0.040),
			Vector3(-lado * 0.041, 0.016, 0.009), Vector3(0.28, lado * 0.34, -lado * 0.20))
		# Os reforços são mais curtos que os dedos e deixam os vincos aparecendo entre eles.
		for i in 4:
			var altura := 0.019 - i * 0.021
			_parte(reforcos, Vector3(0.065 - i * 0.007, 0.016, 0.027),
				Vector3(lado * (0.001 + i * 0.002), altura, -0.039 + i * 0.003),
				Vector3(-0.14, lado * (0.16 + i * 0.045), -lado * 0.07))
			_parte(luva, Vector3(0.027 - i * 0.002, 0.017, 0.023),
				Vector3(-lado * (0.041 - i * 0.003), altura, -0.030 + i * 0.004),
				Vector3(-0.09, lado * 0.42, -lado * 0.10))

		# A aba do fecho cruza o dorso perto do punho.
		_parte(reforcos, Vector3(0.010, 0.049, 0.031),
			Vector3(lado * 0.072, -0.014, 0.038), Vector3(-0.27, -lado * 0.13, lado * 0.10))
		_malhas_mao[lado] = [luva.commit(), reforcos.commit()]


static func _antebraco(lado: int, eixo: Basis) -> ArrayMesh:
	# Do cotovelo ao pulso, a barriga do antebraço curva para fora.
	# As seções achatadas fazem o dorso e a lateral lerem como planos diferentes.
	return _unir_aneis([
		_anel(Vector3(-lado * 0.004, 0.020, -0.50), Vector2(0.078, 0.055), eixo),
		_anel(Vector3(lado * 0.012, 0.010, -0.32), Vector2(0.092, 0.065), eixo),
		_anel(Vector3(lado * 0.026, -0.002, -0.12), Vector2(0.099, 0.065), eixo),
		_anel(Vector3(lado * 0.026, -0.016, 0.09), Vector2(0.087, 0.058), eixo),
		_anel(Vector3(lado * 0.018, -0.016, 0.26), Vector2(0.069, 0.048), eixo),
		_anel(Vector3(lado * 0.007, -0.008, 0.40), Vector2(0.049, 0.037), eixo),
		_anel(Vector3(0, 0, 0.50), Vector2(0.039, 0.030), eixo),
	], Vector3.UP)


static func _manga(lado: int, eixo: Basis) -> ArrayMesh:
	# A folga e as mudanças de direção são próprias do tecido, por fora do braço.
	return _unir_aneis([
		_anel(Vector3(-lado * 0.005, 0.021, -0.51), Vector2(0.090, 0.068), eixo),
		_anel(Vector3(lado * 0.014, 0.015, -0.32), Vector2(0.113, 0.082), eixo, lado * 0.025),
		_anel(Vector3(lado * 0.033, -0.007, -0.13), Vector2(0.117, 0.082), eixo, -lado * 0.025),
		_anel(Vector3(lado * 0.032, -0.019, 0.07), Vector2(0.095, 0.067), eixo, lado * 0.012),
		_anel(Vector3(lado * 0.027, -0.022, 0.19), Vector2(0.091, 0.066), eixo, -lado * 0.025),
		_anel(Vector3(lado * 0.027, -0.025, 0.24), Vector2(0.083, 0.058), eixo, -lado * 0.018),
		_anel(Vector3(lado * 0.017, -0.016, 0.32), Vector2(0.075, 0.053), eixo, lado * 0.022),
		_anel(Vector3(lado * 0.009, -0.009, 0.38), Vector2(0.058, 0.045), eixo, lado * 0.012),
	], Vector3.UP, false, TONS_MANGA)


static func _barra_da_manga(lado: int, eixo: Basis) -> ArrayMesh:
	# A borda dobra para dentro, deixando o pulso aparente antes da luva.
	return _unir_aneis([
		_anel(Vector3(lado * 0.009, -0.009, 0.38), Vector2(0.058, 0.045), eixo, lado * 0.012),
		_anel(Vector3(lado * 0.007, -0.008, 0.39), Vector2(0.060, 0.047), eixo, lado * 0.012),
		_anel(Vector3(lado * 0.004, -0.005, 0.423), Vector2(0.054, 0.042), eixo, lado * 0.012),
		_anel(Vector3(lado * 0.004, -0.005, 0.432), Vector2(0.046, 0.035), eixo, lado * 0.012),
	], Vector3.UP, false)


static func _palma(lado: int) -> ArrayMesh:
	return _unir_aneis([
		_anel(Vector3(lado * 0.019, 0.002, -0.041), Vector2(0.048, 0.043)),
		_anel(Vector3(lado * 0.025, -0.008, -0.018), Vector2(0.056, 0.054)),
		_anel(Vector3(lado * 0.031, -0.015, 0.036), Vector2(0.051, 0.046)),
		_anel(Vector3(lado * 0.036, -0.034, 0.070), Vector2(0.033, 0.034)),
	], Vector3.BACK)


static func _palma_aberta() -> ArrayMesh:
	if _malha_aberta:
		return _malha_aberta
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palma := _palma(1)
	st.append_from(palma, 0, Transform3D(Basis.from_scale(Vector3(1.0, 0.54, 1.0)), Vector3.ZERO))
	for i in 4:
		var comprimento := [0.059, 0.071, 0.065, 0.051][i] as float
		_parte(st, Vector3(0.025, 0.022, comprimento), Vector3(-0.018 + i * 0.026, 0.006,
			-0.030 - comprimento * 0.40), Vector3(-0.14, (1.5 - i) * 0.12, 0.0))
	_parte(st, Vector3(0.030, 0.027, 0.058), Vector3(-0.031, 0.004, 0.012), Vector3(0.0, 0.76, 0.12))
	_malha_aberta = st.commit()
	return _malha_aberta


static func _unir_aneis(secoes: Array[PackedVector3Array], eixo: Vector3, fechar: bool = true,
		tons: Array[float] = []) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := ANEL_PALMA.size()
	for s in range(secoes.size() - 1):
		var a: PackedVector3Array = secoes[s]
		var b: PackedVector3Array = secoes[s + 1]
		for i in lados:
			# Cor por face separa os painéis do tecido sem somar superfícies à malha.
			if not tons.is_empty():
				var tom := tons[i]
				st.set_color(Color(tom, tom, tom))
			var j := (i + 1) % lados
			var n := (a[j] - a[i]).cross(b[i] - a[i]).normalized()
			Catalogo._tri(st, a[i], a[j], b[j], n, n, n)
			Catalogo._tri(st, a[i], b[j], b[i], n, n, n)
	if fechar:
		if not tons.is_empty():
			st.set_color(Color.WHITE)
		var primeiro: PackedVector3Array = secoes.front()
		var ultimo: PackedVector3Array = secoes.back()
		for i in range(1, lados - 1):
			Catalogo._tri(st, primeiro[0], primeiro[i], primeiro[i + 1], -eixo, -eixo, -eixo)
			Catalogo._tri(st, ultimo[0], ultimo[i], ultimo[i + 1], eixo, eixo, eixo)
	st.index()
	return st.commit()


static func _anel(centro: Vector3, raio: Vector2, orientacao: Basis = Basis.IDENTITY, inclinacao: float = 0.0) -> PackedVector3Array:
	var vertices := PackedVector3Array()
	for p: Vector2 in ANEL_PALMA:
		vertices.append(orientacao * (centro + Vector3(p.x * raio.x, p.y * raio.y, inclinacao * p.x)))
	return vertices


static func _parte(lote: SurfaceTool, tamanho: Vector3, posicao: Vector3, giro: Vector3) -> void:
	lote.append_from(Catalogo._malha_perfil(tamanho), 0, Transform3D(Basis.from_euler(giro), posicao))


func _malha(nome: String, mesh: Mesh, cor: Color, pai: Node3D) -> MeshInstance3D:
	if not _materiais.has(cor):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cor
		mat.vertex_color_use_as_albedo = (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR) != 0
		mat.roughness = 0.94
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		mat.emission_enabled = true
		mat.emission = cor
		mat.emission_energy_multiplier = 0.25
		_materiais[cor] = mat
	var no := MeshInstance3D.new()
	no.name = nome
	no.mesh = mesh
	no.material_override = _materiais[cor]
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
	return no
