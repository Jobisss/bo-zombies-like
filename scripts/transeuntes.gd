class_name Transeuntes
extends Node3D
## Funcionários andando pelos andares de baixo do cenário de conversa (mapa da história), só para dar vida ao prédio.
##   - Vão de um lugar a outro (copa, impressora, mesas, racks, janelas...), param um pouco e seguem.
##   - NÃO têm colisão: o jogador passa por dentro. Quando ele chega perto, dão um passinho para o lado.
##   - Abrem as portas de vidro como o jogador. Portas trancadas eles não atravessam.
## Leve de propósito: cada um é 1 desenho de ~2.200 triângulos (dados/npcs/transeuntes, feitos por
## ferramentas/gerar_transeuntes.py). Longe ou em outro andar só a posição anda: sem animação,
## sem luz, sem raio e sem desenho. As animações são as do Coronel e da Gabi (PessoaNpc.emprestar).

## (zilda, nina, raul e vitor trabalham sentados na recepção: são peças do mapa, ver PessoaNpc.)
const GENTE := ["caio", "dora", "elias", "iara", "nilo", "otto", "beto", "tito"]
const MULHERES := ["dora", "iara"]
## No andar da Referência Digital (o de cima, piso de 8 a 9 m, onde a história começa) não anda ninguém
## (pedido do Jobiss). Nada acima desta altura (m) conta; no térreo e no 1º andar pode.
const ALTURA_MAX := 6.0
const ANIMACOES := ["parado", "andando", "bracos_cruzados", "falando", "acenando"]
## Peças em que alguém para na frente, e até quantos lugares de cada uma.
const PARADAS := {
	"bancada_pia_copa": 2, "frigobar_copa": 1, "mesa_copa": 1, "gaveteiro_copa": 1, "balcao": 2, "balcao_armario": 1,
	"mesa_vidro": 2, "mesa_grande": 5, "mesa_grande_refinada": 2, "rack_servidor": 4, "armario_nichos": 4,
	"cortina_aberta": 3, "samambaia_refinada": 3, "bancada_banheiro": 3, "video_wall_noc": 1, "painel_vidro": 2,
	"bancada_marceneiro": 1, "serra_bancada": 1, "estante_latas": 3, "painel_ferramentas": 1, "mesa_inacabada": 1,
}
## Objetos soltos no chão (não entram na malha de navegação): viram buraco nela.
const DESVIAR := ["cadeira", "cadeira_refinada", "cadeira_couro", "cadeira_cromada", "samambaia_refinada",
	"samambaia", "lixeira_pedal", "torre_pc", "npc", "npc_cabelo_longo", "npc_sentado", "npc_gato"]
const VELOCIDADE := 1.4  # m/s da animação andando
const VER := 32.0  # daqui para longe (m) nem desenha
const ANIMAR := 20.0  # daqui para longe não mexe o corpo
const PASSEIO := 34.0  # comprimento máximo de uma caminhada
const LONGE_DE_CASA := 20.0
const DESVIO := 0.28  # passinho para o lado (a malha deixa 0,3 m até a parede)
const DENTRO := 0.42  # câmera dentro da pessoa: some, para não ver o modelo por dentro


class Pessoa extends Node3D:
	var velocity := Vector3.ZERO  # as portas (Interativos.empurradores) leem isto
	var nome := ""
	var corpo: Node3D
	var malha: MeshInstance3D
	var ap: AnimationPlayer
	var mat: ShaderMaterial
	var passo: AudioStreamPlayer3D
	var casa := Vector3.ZERO
	var lugar := -1
	var caminho := PackedVector3Array()
	var k := 0
	var espera := 0.0
	var ritmo := 1.0
	var giro := 0.0
	var base := ""
	var gesto := 0.0
	var aceno := 0.0
	var perto := false
	var acumulado := 0.0
	var t_luz := 0.0
	var t_chao := 0.0
	var chao := 0.0
	var fase := 0.0
	var lado := 0.0


var construtor: Construtor
var jogador: Jogador
var cenas: Cenas
var interativos: Interativos
var pessoas: Array[Pessoa] = []
## Onde dá para parar: [{pos, olhar: Vector3, dono: Pessoa ou null}]
var lugares: Array = []
var pronto := false

var _mapa: RID
var _regiao: RID
var _malha_nav: NavigationMesh
var _sombras: MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()
var _quadro := 0


