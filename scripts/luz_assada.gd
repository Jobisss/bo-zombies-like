class_name LuzAssada
extends Node
## Luz assada: nenhuma luz de verdade na cena. A luz das luminárias é calculada uma vez numa grade 3D
## do mapa (células de 25 cm na horizontal e 50 cm na altura) e guardada numa textura 3D pequena.
## As peças (shader da luz assada em catalogo.gd) leem essa textura: 1 leitura por pixel, custo fixo,
## não importa quantas luminárias o mapa tem.
##
## O cálculo:
##   - cada peça vira caixas sólidas na grade (vidro, luminárias e marcadores não bloqueiam);
##   - para cada luminária, cada célula no alcance recebe luz se um raio da luminária até ela não bater
##     em nada sólido: sombras duras de paredes, mesas, balcões, sem nenhuma sombra de verdade;
##   - colunas sem nada em cima recebem a luz do céu (área aberta).
## Roda numa thread separada e só depois que o mapa para de mudar por um instante: o jogo não trava.
## O shader transforma a luz em faixas duras (estilo desenho); "faixas = 0" deixa suave.

const CELULA := 0.25
const CELULA_Y := 0.5
## As camadas da grade começam no topo do piso (5 cm): o piso não "come" a camada de baixo da sala.
const BASE_Y := 0.05
const MAX_CELULAS := 2_000_000
const ESPERA := 0.4  # segundos sem mudar o mapa antes de recalcular
const PASSO := 0.3  # metros entre os testes do raio de sombra
const SAIDA := 0.45  # o raio ignora o que está colado na luminária (laje, a própria peça)
const FORCA := 0.5
## Luz guardada na textura dividida por isto (a textura vai de 0 a 1).
const ESCALA := 2.0
const SEM_BLOQUEIO := ["spawn_jogador", "ponto_nascimento", "marcador_zona"]

var construtor: Construtor
var faixas := 3
var ambiente := Color(0.42, 0.42, 0.46)
var ceu := Color(0.16, 0.18, 0.26)
## Quanto a luz das luminárias clareia no máximo (a soma de várias satura até isso).
var forca := 0.72
## Último cálculo: quanto tempo levou (ms) e quantas luminárias.
var ultimo_ms := 0
var ultimo_luzes := 0

var _versao := -1
var _espera := -1.0
var _thread: Thread
var _cancelar := false
var _inicio := 0
var _volume: ImageTexture3D


func _ready() -> void:
	Catalogo.registrar_globais_luz()
	aplicar_parametros()


func _exit_tree() -> void:
	_parar_thread()


func _process(delta: float) -> void:
	if construtor == null or not Catalogo.luz_assada:
		return
	if construtor.versao != _versao:
		_versao = construtor.versao
		_espera = ESPERA
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0:
			_comecar()
	if _thread and _thread.is_started() and not _thread.is_alive():
		var r: Variant = _thread.wait_to_finish()
		_thread = null
		if r is Dictionary and not (r as Dictionary).is_empty():
			_aplicar(r)


## Está calculando agora (para o painel mostrar "assando a luz...").
func assando() -> bool:
	return _thread != null or _espera > 0.0


## Recalcula já (sem esperar), por exemplo ao abrir um mapa.
func recalcular() -> void:
	_versao = -1


func aplicar_parametros() -> void:
	RenderingServer.global_shader_parameter_set("luz_ambiente", ambiente)
	RenderingServer.global_shader_parameter_set("luz_ceu", ceu)
	RenderingServer.global_shader_parameter_set("luz_faixas", float(faixas))
	RenderingServer.global_shader_parameter_set("luz_forca", forca)


## Espera a thread terminar sem travar: a thread olha _cancelar a cada linha da grade.
func _parar_thread() -> void:
	if _thread:
		_cancelar = true
		_thread.wait_to_finish()
		_thread = null
		_cancelar = false


func _comecar() -> void:
	_parar_thread()
	var d := _coletar()
	if d.is_empty():
		return
	_inicio = Time.get_ticks_msec()
	_thread = Thread.new()
	_thread.start(_assar.bind(d), Thread.PRIORITY_LOW)


