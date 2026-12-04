class_name LuzAssada
extends Node
## Luz assada por vértice, do jeito dos jogos antigos (PS1, Half-Life, Quake 3 nos modelos):
## nenhuma luz de verdade na cena. Cada vértice de cada peça ganha uma cor de luz calculada uma vez:
##   - ambiente: mais claro para quem olha para cima, mais escuro para quem olha para baixo;
##   - cantos escuros: perto de parede, embaixo de mesa e balcão o vértice escurece (oclusão);
##   - luminárias: cada uma ilumina os vértices no alcance, virados para ela, se nada sólido estiver
##     no meio (sombra de paredes, mesas, balcões);
##   - céu: o que não tem nada em cima ganha a luz azulada de fora.
## O shader (catalogo.gd) só multiplica a cor da peça pela luz do vértice, e a placa de vídeo
## mistura de um vértice para o outro: gradiente liso, sem "escadinha" e sem custo por pixel.
## As caixas grandes têm cortes a cada 0,75 m (Catalogo.subdividir) para a luz ter onde desenhar.
## Roda numa thread separada e só depois que o mapa para de mudar por um instante: o jogo não trava.

const CELULA := 0.25
## As camadas da grade começam no topo do piso (5 cm acima do andar): o piso não "come" a sala.
const BASE_Y := 0.05
const MAX_CELULAS := 3_000_000
const ESPERA := 0.4  # segundos sem mudar o mapa antes de recalcular
const PASSO := 0.25  # metros entre os testes do raio de sombra
const SAIDA_LUZ := 0.35  # o raio ignora o que está colado na luminária (laje, a própria peça)
const SAIDA_VERTICE := 0.3  # e o que está colado no vértice (a própria peça)
## Peças menores que isto (maior lado, em metros) não fazem sombra de luminária.
const MIN_BLOQUEIO := 1.0
const SEM_BLOQUEIO := ["spawn_jogador", "ponto_nascimento", "marcador_zona"]

var construtor: Construtor
## Luz de todo lado (0,1 a 1). Vem do painel ("Luz do ambiente").
var ambiente := 0.42
## Cores do ambiente: de cima (teto claro, um pouco frio) e de baixo (chão, mais quente e escuro).
var ambiente_cima := Color(0.86, 0.86, 0.87)
## O teto (face virada para baixo) recebe a luz que volta do chão: bem claro, para o painel aceso
## se destacar sem o teto ficar cinza.
var ambiente_baixo := Color(0.88, 0.88, 0.89)
## Paredes (faces em pé): um pouco menos, para dar volume entre chão, parede e teto.
var ambiente_lado := Color(0.78, 0.78, 0.79)
var ceu := Color(0.16, 0.18, 0.24)
## Força das luminárias.
var forca := 0.5
## Quanto os cantos escurecem (0 = nada, 1 = preto).
var oclusao := 0.45
## O alcance das luminárias no cálculo é maior que o da luz clássica: a poça de luz chega no chão
## mesmo com teto alto, e a borda dela some devagar.
var alcance_extra := 1.4
## Spot de trilho: luz concentrada que lava a parede; mais fraco que o painel, senão a parede
## com grafite satura e o desenho perde contraste.
## Parede em pé: luz direta até aqui entra inteira; o excesso entra multiplicado por RASPAO_EXCESSO.
const RASPAO_PAREDE := 0.4
const RASPAO_EXCESSO := 0.35
## Altura comum de luminária até o chão (m). Mais alta que isso, a luminária ganha força.
const ALTURA_NORMAL := 2.75
## Quanto da cor quente da luminária fica (o resto vira branco): chão branco não vira bege.
var tom_luz := 0.4
## Cor das luminárias no clima escolhido (alfa 0 = a cor de cada luminária).
var cor_luz := Color(1, 1, 1, 0)
## Força dos spots de trilho.
var forca_spot := 0.25
## Daqui para cima a luz satura devagar até TETO_LUZ (branco não estoura chapado).
const JOELHO := 1.0
const TETO_LUZ := 1.4
## Parede (face em pé) satura antes: parede clara com várias luminárias perto não lava (o grafite
## branco continua se destacando). Em sala de teto alto o limite sobe junto com a força das luminárias.
const JOELHO_PAREDE := 0.9
const TETO_PAREDE := 1.04
## Último cálculo: quanto tempo levou (ms), quantas luminárias e quantos vértices.
## Climas prontos: "dia" (claro e neutro, o padrão) e "noite" (ambiente roxo escuro, luminárias
## âmbar com poça de luz marcada). Só mudam números: o custo é o mesmo.
const CLIMAS := {
	"dia": {"cima": Color(0.86, 0.86, 0.87), "baixo": Color(0.88, 0.88, 0.89), "lado": Color(0.78, 0.78, 0.79),
		"ceu": Color(0.16, 0.18, 0.24), "forca": 0.5, "alcance": 1.4, "tom": 0.4, "cor": Color(1, 1, 1, 0), "spot": 0.25},
	"noite": {"cima": Color(0.30, 0.24, 0.38), "baixo": Color(0.30, 0.25, 0.30), "lado": Color(0.42, 0.34, 0.50),
		"ceu": Color(0.10, 0.08, 0.20), "forca": 0.75, "alcance": 0.6, "tom": 1.0, "cor": Color(1.0, 0.70, 0.38), "spot": 1.0},
}
var clima := "dia"