func ligar(c: Construtor, j: Jogador, ce: Cenas, inter: Interativos) -> void:
	construtor = c
	jogador = j
	cenas = ce
	interativos = inter
	_rng.randomize()
	_montar_sombras()
	_assar()


func _exit_tree() -> void:
	if _regiao.is_valid():
		NavigationServer3D.free_rid(_regiao)
	if _mapa.is_valid():
		NavigationServer3D.free_rid(_mapa)


# ------------------------------------------------------------------ por onde dá para andar
## Malha de navegação própria, calculada fora do jogo principal (outra thread) na tela de carregamento.
func _assar() -> void:
	_malha_nav = NavigationMesh.new()
	_malha_nav.cell_size = 0.15
	_malha_nav.cell_height = 0.1
	_malha_nav.agent_radius = 0.3
	_malha_nav.agent_height = 1.7
	_malha_nav.agent_max_climb = 0.4
	_malha_nav.agent_max_slope = 50.0
	_malha_nav.region_min_size = 4.0
	_malha_nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	_malha_nav.geometry_collision_mask = 1
	var caixa := AABB()
	var primeira := true
	for d in construtor.pecas:
		if float(d["y"]) < ALTURA_MAX and (String(d["id"]) == "chao" or String(d["id"]) in PARADAS):
			var p := Vector3(d["x"], d["y"], d["z"])
			caixa = AABB(p, Vector3.ZERO) if primeira else caixa.expand(p)
			primeira = false
	if primeira:
		return
	caixa = caixa.grow(6.0)
	caixa.end.y = minf(caixa.end.y, ALTURA_MAX + 0.8)  # sem o piso do andar de cima
	_malha_nav.filter_baking_aabb = caixa
	var fonte := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_malha_nav, fonte, construtor.raiz_mapa)
	for d in construtor.pecas:
		var id := String(d["id"])
		if id not in DESVIAR:
			continue
		var r := construtor._pegada(d, Catalogo.aabb(id, construtor._esc(d))).grow(0.2)
		var y := float(d["y"])
		fonte.add_projected_obstruction(PackedVector3Array([Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y),
			Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)]), y - 0.2, 1.4, true)
	NavigationServer3D.bake_from_source_geometry_data_async(_malha_nav, fonte, func() -> void: _assou.call_deferred())


func _assou() -> void:
	if not is_inside_tree():
		return
	_mapa = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_mapa, 0.15)
	NavigationServer3D.map_set_cell_height(_mapa, 0.1)
	NavigationServer3D.map_set_use_async_iterations(_mapa, false)
	NavigationServer3D.map_set_active(_mapa, true)
	_regiao = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_regiao, _mapa)
	NavigationServer3D.region_set_navigation_mesh(_regiao, _malha_nav)
	# o mapa só responde depois de sincronizar com a física (antes disso tudo dá zero)
	for k in 240:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if NavigationServer3D.map_get_closest_point(_mapa, jogador.global_position) != Vector3.ZERO:
			break
	_achar_lugares()
	_espalhar()
	pronto = true


## Um ponto livre na frente de cada peça de PARADAS, olhando para ela.
func _achar_lugares() -> void:
	var usados := {}
	var espaco := get_world_3d().direct_space_state
	for i in construtor.pecas.size():
		var d: Dictionary = construtor.pecas[i]
		var id := String(d["id"])
		if float(d["y"]) >= ALTURA_MAX or not PARADAS.has(id) or int(usados.get(id, 0)) >= int(PARADAS[id]):
			continue
		var r := construtor._pegada(d, Catalogo.aabb(id, construtor._esc(d)))
		var meio := Vector3(r.get_center().x, float(d["y"]), r.get_center().y)
		var opcoes := []
		for lado in 4:
			var dir := Vector3.FORWARD.rotated(Vector3.UP, lado * PI / 2.0)
			var ao_longo := Vector3(dir.z, 0, -dir.x)
			var ate := absf(dir.x) * r.size.x / 2.0 + absf(dir.z) * r.size.y / 2.0 + 0.5
			var larg := absf(ao_longo.x) * r.size.x / 2.0 + absf(ao_longo.z) * r.size.y / 2.0
			for t in [0.0, 0.6, -0.6]:
				opcoes.append([meio + ao_longo * larg * t + dir * ate, -dir])
		for o in opcoes:
			var quer: Vector3 = o[0]
			# procura de baixo para cima: acha o piso, e não o tampo da bancada ao lado
			var p := NavigationServer3D.map_get_closest_point(_mapa, quer + Vector3.DOWN * 1.2)
			if Vector2(p.x - quer.x, p.z - quer.z).length() > 0.3 or _ocupado(p):
				continue
			# no piso da própria peça (as de parede ficam altas), e não no andar de cima ou de baixo
			if p.y > quer.y + 0.4 or p.y < quer.y - 1.7:
				continue
			# do outro lado de uma parede não vale
			var olho := p + Vector3.UP * 1.4
			var q := PhysicsRayQueryParameters3D.create(olho, olho + (o[1] as Vector3) * 0.35, 1)
			if not espaco.intersect_ray(q).is_empty():
				continue
			lugares.append({"pos": p, "olhar": o[1], "dono": null, "id": id, "y": float(d["y"])})
			usados[id] = int(usados.get(id, 0)) + 1
			break