## Junta (na thread principal) as caixas sólidas e as luminárias do mapa inteiro, todos os andares.
func _coletar() -> Dictionary:
	var caixas := PackedFloat32Array()
	var luzes: Array = []
	var menor := Vector3(INF, INF, INF)
	var maior := Vector3(-INF, -INF, -INF)
	for i in construtor._nos.size():
		var no := construtor._nos[i]
		if not is_instance_valid(no) or not no.is_inside_tree():
			continue
		var id: String = construtor.pecas[i]["id"]
		var def: Dictionary = Catalogo.pecas()[id]
		if def.has("luzes"):
			for filho in no.get_children():
				if filho is Node3D and filho.has_meta("tipo"):
					var m := filho as Node3D
					var t := m.global_transform
					luzes.append({
						"pos": t.origin, "dir": (-t.basis.z).normalized(), "tipo": String(m.get_meta("tipo", "omni")),
						"alcance": float(m.get_meta("alcance", 5.0)), "energia": float(m.get_meta("energia", 1.0)),
						"cor": m.get_meta("cor", Color.WHITE), "angulo": float(m.get_meta("angulo", 35.0)),
					})
			continue  # a própria luminária não faz sombra
		if id in SEM_BLOQUEIO or def.get("especial", "") != "":
			continue
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if mi.mesh == null or _transparente(mi.material_override):
				continue
			var caixa: AABB = mi.global_transform * mi.get_aabb()
			caixas.append_array([caixa.position.x, caixa.position.y, caixa.position.z, caixa.end.x, caixa.end.y, caixa.end.z])
			menor = menor.min(caixa.position)
			maior = maior.max(caixa.end)
	for l in luzes:
		menor = menor.min(l["pos"])
		maior = maior.max(l["pos"])
	if caixas.is_empty() and luzes.is_empty():
		return {}
	# grade alinhada: camadas começando no topo do piso, 2 células de folga em volta
	var c := CELULA
	var ox := floorf(menor.x / c) * c - 2.0 * c
	var oz := floorf(menor.z / c) * c - 2.0 * c
	var oy := BASE_Y + floorf((menor.y - BASE_Y) / CELULA_Y) * CELULA_Y - CELULA_Y
	var nx := int(ceil((maior.x - ox) / c)) + 2
	var nz := int(ceil((maior.z - oz) / c)) + 2
	var ny := int(ceil((maior.y - oy) / CELULA_Y)) + 2
	if nx * ny * nz > MAX_CELULAS:
		# mapa enorme: células maiores na horizontal
		c *= sqrt(float(nx * ny * nz) / MAX_CELULAS)
		ox = floorf(menor.x / c) * c - 2.0 * c
		oz = floorf(menor.z / c) * c - 2.0 * c
		nx = int(ceil((maior.x - ox) / c)) + 2
		nz = int(ceil((maior.z - oz) / c)) + 2
	return {"caixas": caixas, "luzes": luzes, "c": c, "o": Vector3(ox, oy, oz), "n": Vector3i(nx, ny, nz)}


static func _transparente(m: Material) -> bool:
	if m is ShaderMaterial:
		var cor: Variant = (m as ShaderMaterial).get_shader_parameter("cor")
		return cor is Color and (cor as Color).a < 0.99
	if m is StandardMaterial3D:
		return (m as StandardMaterial3D).albedo_color.a < 0.99
	return false