## Troca o clima (cores do ambiente e das luminárias) e recalcula.
func definir_clima(nome: String) -> void:
	if not CLIMAS.has(nome):
		nome = "dia"
	clima = nome
	var c: Dictionary = CLIMAS[nome]
	ambiente_cima = c["cima"]
	ambiente_baixo = c["baixo"]
	ambiente_lado = c["lado"]
	ceu = c["ceu"]
	forca = c["forca"]
	alcance_extra = c["alcance"]
	tom_luz = c["tom"]
	cor_luz = c["cor"]
	forca_spot = c["spot"]
	recalcular()


var ultimo_ms := 0
var ultimo_luzes := 0
var ultimo_vertices := 0

var _versao := -1
var _espera := -1.0
var _thread: Thread
var _cancelar := false
var _inicio := 0
var _lotes := -1


func _ready() -> void:
	Catalogo.registrar_globais_luz()


func _exit_tree() -> void:
	_parar_thread()


func _process(delta: float) -> void:
	if construtor == null or not Catalogo.luz_assada:
		return
	# juntar as malhas (modo de teste) troca as malhas sem mudar a versão do mapa
	if construtor.versao != _versao or construtor.qtd_lotes() != _lotes:
		_versao = construtor.versao
		_lotes = construtor.qtd_lotes()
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


## Recalcula já (sem esperar), por exemplo ao abrir um mapa ou mudar a luz do ambiente.
func recalcular() -> void:
	_versao = -1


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


## Quem recebe luz: as malhas das peças (ou os lotes, quando juntas) e o que estiver no grupo "luz_vertice".
func _alvos() -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	var candidatos: Array = []
	for no in construtor._nos:
		if is_instance_valid(no):
			candidatos.append_array(no.find_children("*", "MeshInstance3D", true, false))
	var lotes := construtor.get_node_or_null("Lotes")
	if lotes:
		candidatos.append_array(lotes.get_children())
	candidatos.append_array(get_tree().get_nodes_in_group("luz_vertice"))
	for c in candidatos:
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null or mi.has_meta("agrupada") or not mi.is_inside_tree():
			continue
		if Catalogo.shader_com_luz(mi.material_override):
			lista.append(mi)
	return lista


