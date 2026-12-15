class_name LugaresNpc
extends Node
## Vida dos colegas no modo de teste (barato: só mexe a posição das caixinhas que já existem,
## sem esqueleto e sem malha nova). Quem cuida é a Cenas (cenas.gd), que cria este nó.
##   - Pessoa sentada: fica no lugar dela, de frente para o monitor. Digita (antebraços e mãos
##     sobem e descem), olha em volta, balança a cabeça e às vezes gira a cadeira. Quando você
##     conversa com ela, gira a cadeira para você; no fim, volta para o monitor.
##   - Pessoa em pé com o MESMO rótulo de uma Pessoa sentada (ex.: o Coronel que te acorda na
##     intro): a sentada começa escondida. No fim da conversa em que a pessoa em pé fala, ela vai
##     andando até a cadeira e, chegando, vira a sentada.
## Longe do jogador (ou em outro andar) ninguém se mexe: nada é calculado.
## Quem tem modelo 3D (PessoaNpc) faz as mesmas coisas, mas a cabeça e as mãos mexem no shader.
## Custo: antes de juntar os lotes (preparar), as 23 caixinhas de cada sentado viram 3 grupos
## (corpo com a cadeira, cabeça, braços), cada grupo uma malha por material: ~9 desenhos por pessoa
## em vez de 23, e ninguém precisa sair dos lotes depois.

## Partes da peça npc_sentado (ordem de Catalogo._montar_cena).
const S_ANTEBRACO := [13, 14]
const S_MAO := [15, 16]
const S_CABECA := [17, 18, 19, 20, 21, 22]  # pescoço, cabeça, cabelo, olhos
const S_PIVO_CABECA := Vector3(0, 1.27, -0.05)
## Os dois braços balançam juntos em volta deste eixo (frente), um sobe e o outro desce: digitando.
const S_PIVO_BRACOS := Vector3(0, 0.8, 0.2)
## Partes da peça npc (em pé). npc_cabelo_longo tem mais 3 de cabelo no fim (15, 16, 17).
const P_PERNA := [[2, 0], [3, 1]]  # perna e sapato de cada lado
const P_BRACO := [[5, 7], [6, 8]]  # braço e mão de cada lado
const P_PIVO_QUADRIL := Vector3(0, 0.88, 0)
const P_PIVO_OMBRO := Vector3(0, 1.45, 0)
## Daqui para longe (m) não anima.
const LONGE := 18.0
const VELOCIDADE_ANDAR := 1.4

var construtor: Construtor
var jogador: Jogador
var cenas: Cenas
## Sentados: [{no, i, giro0, mis: Array[MeshInstance3D], base: Array[Transform3D], fase, estado, t,
##   digitar, cab_yaw, cab_pitch, cadeira, alvo_*, conversando, escondido, rotulo}]
var sentados: Array = []
## Em pé que vão sentar: [{no, i, alvo (o dict da Cenas), sentado (dict acima), mis, base, andando,
##   caminho: Array[Vector3], fase, espera, rotulo, y0}]
var em_pe: Array = []
## Modelos 3D que leem a luz assada do lugar: [{no, mi, mat, altura, t}]
var _pessoas: Array = []
var _rng := RandomNumberGenerator.new()


## Antes de juntar as malhas: cada sentado vira 3 grupos de malhas próprias (escondidas aqui para
## não irem para os lotes; aparecem no ligar). As partes originais somem.
static func preparar(c: Construtor) -> void:
	for i in c.pecas.size():
		if String(c.pecas[i]["id"]) != "npc_sentado" or String(c.pecas[i]["rotulo"]).strip_edges() == "":
			continue
		var no := c._nos[i]
		if no.has_meta("lugares_preparado"):
			continue
		no.set_meta("lugares_preparado", true)
		var mis: Array = []
		for f in no.get_children():
			if f is MeshInstance3D and not f.has_meta("pessoa"):
				mis.append(f)  # com modelo 3D (PessoaNpc) sobra só a cadeira
		var resto: Array = []
		for k in mis.size():
			if not (k in S_CABECA or k in S_ANTEBRACO or k in S_MAO):
				resto.append(k)
		for grupo in [["corpo", resto], ["cabeca", S_CABECA], ["bracos", S_ANTEBRACO + S_MAO]]:
			var baldes := {}  # material -> [MeshInstance3D]
			for k in grupo[1]:
				if k >= mis.size():
					continue
				var mi: MeshInstance3D = mis[k]
				if not baldes.has(mi.material_override):
					baldes[mi.material_override] = []
				baldes[mi.material_override].append(mi)
			for mat in baldes:
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				for mi in baldes[mat]:
					st.append_from((mi as MeshInstance3D).mesh, 0, (mi as MeshInstance3D).transform)
					(mi as MeshInstance3D).visible = false
				var junta := MeshInstance3D.new()
				junta.name = "Junta_%s" % grupo[0]
				junta.mesh = st.commit()
				junta.material_override = mat
				junta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				junta.set_meta("grupo_lugar", grupo[0])
				junta.set_meta("bloqueia_luz", true)
				junta.visible = false  # fora dos lotes
				no.add_child(junta)