## Roda na thread. Devolve {imagens, origem, tamanho, luzes} ou {} se foi cancelado.
func _assar(d: Dictionary) -> Dictionary:
	var c: float = d["c"]
	var cy := CELULA_Y
	var o: Vector3 = d["o"]
	var n: Vector3i = d["n"]
	var nx := n.x
	var ny := n.y
	var nz := n.z
	var total := nx * ny * nz
	var solido := PackedByteArray()
	solido.resize(total)
	# --- caixas sólidas
	var cx: PackedFloat32Array = d["caixas"]
	for k in range(0, cx.size(), 6):
		var a := _faixa(cx[k], cx[k + 3], o.x, c, nx, true)
		var b := _faixa(cx[k + 2], cx[k + 5], o.z, c, nz, true)
		var e := _faixa(cx[k + 1], cx[k + 4], o.y, cy, ny, false)
		if a.x > a.y or b.x > b.y or e.x > e.y:
			continue
		for y in range(e.x, e.y + 1):
			for z in range(b.x, b.y + 1):
				var base := (y * nz + z) * nx
				for x in range(a.x, a.y + 1):
					solido[base + x] = 1
	# --- luminárias
	var luz := PackedFloat32Array()
	luz.resize(total * 3)
	var inv_c := 1.0 / c
	var inv_cy := 1.0 / cy
	for l in d["luzes"]:
		var p: Vector3 = l["pos"]
		var r: float = maxf(float(l["alcance"]), 0.5)
		var r2 := r * r
		var cor: Color = l["cor"]
		var en: float = float(l["energia"]) * FORCA
		var spot: bool = l["tipo"] == "spot"
		var dir: Vector3 = l["dir"]
		var cos_cone := cos(deg_to_rad(float(l["angulo"])))
		var x0 := clampi(floori((p.x - r - o.x) * inv_c), 0, nx - 1)
		var x1 := clampi(floori((p.x + r - o.x) * inv_c), 0, nx - 1)
		var z0 := clampi(floori((p.z - r - o.z) * inv_c), 0, nz - 1)
		var z1 := clampi(floori((p.z + r - o.z) * inv_c), 0, nz - 1)
		var y0 := clampi(floori((p.y - r - o.y) * inv_cy), 0, ny - 1)
		var y1 := clampi(floori((p.y + 0.3 - o.y) * inv_cy), 0, ny - 1)
		for y in range(y0, y1 + 1):
			if _cancelar:
				return {}
			var dy := o.y + (y + 0.5) * cy - p.y
			for z in range(z0, z1 + 1):
				var dz := o.z + (z + 0.5) * c - p.z
				var dyz := dy * dy + dz * dz
				if dyz > r2:
					continue
				var base := (y * nz + z) * nx
				for x in range(x0, x1 + 1):
					var dx := o.x + (x + 0.5) * c - p.x
					var d2 := dyz + dx * dx
					if d2 > r2:
						continue
					var dist := sqrt(d2)
					var att := 1.0 - d2 / r2
					if dist > 0.001:
						if spot:
							var ca := (dx * dir.x + dy * dir.y + dz * dir.z) / dist
							if ca < cos_cone - 0.04:
								continue
							att *= clampf((ca - cos_cone + 0.04) / 0.08, 0.0, 1.0)
						else:
							# painel de teto: joga mais luz para baixo que para os lados
							att *= 0.4 + 0.6 * maxf(-dy / dist, 0.0)
					att *= en
					if att < 0.01:
						continue
					# raio de sombra: da saída da luminária até meia célula antes do alvo
					var t0 := SAIDA / maxf(dist, 0.001)
					var t1 := 1.0 - 0.5 * c / maxf(dist, 0.001)
					var bloqueado := false
					if t1 > t0:
						var passos := int((t1 - t0) * dist / PASSO) + 1
						var dt := (t1 - t0) / passos
						var t := t0 + dt * 0.5
						for _k in passos:
							var ix := int((p.x + dx * t - o.x) * inv_c)
							var iy := int((p.y + dy * t - o.y) * inv_cy)
							var iz := int((p.z + dz * t - o.z) * inv_c)
							if solido[(iy * nz + iz) * nx + ix] != 0:
								bloqueado = true
								break
							t += dt
					if bloqueado:
						continue
					var i3 := (base + x) * 3
					luz[i3] += cor.r * att
					luz[i3 + 1] += cor.g * att
					luz[i3 + 2] += cor.b * att
	# --- suaviza um pouco (x, z e altura, sem atravessar o que é sólido): a borda das faixas
	# fica redonda em vez de "escadinha" de célula
	luz = _suavizar(luz, solido, nx, ny, nz, 1)
	if _cancelar:
		return {}
	luz = _suavizar(luz, solido, nx, ny, nz, nx)
	if _cancelar:
		return {}
	luz = _suavizar(luz, solido, nx, ny, nz, nx * nz)
	# --- céu: coluna aberta até lá em cima
	var ceu_col := PackedByteArray()
	ceu_col.resize(total)
	for z in nz:
		for x in nx:
			var aberto := true
			for y in range(ny - 1, -1, -1):
				var i := (y * nz + z) * nx + x
				if solido[i] != 0:
					aberto = false
				ceu_col[i] = 255 if aberto else 0
	# --- imagens (uma por camada)
	var imagens: Array[Image] = []
	for y in ny:
		if _cancelar:
			return {}
		var bytes := PackedByteArray()
		bytes.resize(nx * nz * 4)
		for z in nz:
			var base := (y * nz + z) * nx
			for x in nx:
				var i := base + x
				var j := (z * nx + x) * 4
				bytes[j] = clampi(int(luz[i * 3] / ESCALA * 255.0), 0, 255)
				bytes[j + 1] = clampi(int(luz[i * 3 + 1] / ESCALA * 255.0), 0, 255)
				bytes[j + 2] = clampi(int(luz[i * 3 + 2] / ESCALA * 255.0), 0, 255)
				bytes[j + 3] = ceu_col[i]
		imagens.append(Image.create_from_data(nx, nz, false, Image.FORMAT_RGBA8, bytes))
	return {"imagens": imagens, "origem": o, "tamanho": Vector3(nx * c, ny * cy, nz * c), "n": n,
		"luzes": (d["luzes"] as Array).size()}