## Perto demais de outro lugar, ou atrapalhando quem tem conversa.
func _ocupado(p: Vector3) -> bool:
	for l in lugares:
		if (l["pos"] as Vector3).distance_to(p) < 1.2:
			return true
	for a in cenas.alvos + cenas.figurantes:
		if String(a["tipo"]) in Cenas.IDS_PESSOA and (a["no"] as Node3D).global_position.distance_to(p) < 1.3:
			return true
	return false


## Um por lugar, dividindo por igual entre os andares e o mais espalhado possível. Só vale lugar de onde dá para ir a algum outro.
func _espalhar() -> void:
	var bons := []
	for i in lugares.size():
		for k in lugares.size():
			if i != k and not _rota(lugares[i]["pos"], lugares[k]["pos"]).is_empty():
				bons.append(i)
				break
	var escolhidos := []
	while escolhidos.size() < GENTE.size() and escolhidos.size() < bons.size():
		var melhor := -1
		var nota := -INF
		for i in bons:
			if i in escolhidos:
				continue
			var d := INF
			var no_andar := 0
			for e in escolhidos:
				var v: Vector3 = (lugares[e]["pos"] as Vector3) - (lugares[i]["pos"] as Vector3)
				if absf(v.y) > 1.5:
					continue  # outro andar
				d = minf(d, v.length())
				no_andar += 1
			d = minf(d, 500.0) - 1000.0 * no_andar  # primeiro o andar com menos gente
			if d > nota:
				nota = d
				melhor = i
		escolhidos.append(melhor)
	for k in escolhidos.size():
		_criar(GENTE[k], escolhidos[k])


## Caminho entre dois pontos; vazio se não chega ou se é longe demais.
func _rota(a: Vector3, b: Vector3) -> PackedVector3Array:
	var r := NavigationServer3D.map_get_path(_mapa, a, b, true)
	if r.size() < 2 or r[r.size() - 1].distance_to(b) > 0.5:
		return PackedVector3Array()
	var c := 0.0
	for i in range(1, r.size()):
		c += r[i - 1].distance_to(r[i])
	return r if c < PASSEIO else PackedVector3Array()


# ------------------------------------------------------------------ as pessoas
func _criar(nome: String, lugar: int) -> void:
	var arquivo := "transeuntes/" + nome
	var cena := PessoaNpc._cena(arquivo)
	if cena == null:
		return
	var p := Pessoa.new()
	p.name = "Transeunte_" + nome
	p.nome = nome
	p.corpo = cena.instantiate()
	p.malha = p.corpo.find_children("*", "MeshInstance3D", true, false)[0]
	p.mat = PessoaNpc._material(arquivo)
	p.malha.material_override = p.mat
	p.malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.malha.extra_cull_margin = 0.4
	p.ap = AnimationPlayer.new()
	p.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	p.ap.add_animation_library("", PessoaNpc.emprestar(arquivo, "gabi" if nome in MULHERES else "coronel", ANIMACOES))
	p.corpo.add_child(p.ap)
	p.add_child(p.corpo)
	if cenas.sons:
		p.passo = cenas.sons.criar_3d("passo_1", 9.0)
		p.passo.volume_db = SonsCenas.VOLUME["passo_npc"] - 4.0
		p.add_child(p.passo)
	add_child(p)
	pessoas.append(p)
	p.lugar = lugar
	lugares[lugar]["dono"] = p
	p.casa = lugares[lugar]["pos"]
	p.global_position = p.casa
	p.chao = p.casa.y
	p.ritmo = _rng.randf_range(0.82, 1.0)
	p.giro = _giro_de(lugares[lugar]["olhar"])
	p.rotation.y = p.giro
	p.espera = _rng.randf_range(0.5, 9.0)  # não saem todos juntos
	_animacao(p, "parado", 0.0)