func ligar(c: Construtor, j: Jogador, ce: Cenas) -> void:
	construtor = c
	jogador = j
	cenas = ce
	_rng.randomize()
	var por_rotulo := {}
	for a in ce.alvos:
		var pessoa := PessoaNpc.de(a["no"])
		if pessoa:
			_pessoas.append({"no": a["no"], "mi": pessoa, "mat": pessoa.material_override, "t": 0.0,
				"altura": 1.0 if String(a["tipo"]) == "npc_sentado" else 1.3})
		if String(a["tipo"]) == "npc_sentado":
			var s := _novo_sentado(a)
			sentados.append(s)
			por_rotulo[String(a["id"])] = s
	for a in ce.alvos:
		if String(a["tipo"]) in ["npc", "npc_cabelo_longo"] and por_rotulo.has(String(a["id"])):
			var s: Dictionary = por_rotulo[String(a["id"])]
			em_pe.append(_novo_em_pe(a, s))
			_mostrar_sentado(s, false)


func _partes(no: Node3D) -> Array:
	var lista: Array = []
	for f in no.get_children():
		if f is MeshInstance3D:
			lista.append(f)
	return lista


func _novo_sentado(a: Dictionary) -> Dictionary:
	var no: Node3D = a["no"]
	cenas._soltas[a["i"]] = true  # ao sair do teste a peça é refeita como era
	var cabeca: Array = []
	var bracos: Array = []
	for f in no.get_children():
		if f is MeshInstance3D and f.has_meta("grupo_lugar"):
			(f as MeshInstance3D).visible = true
			if f.get_meta("grupo_lugar") == "cabeca":
				cabeca.append(f)
			elif f.get_meta("grupo_lugar") == "bracos":
				bracos.append(f)
	var pessoa := PessoaNpc.de(no)
	var s := {"no": no, "i": a["i"], "alvo": a, "mat": pessoa.material_override if pessoa else null, "rotulo": String(a["id"]), "giro0": no.rotation.y,
		"cabeca": cabeca, "bracos": bracos, "fase": _rng.randf() * TAU, "estado": "digitar",
		"t": _rng.randf_range(0.5, 4.0), "digitar": 1.0, "cab_yaw": 0.0, "cab_pitch": 0.05, "cadeira": 0.0,
		"descanso": 0.0, "alvo_digitar": 1.0, "alvo_yaw": 0.0, "alvo_pitch": 0.05, "alvo_cadeira": 0.0,
		"conversando": false, "escondido": false}
	return s


func _novo_em_pe(a: Dictionary, s: Dictionary) -> Dictionary:
	var no: Node3D = a["no"]
	_soltar(a)
	var mis := _partes(no)
	var base: Array = []
	for mi in mis:
		base.append((mi as MeshInstance3D).transform)
	return {"no": no, "i": a["i"], "alvo": a, "sentado": s, "rotulo": String(a["id"]), "mis": mis,
		"base": base, "andando": false, "caminho": [], "fase": 0.0, "espera": -1.0, "y0": no.position.y}


## Tira a peça dos lotes (para poder mexer) e avisa a Cenas para refazê-la ao sair do teste.
func _soltar(a: Dictionary) -> void:
	cenas._soltas[a["i"]] = true
	construtor.soltar_malhas(a["no"])


func _mostrar_sentado(s: Dictionary, sim: bool) -> void:
	s["escondido"] = not sim
	(s["no"] as Node3D).visible = sim
	(s["alvo"] as Dictionary)["oculto"] = not sim
	for f in (s["no"] as Node3D).find_children("*", "CollisionShape3D", true, false):
		(f as CollisionShape3D).set_deferred("disabled", not sim)


## A Cenas controla o giro desta peça por aqui (conversar).
func controla(no: Node3D) -> bool:
	for s in sentados:
		if s["no"] == no:
			return true
	return false