## Junta (na thread principal) as caixas sólidas, as luminárias e os vértices de todas as peças.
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
			# só o que é grande faz sombra de luminária: banqueta, monitor, teclado ficam com a
			# sombra de contato (sombras.gd). Sombra pequena por vértice vira borrão no chão.
			if not (mi.mesh is BoxMesh or mi.has_meta("bloqueia_luz")):
				continue
			var caixa: AABB = mi.global_transform * mi.get_aabb()
			if maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z)) < MIN_BLOQUEIO:
				continue
			caixas.append_array([caixa.position.x, caixa.position.y, caixa.position.z, caixa.end.x, caixa.end.y, caixa.end.z])
			menor = menor.min(caixa.position)
			maior = maior.max(caixa.end)
	for l in luzes:
		menor = menor.min(l["pos"])
		maior = maior.max(l["pos"])
	# vértices de quem recebe luz (cópias: a thread não mexe nas malhas)
	var alvos := _alvos()
	var malhas: Array = []
	var vertices := 0
	for mi in alvos:
		var sup: Array = []
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			sup.append(arr)
			vertices += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		malhas.append({"mi": mi, "malha": mi.mesh, "xf": mi.global_transform, "sup": sup,
			"caixa": mi.global_transform * mi.get_aabb()})
	if malhas.is_empty():
		return {}
	if caixas.is_empty():
		menor = Vector3.ZERO
		maior = Vector3.ONE
	var c := CELULA
	var ox := floorf(menor.x / c) * c - 2.0 * c
	var oz := floorf(menor.z / c) * c - 2.0 * c
	var oy := BASE_Y + floorf((menor.y - BASE_Y) / c) * c - c
	var nx := int(ceil((maior.x - ox) / c)) + 2
	var nz := int(ceil((maior.z - oz) / c)) + 2
	var ny := int(ceil((maior.y - oy) / c)) + 2
	if nx * ny * nz > MAX_CELULAS:
		c *= pow(float(nx * ny * nz) / MAX_CELULAS, 1.0 / 3.0)
		ox = floorf(menor.x / c) * c - 2.0 * c
		oz = floorf(menor.z / c) * c - 2.0 * c
		nx = int(ceil((maior.x - ox) / c)) + 2
		nz = int(ceil((maior.z - oz) / c)) + 2
		ny = int(ceil((maior.y - oy) / c)) + 2
	return {"caixas": caixas, "luzes": luzes, "c": c, "o": Vector3(ox, oy, oz), "n": Vector3i(nx, ny, nz),
		"malhas": malhas, "vertices": vertices, "ambiente": ambiente}


static func _transparente(m: Material) -> bool:
	if m is ShaderMaterial:
		var cor: Variant = (m as ShaderMaterial).get_shader_parameter("cor")
		return cor is Color and (cor as Color).a < 0.99
	if m is StandardMaterial3D:
		return (m as StandardMaterial3D).albedo_color.a < 0.99
	return false


# ---------------------------------------------------------------- thread
var _solido := PackedByteArray()
var _o := Vector3.ZERO
var _n := Vector3i.ZERO
var _c := CELULA
var _esc_amb := 1.0


## Luminárias do último cálculo (com o reforço de teto alto), para amostrar a luz num ponto.
var _luzes_amostra: Array = []


## Luz num ponto do mapa, para o que se mexe (mão e arma do jogador), como o "light grid" dos jogos
## antigos: {"ambiente": Color, "direta": Color, "dir": direção de onde a luz vem}.
## Só lê a grade quando a thread não está mexendo nela; senão devolve {}.
func amostrar(p: Vector3) -> Dictionary:
	if assando() or _solido.is_empty():
		return {}
	var amb := (ambiente_cima.lerp(ambiente_lado, 0.5)) * _esc_amb
	var q := p
	var aberto := true
	while q.y < _o.y + _n.y * _c:
		if _cheio(q):
			aberto = false
			break
		q.y += _c
	if aberto:
		amb += ceu * 0.5
	var direta := Color(0, 0, 0)
	var dir := Vector3.ZERO
	for l in _luzes_amostra:
		var lp: Vector3 = l["pos"]
		var dv := lp - p
		var d2 := dv.length_squared()
		var r: float = float(l["alcance"]) * alcance_extra
		if d2 > r * r or d2 < 0.0001:
			continue
		var ldir := dv / sqrt(d2)
		var att := (1.0 - d2 / (r * r)) * float(l["energia"]) * forca
		var ca := -ldir.dot(l["dir"])
		if l["tipo"] in ["spot", "tela"]:
			var cc := cos(deg_to_rad(float(l["angulo"])))
			att *= clampf((ca - cc + 0.1) / 0.2, 0.0, 1.0)
			att *= forca_spot if l["tipo"] == "spot" else 1.0
		else:
			att *= 0.4 + 0.6 * maxf(ca, 0.0)
		if att < 0.01 or _bloqueado(p, lp - ldir * SAIDA_LUZ):
			continue
		var lc: Color = l["cor"] if l["tipo"] == "tela" else Color.WHITE.lerp(cor_luz if cor_luz.a > 0.0 else l["cor"], tom_luz)
		direta += lc * att
		dir += ldir * att
	return {"ambiente": amb, "direta": direta, "dir": dir.normalized() if dir.length() > 0.001 else Vector3.UP}