static func _giro_de(dir: Vector3) -> float:
	return atan2(dir.x, dir.z)  # a frente das pessoas é +Z


func _animacao(p: Pessoa, nome: String, mistura := 0.3) -> void:
	p.base = nome
	p.ap.speed_scale = p.ritmo if nome == "andando" else 1.0
	p.ap.play(nome, mistura)


func _sair(p: Pessoa) -> void:
	for tentativa in 6:
		var i := _rng.randi() % lugares.size()
		var l: Dictionary = lugares[i]
		if l["dono"] != null or (l["pos"] as Vector3).distance_to(p.casa) > LONGE_DE_CASA:
			continue
		if (l["pos"] as Vector3).distance_to(p.global_position) < 2.5:
			continue
		var r := _rota(Vector3(p.global_position.x, p.chao, p.global_position.z), l["pos"])
		if r.is_empty():
			continue
		lugares[p.lugar]["dono"] = null
		l["dono"] = p
		p.lugar = i
		p.caminho = r
		p.k = 1
		_animacao(p, "andando")
		return
	p.espera = _rng.randf_range(2.0, 5.0)


func _chegar(p: Pessoa) -> void:
	p.caminho = PackedVector3Array()
	p.velocity = Vector3.ZERO
	p.giro = _giro_de(lugares[p.lugar]["olhar"])
	p.espera = _rng.randf_range(4.0, 13.0)
	_animacao(p, "bracos_cruzados" if _rng.randf() < 0.4 else "parado", 0.35)


func _process(delta: float) -> void:
	if not pronto or not is_instance_valid(jogador):
		return
	_quadro += 1
	var pj := jogador.global_position
	var olho := jogador.camera.global_position
	var faixa := Construtor.faixa_andar(pj.y)
	var abrem := []
	for i in pessoas.size():
		var p := pessoas[i]
		_andar(p, delta)
		var dist := p.global_position.distance_to(pj)
		var ver := dist < VER and absi(Construtor.faixa_andar(p.chao) - faixa) <= 1
		if ver != p.perto:
			p.perto = ver
			p.t_luz = 0.0
			p.t_chao = 0.0
		if not p.caminho.is_empty():
			abrem.append(p)
		if not ver:
			p.visible = false
			continue
		p.visible = Vector2(p.global_position.x - olho.x, p.global_position.z - olho.z).length() > DENTRO \
				or absf(p.global_position.y + 0.9 - olho.y) > 1.4
		_no_chao(p, delta)
		_dar_passagem(p, delta, pj)
		_luz(p, delta)
		_mexer(p, delta, dist, i)
	if is_instance_valid(interativos):
		interativos.empurradores = abrem
	_por_sombras()


func _andar(p: Pessoa, delta: float) -> void:
	if p.caminho.is_empty():
		p.espera -= delta
		if p.espera <= 0.0 and p.gesto <= 0.0:
			_sair(p)
	else:
		var resta := VELOCIDADE * p.ritmo * delta
		var pos := p.global_position
		while resta > 0.0:
			var para := p.caminho[p.k] - pos
			para.y = 0.0
			var d := para.length()
			if d > resta:
				var dir := para / d
				pos += dir * resta
				p.velocity = dir * VELOCIDADE * p.ritmo
				p.giro = _giro_de(dir)
				break
			pos.x = p.caminho[p.k].x
			pos.z = p.caminho[p.k].z
			resta -= d
			p.k += 1
			if p.k >= p.caminho.size():
				_chegar(p)
				break
		if not p.perto and not p.caminho.is_empty():
			# longe ninguém mede o piso: vale a altura do caminho
			var a := p.caminho[p.k - 1]
			var b := p.caminho[p.k]
			var t := Vector2(pos.x - a.x, pos.z - a.z).length() / maxf(Vector2(b.x - a.x, b.z - a.z).length(), 0.01)
			p.chao = lerpf(a.y, b.y, clampf(t, 0.0, 1.0))
			pos.y = p.chao
		p.global_position = pos
	p.rotation.y = lerp_angle(p.rotation.y, p.giro, 1.0 - exp(-8.0 * delta))