## Conversa começou (virar = true) ou acabou: a cadeira gira para o jogador e depois volta.
func conversar(no: Node3D, virar: bool) -> void:
	for s in sentados:
		if s["no"] == no:
			s["conversando"] = virar
			if not virar:
				s["estado"] = "digitar"
				s["t"] = _rng.randf_range(2.0, 4.0)
				s["alvo_cadeira"] = 0.0
				s["alvo_digitar"] = 1.0


## Fim de uma cena: quem está em pé e falou nela (ou foi olhado) vai sentar.
func depois_da_cena(cena: Dictionary) -> void:
	if cena.is_empty():
		return
	var nomes := {}
	for f in cena.get("falas", []):
		nomes[String(f.get("nome", ""))] = true
	for p in em_pe:
		if p["andando"] or p["espera"] >= 0.0 or not (p["no"] as Node3D).visible:
			continue
		if nomes.has(cenas.nome_de(p["rotulo"])) or String(cena.get("olhar", "")) == p["rotulo"]:
			p["espera"] = 1.2  # deixa o jogador levantar antes


func _ir_sentar(p: Dictionary) -> void:
	var s: Dictionary = p["sentado"]
	var no: Node3D = p["no"]
	var lugar: Node3D = s["no"]
	var frente := Vector3(sin(float(s["giro0"])), 0, cos(float(s["giro0"])))
	var atras := lugar.global_position - frente * 0.85
	atras.y = no.global_position.y
	p["caminho"] = _rota(no, atras, lugar.global_position + frente * 0.7)
	p["andando"] = true
	(p["alvo"] as Dictionary)["oculto"] = true  # andando ninguém conversa com ele


## Caminho até "fim". Se a mesa (a da cadeira, achada em "na_mesa") estiver no meio, contorna pela
## ponta livre (sem parede ou cadeira no caminho; empate: a mais curta).
func _rota(no: Node3D, fim: Vector3, na_mesa: Vector3) -> Array:
	var ini := no.global_position
	var mesa := _mesa_em(Vector2(na_mesa.x, na_mesa.z))
	if mesa.size == Vector2.ZERO or not _corta(mesa.grow(0.3), Vector2(ini.x, ini.z), Vector2(fim.x, fim.z)):
		return [fim]
	var melhor: Array = []
	var melhor_custo := INF
	var longo := mesa.size.x >= mesa.size.y  # contorna pelas pontas do lado comprido
	for ponta in 2:
		var a: Vector3
		var b: Vector3
		if longo:
			var x := mesa.position.x - 0.7 if ponta == 0 else mesa.end.x + 0.7
			a = Vector3(x, ini.y, ini.z)
			b = Vector3(x, ini.y, fim.z)
		else:
			var z := mesa.position.y - 0.7 if ponta == 0 else mesa.end.y + 0.7
			a = Vector3(ini.x, ini.y, z)
			b = Vector3(fim.x, ini.y, z)
		var rota := [a, b, fim]
		var custo := ini.distance_to(a) + a.distance_to(b) + b.distance_to(fim)
		var antes := ini
		for q in rota:
			if _bate(no, antes, q):
				custo += 1000.0
			antes = q
		if custo < melhor_custo:
			melhor_custo = custo
			melhor = rota
	return melhor


## Pegada (x, z) das mesas encostadas umas nas outras que cobrem o ponto.
func _mesa_em(ponto: Vector2) -> Rect2:
	var rects: Array = []
	for i in construtor.pecas.size():
		var d: Dictionary = construtor.pecas[i]
		if String(d["id"]).begins_with("mesa"):
			rects.append(construtor._pegada(d, Catalogo.aabb(d["id"], construtor._esc(d))))
	var r := Rect2()
	for q in rects:
		if (q as Rect2).has_point(ponto):
			r = q
	if r.size == Vector2.ZERO:
		return r
	var cresceu := true
	while cresceu:
		cresceu = false
		for q in rects:
			if r.grow(0.05).intersects(q) and not r.encloses(q):
				r = r.merge(q)
				cresceu = true
	return r


## O segmento a-b passa por dentro do retângulo?
static func _corta(r: Rect2, a: Vector2, b: Vector2) -> bool:
	for k in 21:
		if r.has_point(a.lerp(b, k / 20.0)):
			return true
	return false