func _cheio(p: Vector3) -> bool:
	var ix := int(floorf((p.x - _o.x) / _c))
	var iy := int(floorf((p.y - _o.y) / _c))
	var iz := int(floorf((p.z - _o.z) / _c))
	if ix < 0 or iy < 0 or iz < 0 or ix >= _n.x or iy >= _n.y or iz >= _n.z:
		return false
	return _solido[(iy * _n.z + iz) * _n.x + ix] != 0


## Anda de a até b (em passos de PASSO) e diz se bateu em algo sólido.
func _bloqueado(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	var dist := d.length()
	if dist < 0.001:
		return false
	var passos := int(dist / PASSO) + 1
	var dp := d / passos
	var p := a + dp * 0.5
	for _k in passos:
		if _cheio(p):
			return true
		p += dp
	return false


## Roda na thread. Devolve {cores, ...} ou {} se foi cancelado.
func _assar(d: Dictionary) -> Dictionary:
	_c = d["c"]
	_o = d["o"]
	_n = d["n"]
	var c := _c
	var nx := _n.x
	var ny := _n.y
	var nz := _n.z
	_solido = PackedByteArray()
	_solido.resize(nx * ny * nz)
	var cx: PackedFloat32Array = d["caixas"]
	for k in range(0, cx.size(), 6):
		var a := _faixa(cx[k], cx[k + 3], _o.x, c, nx)
		var b := _faixa(cx[k + 2], cx[k + 5], _o.z, c, nz)
		var e := _faixa(cx[k + 1], cx[k + 4], _o.y, c, ny)
		for y in range(e.x, e.y + 1):
			for z in range(b.x, b.y + 1):
				var base := (y * nz + z) * nx
				for x in range(a.x, a.y + 1):
					_solido[base + x] = 1
	var luzes: Array = d["luzes"]
	# luminária em teto alto (recepção, pé-direito duplo) fica mais forte e alcança mais longe,
	# como um projetista faria: a sala alta não fica mais escura que a baixa
	for l in luzes:
		var lp: Vector3 = l["pos"]
		# altura até o chão: a menor de 5 medidas em volta (um buraco de escada logo embaixo não
		# conta como "teto alto")
		var h := 8.0
		for desvio in [Vector3.ZERO, Vector3(0.75, 0, 0), Vector3(-0.75, 0, 0), Vector3(0, 0, 0.75), Vector3(0, 0, -0.75)]:
			var hi := 0.0
			var q: Vector3 = lp + desvio + Vector3.DOWN * SAIDA_LUZ
			while hi < h and not _cheio(q):
				q.y -= _c
				hi += _c
			h = minf(h, hi)
		var k := clampf((h + SAIDA_LUZ) / ALTURA_NORMAL, 1.0, 1.6)
		l["alcance"] = float(l["alcance"]) * k
		l["energia"] = float(l["energia"]) * k
		l["k"] = k
	var esc_amb: float = float(d["ambiente"]) / 0.42
	var amb_cima := ambiente_cima * esc_amb
	var amb_baixo := ambiente_baixo * esc_amb
	_esc_amb = esc_amb
	var topo := _o.y + ny * c
	var resultado: Array = []
	for m in d["malhas"]:
		if _cancelar:
			return {}
		var xf: Transform3D = m["xf"]
		var nb := xf.basis.inverse().transposed()
		var caixa: AABB = m["caixa"]
		# só as luminárias que alcançam esta malha
		var perto: Array = []
		for l in luzes:
			var r: float = float(l["alcance"]) * alcance_extra
			var q: Vector3 = (l["pos"] as Vector3).clamp(caixa.position, caixa.end)
			if q.distance_squared_to(l["pos"]) < r * r:
				perto.append(l)
		var cores_sup: Array = []
		for arr in m["sup"]:
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var cores := PackedColorArray()
			cores.resize(vs.size())
			for i in vs.size():
				var p := xf * vs[i]
				var n := Vector3.UP
				if i < ns.size():
					n = (nb * ns[i]).normalized()
				var col := _luz_vertice(p, n, perto, amb_cima, amb_baixo, topo)
				# rgb: luz pela metade (cabe até 2x). alfa: o quanto o canto escurece, pela metade
				# (sempre abaixo de 0,5, que é o sinal de "já assado" para o shader)
				cores[i] = Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, (1.0 - col.a) * 0.5)
			cores_sup.append(cores)
		resultado.append(cores_sup)
	return {"cores": resultado, "malhas": d["malhas"], "luzes": luzes.size(), "vertices": d["vertices"],
		"lista_luzes": luzes}