## Média [1 2 1] num eixo (passo 1 = x, passo nx = z), pulando vizinhos sólidos.
func _suavizar(luz: PackedFloat32Array, solido: PackedByteArray, nx: int, ny: int, nz: int, passo: int) -> PackedFloat32Array:
	var saida := luz.duplicate()
	var limite := nx if passo == 1 else (nz if passo == nx else ny)
	for y in ny:
		if _cancelar:
			return saida
		for z in nz:
			var base := (y * nz + z) * nx
			for x in nx:
				var i := base + x
				if solido[i] != 0:
					continue
				var pos := x if passo == 1 else (z if passo == nx else y)
				var r := luz[i * 3] * 2.0
				var g := luz[i * 3 + 1] * 2.0
				var b := luz[i * 3 + 2] * 2.0
				var w := 2.0
				if pos > 0 and solido[i - passo] == 0:
					var j := (i - passo) * 3
					r += luz[j]
					g += luz[j + 1]
					b += luz[j + 2]
					w += 1.0
				if pos < limite - 1 and solido[i + passo] == 0:
					var j := (i + passo) * 3
					r += luz[j]
					g += luz[j + 1]
					b += luz[j + 2]
					w += 1.0
				saida[i * 3] = r / w
				saida[i * 3 + 1] = g / w
				saida[i * 3 + 2] = b / w
	return saida


## Índices das células que a caixa ocupa num eixo. Caixa fina (menor que a célula; na horizontal,
## menor que 2 células) ocupa as células em volta do seu centro, para parede fina não deixar a luz passar.
static func _faixa(mn: float, mx: float, o: float, c: float, n: int, horizontal: bool) -> Vector2i:
	var meio := (mn + mx) * 0.5
	var a: int
	var b: int
	if horizontal and mx - mn < 2.0 * c:
		a = floori((meio - c * 0.5 - o) / c)
		b = floori((meio + c * 0.5 - o) / c)
	elif mx - mn < c:
		a = floori((meio - o) / c)
		b = a
	else:
		# células cujo centro está dentro da caixa
		a = ceili((mn - o) / c - 0.5)
		b = floori((mx - o) / c - 0.5)
		if a > b:
			a = floori((meio - o) / c)
			b = a
	return Vector2i(clampi(a, 0, n - 1), clampi(b, 0, n - 1))


func _aplicar(r: Dictionary) -> void:
	var n: Vector3i = r["n"]
	_volume = ImageTexture3D.new()
	_volume.create(Image.FORMAT_RGBA8, n.x, n.z, n.y, false, r["imagens"])
	RenderingServer.global_shader_parameter_set("luz_volume", _volume)
	RenderingServer.global_shader_parameter_set("luz_origem", r["origem"])
	RenderingServer.global_shader_parameter_set("luz_tamanho", r["tamanho"])
	ultimo_ms = Time.get_ticks_msec() - _inicio
	ultimo_luzes = r["luzes"]