## Algo sólido (parede, cadeira) entre a e b, na altura do joelho.
func _bate(no: Node3D, a: Vector3, b: Vector3) -> bool:
	var fora: Array[RID] = []
	for f in no.find_children("*", "StaticBody3D", true, false):
		fora.append((f as StaticBody3D).get_rid())
	if is_instance_valid(jogador):
		fora.append(jogador.get_rid())
	var q := PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.4, b + Vector3.UP * 0.4, 1, fora)
	return not no.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	var pj := jogador.global_position
	var faixa_j := Construtor.faixa_andar(pj.y)
	for p in em_pe:
		_passo_em_pe(p, delta)
	for p in _pessoas:
		_luz_da_pessoa(p, delta, pj)
	for s in sentados:
		var no: Node3D = s["no"]
		if s["escondido"] or not is_instance_valid(no):
			continue
		# outro andar: nem desenha (como os lotes)
		var perto_andar := absi(Construtor.faixa_andar(no.global_position.y) - faixa_j) <= 1
		if no.visible != perto_andar:
			no.visible = perto_andar
		if not perto_andar or no.global_position.distance_to(pj) > LONGE:
			continue
		_passo_sentado(s, delta, pj)


## A luz do lugar, de tempos em tempos (ela só fica pronta depois de assada e pode mudar).
func _luz_da_pessoa(p: Dictionary, delta: float, pj: Vector3) -> void:
	p["t"] = float(p["t"]) - delta
	var no: Node3D = p["no"]
	if float(p["t"]) > 0.0 or not is_instance_valid(no):
		return
	# dois andares ou mais de distância: nem desenha (como os lotes)
	(p["mi"] as Node3D).visible = absi(Construtor.faixa_andar(no.global_position.y) - Construtor.faixa_andar(pj.y)) <= 1
	if no.global_position.distance_to(pj) > PessoaNpc.ALCANCE:
		return
	p["t"] = 1.0 + _rng.randf() * 0.5
	Zumbi.aplicar_luz(p["mat"], no.global_position + Vector3.UP * float(p["altura"]))


func _passo_em_pe(p: Dictionary, delta: float) -> void:
	var no: Node3D = p["no"]
	if not is_instance_valid(no) or not no.visible:
		return
	if p["espera"] >= 0.0:
		p["espera"] = float(p["espera"]) - delta
		if p["espera"] < 0.0:
			_ir_sentar(p)
		return
	if not p["andando"]:
		return
	var caminho: Array = p["caminho"]
	if caminho.is_empty():
		_chegou(p)
		return
	var alvo: Vector3 = caminho[0]
	var para := alvo - no.global_position
	para.y = 0.0
	var dist := para.length()
	var passo := VELOCIDADE_ANDAR * delta
	if dist <= passo:
		no.global_position = Vector3(alvo.x, no.global_position.y, alvo.z)
		caminho.pop_front()
	else:
		no.global_position += para / dist * passo
		var giro := atan2(para.x, para.z)  # o +Z da peça é a frente
		no.rotation.y = lerp_angle(no.rotation.y, giro, 1.0 - exp(-10.0 * delta))
	p["fase"] = float(p["fase"]) + delta * VELOCIDADE_ANDAR * 5.5
	var f: float = p["fase"]
	no.position.y = float(p["y0"]) + absf(sin(f)) * 0.035
	_pose_andar(p, sin(f) * 0.42)


## Pernas e braços balançando (cada caixa gira em volta do quadril / ombro).
func _pose_andar(p: Dictionary, s: float) -> void:
	var pessoa := PessoaNpc.de(p["no"])
	if pessoa:
		(pessoa.material_override as ShaderMaterial).set_shader_parameter("passo", s)
		return
	var mis: Array = p["mis"]
	var base: Array = p["base"]
	for lado in 2:
		var ang := s if lado == 0 else -s
		for k in P_PERNA[lado]:
			if k < mis.size():
				(mis[k] as MeshInstance3D).transform = _girado(base[k], P_PIVO_QUADRIL, Basis(Vector3.RIGHT, ang))
		for k in P_BRACO[lado]:
			if k < mis.size():
				(mis[k] as MeshInstance3D).transform = _girado(base[k], P_PIVO_OMBRO, Basis(Vector3.RIGHT, -ang * 0.8))


## Chegou atrás da cadeira: some o de pé e aparece o sentado (já trabalhando).
func _chegou(p: Dictionary) -> void:
	p["andando"] = false
	var no: Node3D = p["no"]
	no.visible = false
	for f in no.find_children("*", "CollisionShape3D", true, false):
		(f as CollisionShape3D).set_deferred("disabled", true)
	var s: Dictionary = p["sentado"]
	_mostrar_sentado(s, true)
	s["estado"] = "girar"  # senta virado e gira a cadeira para o monitor
	s["cadeira"] = 0.6
	s["alvo_cadeira"] = 0.0
	s["t"] = 1.2