func _luz_vertice(p: Vector3, n: Vector3, luzes: Array, amb_cima: Color, amb_baixo: Color, topo: float) -> Color:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1)
	# ponto de onde o vértice "olha" o mundo: na frente da face. Vértice enterrado em outra peça
	# (canto de parede com parede, pé de mesa no chão) procura um ponto livre ali perto, senão vira
	# uma mancha escura que a mistura entre vértices espalha pela face.
	var fora := p + n * SAIDA_VERTICE
	var enterrado := _cheio(fora)
	if enterrado:
		for desvio in [n * 0.55, n * 0.3 + t1 * 0.35, n * 0.3 - t1 * 0.35, n * 0.3 + t2 * 0.35, n * 0.3 - t2 * 0.35, n * 0.8]:
			if not _cheio(p + desvio):
				fora = p + desvio
				enterrado = false
				break
	# --- cantos escuros: pontinhos em volta, na frente da face; quantos caem dentro de algo sólido
	var cheios := 0.0
	for amostra in [n * 0.4 + t1 * 0.35, n * 0.4 - t1 * 0.35, n * 0.4 + t2 * 0.35, n * 0.4 - t2 * 0.35]:
		if _cheio(p + amostra):
			cheios += 1.0
	# o que está na frente da face, até 1,2 m (embaixo da mesa, do balcão)
	var tampa := 0.0
	var k := 0.4
	while k < 1.2:
		if _cheio(fora + n * (k - SAIDA_VERTICE)):
			tampa = 1.0 - (k - 0.4) / 0.8
			break
		k += 0.2
	var ao := 1.0 - oclusao * clampf(cheios / 4.0 * 0.6 + tampa * 0.7, 0.0, 1.0)
	if enterrado:
		ao = 1.0 - oclusao
	# --- ambiente: chão, paredes e teto, cada um com a sua claridade
	var lado := ambiente_lado * _esc_amb
	var col := lado.lerp(amb_cima, n.y) if n.y >= 0.0 else lado.lerp(amb_baixo, -n.y)
	# --- céu: nada em cima até o topo do mapa
	if n.y > -0.5:
		var aberto := true
		var q := fora
		while q.y < topo:
			if _cheio(q):
				aberto = false
				break
			q.y += _c
		if aberto:
			col += ceu * (0.5 + 0.5 * n.y)
	# --- luminárias
	# média do "teto alto" das luminárias que chegam aqui, pesada pela luz de cada uma:
	# parede de sala alta pode ficar mais clara
	var soma_k := 0.0
	var soma_luz := 0.0
	var direta := Color(0, 0, 0, 0)
	for l in luzes:
		var lp: Vector3 = l["pos"]
		var dv := lp - p
		var d2 := dv.length_squared()
		var r: float = float(l["alcance"]) * alcance_extra
		if d2 > r * r or d2 < 0.0001:
			continue
		var dist := sqrt(d2)
		var ldir := dv / dist
		var ndl := n.dot(ldir)
		# "embrulha" um pouco: a luz passa da borda da face sem cortar seco
		var lamb := clampf((ndl + 0.3) / 1.3, 0.0, 1.0)
		if lamb <= 0.0:
			continue
		# queda suave (sem elevar ao quadrado): a poça ainda chega no chão de sala de teto alto
		var f := 1.0 - d2 / (r * r)
		var att := f * lamb
		var dir: Vector3 = l["dir"]
		var ca := -ldir.dot(dir)
		var spot: bool = l["tipo"] == "spot"
		if spot:
			var cc := cos(deg_to_rad(float(l["angulo"])))
			att *= clampf((ca - cc + 0.1) / 0.2, 0.0, 1.0)
			att *= forca_spot
		else:
			# painel de teto: joga mais luz para baixo que para os lados, e nada para cima (o teto
			# em volta da luminária fica na sombra dela: assim o painel aceso se destaca)
			att *= (0.4 + 0.6 * maxf(ca, 0.0)) * clampf((lp.y - p.y) / 0.4, 0.0, 1.0)
		att *= float(l["energia"]) * forca
		if att < 0.004:
			continue
		# sombra macia: a luminária é uma placa, testa os cantos dela (spot: 1 raio)
		var vis := 0.0
		var saida := lp - ldir * SAIDA_LUZ
		if spot:
			vis = 0.0 if _bloqueado(fora, saida) else 1.0
		else:
			# 2 cantos opostos da placa: meia-sombra na borda pela metade do custo de 4 raios
			for canto in [Vector3(0.25, 0, 0.25), Vector3(-0.25, 0, -0.25)]:
				if not _bloqueado(fora, saida + canto):
					vis += 0.5
		if vis <= 0.0:
			continue
		var lc: Color = Color.WHITE.lerp(cor_luz if cor_luz.a > 0.0 else l["cor"], tom_luz)
		direta += lc * (att * vis)
		var parte := att * vis
		soma_k += float(l.get("k", 1.0)) * parte
		soma_luz += parte
	# parede em pé: a luz de raspão de UMA luminária entra inteira (coluna, mureta e frente de mesa
	# ficam brancas); o que passa de RASPAO_PAREDE (várias luminárias somadas, como no mural) entra
	# pela metade, e o desenho branco continua se destacando do tijolo
	if absf(n.y) < 0.5:
		var dm := maxf(direta.r, maxf(direta.g, direta.b))
		if dm > RASPAO_PAREDE:
			direta = direta * ((RASPAO_PAREDE + (dm - RASPAO_PAREDE) * RASPAO_EXCESSO) / dm)
	col += direta
	# satura devagar pelo brilho (não por canal, que muda a cor): várias luminárias não estouram
	var m := maxf(col.r, maxf(col.g, col.b))
	var em_pe := absf(n.y) < 0.5
	var k_sala := soma_k / soma_luz if soma_luz > 0.001 else 1.0
	var joelho := JOELHO_PAREDE * k_sala if em_pe else JOELHO
	var teto := TETO_PAREDE * k_sala if em_pe else TETO_LUZ
	if m > joelho:
		var nm := joelho + (teto - joelho) * (1.0 - exp(-(m - joelho) / (teto - joelho)))
		col = col * (nm / m)
	# o canto escuro vai à parte (no alfa): o shader escurece depois do ombro, então o contato
	# aparece até no chão mais iluminado
	col.a = ao
	return col