## Os pés no piso de verdade (a malha de navegação erra até 10 cm na altura).
func _no_chao(p: Pessoa, delta: float) -> void:
	p.t_chao -= delta
	if p.t_chao <= 0.0:
		var primeira := p.t_chao <= -delta * 0.999
		p.t_chao = 0.08 if not p.caminho.is_empty() else 1.0
		var pos := p.global_position
		var q := PhysicsRayQueryParameters3D.create(Vector3(pos.x, p.chao + 0.7, pos.z), Vector3(pos.x, p.chao - 0.8, pos.z), 1)
		var bate := get_world_3d().direct_space_state.intersect_ray(q)
		if not bate.is_empty():
			p.chao = (bate["position"] as Vector3).y
			if primeira and absf(p.global_position.y - p.chao) < 0.3 and p.caminho.is_empty():
				p.global_position.y = p.chao
	p.global_position.y = lerpf(p.global_position.y, p.chao, 1.0 - exp(-18.0 * delta))


## Passinho para o lado quando o jogador (ou outro funcionário) vem em cima. Só o modelo desvia.
func _dar_passagem(p: Pessoa, delta: float, pj: Vector3) -> void:
	var alvo := 0.0
	var direita := Vector3(cos(p.rotation.y), 0, -sin(p.rotation.y))
	var para := pj - p.global_position
	if absf(para.y) < 1.5 and Vector2(para.x, para.z).length() < 1.3:
		alvo = -DESVIO if direita.dot(para) > 0.0 else DESVIO
	elif not p.caminho.is_empty():
		for o in pessoas:
			if o != p and absf(o.global_position.y - p.global_position.y) < 1.0 and o.global_position.distance_squared_to(p.global_position) < 2.2:
				alvo = DESVIO  # cada um pela sua direita... e se cruzam sem se atravessar
				break
	p.lado = lerpf(p.lado, alvo, 1.0 - exp(-6.0 * delta))
	p.corpo.position.x = p.lado


func _luz(p: Pessoa, delta: float) -> void:
	p.t_luz -= delta
	if p.t_luz <= 0.0:
		p.t_luz = 0.25 if not p.caminho.is_empty() else 1.2
		Zumbi.aplicar_luz(p.mat, p.global_position + Vector3.UP * 1.3)


## Perto: todo quadro. De 9 m em diante: um quadro sim, um não. Mais longe que ANIMAR: parado.
func _mexer(p: Pessoa, delta: float, dist: float, i: int) -> void:
	p.acumulado += delta
	p.aceno -= delta
	if p.gesto > 0.0:
		p.gesto -= delta
		if p.gesto <= 0.25:
			p.gesto = 0.0
			_animacao(p, "parado")
	elif p.caminho.is_empty() and p.aceno <= 0.0 and dist < 2.6 and not cenas.dialogo.ativo \
			and absf(p.global_position.y - jogador.global_position.y) < 1.0:
		p.aceno = _rng.randf_range(25.0, 50.0)
		if _rng.randf() < 0.6:  # parado e você chegou perto: vira e dá um tchauzinho
			p.giro = _giro_de(jogador.global_position - p.global_position)
			p.gesto = p.ap.get_animation("acenando").length
			_animacao(p, "acenando", 0.2)
	if dist > ANIMAR or not p.visible:
		p.acumulado = 0.0
		return
	if dist > 9.0 and (_quadro + i) % 2 == 1:
		return
	p.ap.advance(p.acumulado)
	if p.base == "andando" and p.passo and dist < 9.0:
		var antes := floorf(p.fase)
		p.fase += p.acumulado * p.ritmo * 2.0 / 1.33
		if floorf(p.fase) != antes:
			p.passo.stream = cenas.sons.proximo_passo()
			p.passo.play()
	p.acumulado = 0.0


# ------------------------------------------------------------------ mancha de sombra (1 desenho para todos)
func _montar_sombras() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.13, 0.1, 0.18, 0.5))
	g.set_color(1, Color(0.13, 0.1, 0.18, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := PlaneMesh.new()
	q.size = Vector2(0.85, 0.85)
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = GENTE.size()
	mm.visible_instance_count = 0
	_sombras = MultiMeshInstance3D.new()
	_sombras.name = "SombrasTranseuntes"
	_sombras.multimesh = mm
	_sombras.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombras.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	add_child(_sombras)


func _por_sombras() -> void:
	var n := 0
	for p in pessoas:
		if p.visible and p.perto:
			_sombras.multimesh.set_instance_transform(n, Transform3D(Basis(), p.corpo.global_position + Vector3.UP * 0.02))
			n += 1
	_sombras.multimesh.visible_instance_count = n