func _passo_sentado(s: Dictionary, delta: float, pj: Vector3) -> void:
	var no: Node3D = s["no"]
	if s["conversando"]:
		var para := pj - no.global_position
		s["alvo_cadeira"] = wrapf(atan2(para.x, para.z) - float(s["giro0"]), -PI, PI)
		s["alvo_digitar"] = 0.0
		s["alvo_yaw"] = 0.0
		s["alvo_pitch"] = -0.12
	else:
		s["t"] = float(s["t"]) - delta
		if s["t"] <= 0.0:
			_proximo_estado(s)
	var k := 1.0 - exp(-(6.0 if s["conversando"] else 3.0) * delta)
	for c in [["digitar", "alvo_digitar"], ["cab_yaw", "alvo_yaw"], ["cab_pitch", "alvo_pitch"]]:
		s[c[0]] = lerpf(float(s[c[0]]), float(s[c[1]]), k)
	s["cadeira"] = lerp_angle(float(s["cadeira"]), float(s["alvo_cadeira"]), k * 0.8)
	s["fase"] = float(s["fase"]) + delta
	var t: float = s["fase"]
	no.rotation.y = float(s["giro0"]) + float(s["cadeira"])
	# digitando: os braços balançam em volta do eixo da frente (uma mão sobe, a outra desce)
	var dig: float = s["digitar"]
	var aceno := sin(t * 1.7) * 0.025 * dig
	if s["mat"]:
		var mat: ShaderMaterial = s["mat"]
		mat.set_shader_parameter("cabeca", Vector2(float(s["cab_yaw"]), float(s["cab_pitch"]) + aceno))
		# conversando: tira as mãos do teclado e apoia nas coxas
		s["descanso"] = move_toward(float(s["descanso"]), 1.0 if s["conversando"] else 0.0, delta * 3.0)
		mat.set_shader_parameter("descanso", smoothstep(0.0, 1.0, float(s["descanso"])))
		mat.set_shader_parameter("digitar", sin(t * 17.0) * sin(t * 2.3) * 0.014 * dig)
		return
	var rolar := sin(t * 17.0) * sin(t * 2.3) * 0.06 * dig
	var tr_bracos := _girado(Transform3D.IDENTITY, S_PIVO_BRACOS, Basis(Vector3.BACK, rolar))
	tr_bracos.origin.y += absf(sin(t * 17.0)) * 0.004 * dig
	for mi in s["bracos"]:
		(mi as MeshInstance3D).transform = tr_bracos
	# cabeça: olha em volta e balança de leve (concordando com a tela)
	var giro_cab := Basis(Vector3.UP, float(s["cab_yaw"])) * Basis(Vector3.RIGHT, float(s["cab_pitch"]) + aceno)
	var tr_cab := _girado(Transform3D.IDENTITY, S_PIVO_CABECA, giro_cab)
	for mi in s["cabeca"]:
		(mi as MeshInstance3D).transform = tr_cab


func _proximo_estado(s: Dictionary) -> void:
	var r := _rng.randf()
	var antes := String(s["estado"])
	if antes == "digitar" and r < 0.55:
		s["estado"] = "olhar"
		s["t"] = _rng.randf_range(1.2, 2.6)
		s["alvo_digitar"] = 0.0
		s["alvo_yaw"] = _rng.randf_range(-0.55, 0.55)
		s["alvo_pitch"] = _rng.randf_range(-0.12, 0.12)
	elif antes == "digitar" and r < 0.8:
		s["estado"] = "girar"
		s["t"] = _rng.randf_range(1.5, 3.0)
		s["alvo_digitar"] = 0.0
		var lado := 1.0 if _rng.randf() < 0.5 else -1.0
		s["alvo_cadeira"] = lado * _rng.randf_range(0.25, 0.5)
		s["alvo_yaw"] = lado * 0.2
		s["alvo_pitch"] = 0.0
	else:
		s["estado"] = "digitar"
		s["t"] = _rng.randf_range(3.0, 7.0)
		s["alvo_digitar"] = 1.0
		s["alvo_cadeira"] = 0.0
		s["alvo_yaw"] = _rng.randf_range(-0.08, 0.08)
		s["alvo_pitch"] = _rng.randf_range(0.0, 0.12)


## base girada por "giro" em volta de "pivo" (no espaço da peça).
static func _girado(base: Transform3D, pivo: Vector3, giro: Basis) -> Transform3D:
	return Transform3D(giro, pivo - giro * pivo) * base