## Índices das células que a caixa ocupa num eixo: as células cujo centro está dentro da caixa;
## caixa fina (menor que a célula) ocupa só a célula do seu centro.
static func _faixa(mn: float, mx: float, o: float, c: float, n: int) -> Vector2i:
	var a := ceili((mn - o) / c - 0.5)
	var b := floori((mx - o) / c - 0.5)
	if a > b:
		a = floori(((mn + mx) * 0.5 - o) / c)
		b = a
	return Vector2i(clampi(a, 0, n - 1), clampi(b, 0, n - 1))


func _aplicar(r: Dictionary) -> void:
	var malhas: Array = r["malhas"]
	var cores: Array = r["cores"]
	for i in malhas.size():
		var m: Dictionary = malhas[i]
		var mi: MeshInstance3D = m["mi"] if is_instance_valid(m["mi"]) else null
		# a peça mudou enquanto a thread calculava: fica para o próximo cálculo
		if mi == null or mi.mesh != m["malha"]:
			continue
		var nova := ArrayMesh.new()
		var sup: Array = m["sup"]
		for s in sup.size():
			var arr: Array = sup[s]
			arr[Mesh.ARRAY_COLOR] = cores[i][s]
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if mi.mesh is BoxMesh:
			mi.set_meta("bloqueia_luz", true)  # continua fazendo sombra depois de virar ArrayMesh
		mi.mesh = nova
	_luzes_amostra = r.get("lista_luzes", [])
	ultimo_ms = Time.get_ticks_msec() - _inicio
	ultimo_luzes = r["luzes"]
	ultimo_vertices = r["vertices"]
