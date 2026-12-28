class_name HordaRede
extends Horda
## Ondas no multiplayer. No PC do dono as criaturas são de verdade: nascem perto de qualquer jogador,
## perseguem o vivo mais perto e a onda cresce com o número de jogadores. Nos convidados são
## ZumbiRemoto. A vida é de cada um: quem chega a zero cai e pode ser levantado por um amigo; se
## ninguém chega a tempo, assiste até a próxima onda. Todo mundo no chão = fim de jogo.

enum Estado { VIVO, CAIDO, MORTO }

## Cada jogador a mais aumenta nesta fração: o tamanho da onda (o que mais pesa), a vida da criatura
## comum (só um pouco) e a velocidade com que elas chegam.
const MAIS_POR_JOGADOR := 0.9
const VIDA_POR_JOGADOR := 0.1
const PRESSA_POR_JOGADOR := 0.5
## Quantas criaturas a mais podem estar vivas ao mesmo tempo, por jogador a mais (sozinho: MAX_VIVOS).
const VIVOS_POR_JOGADOR := 5
const TEMPO_SANGRANDO := 30.0
const VIDA_LEVANTADO := 50.0
const TROCA_ALVO := 0.4
## Só troca de alvo se o outro estiver bem mais perto (não fica indo e voltando entre dois).
const TEIMOSIA := 1.5
const OLHO := 1.6
## Chefes no meio da horda, como inimigos: da onda CHEFE_DESDE em diante vem 1 a cada CHEFE_CADA
## ondas; de cada marca de CHEFE_MAIS em diante vem 1 a mais em TODA onda. Nunca passa de 3.
const CHEFE_DESDE := 7
const CHEFE_CADA := 3
const CHEFE_MAIS := [16, 28]
const REBOTE_DESDE := 25
const ROTACAO := ["rebote", "no_fantasma", "encarregado"]

var partida: Partida
var dono := false
var estado := Estado.VIVO
var sangrando := 0.0
## id de rede -> Zumbi
var zumbis := {}
var _prox_id := 0
var _t_alvo := 0.0
var _assistindo := 0
var _giro_assistir := 0.0
## Chefes que ainda vêm nesta onda: [{"nome", "em"}] (nasce quando faltam "em" criaturas).
var _chefes_onda: Array = []
## Eu, enquanto assisto: flutua do lado do amigo (os outros veem no mesmo lugar, ver Partida).
var fantasma: AvatarPessoa
var _rotas := false


func _montar_nav() -> void:
	if dono or _rotas:
		super()


## Convidado com drone: ele também precisa do mapa de caminhos (as criaturas aqui não usam).
func ligar_rotas() -> void:
	if dono or _rotas:
		return
	_rotas = true
	_montar_nav()


## Porta que abre refaz a malha: também só no PC de quem move as criaturas.
func _assar() -> void:
	if dono or _rotas:
		super()


func jogadores_vivos() -> Array[Node3D]:
	var l: Array[Node3D] = []
	if estado == Estado.VIVO:
		l.append(jogador)
	for r: JogadorRemoto in partida.remotos.values():
		if r.vivo():
			l.append(r)
	return l


# ------------------------------------------------------------------ ondas (só o dono)
func _process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	vivos = vivos.filter(func(z: Zumbi) -> bool: return is_instance_valid(z) and not z.morto)
	if estado != Estado.VIVO:
		_t_dano = 0.0  # no chão a vida não volta sozinha
	_vida_e_tela(delta)
	if estado == Estado.MORTO and is_instance_valid(_vinheta):
		_vinheta.visible = false  # assistindo a tela fica limpa
	_atualizar_sombras()
	_atualizar_pocas(delta)
	_meu_estado(delta)
	if dono and ligada and not esperando_inicio:
		_ondas(delta)


func _ondas(delta: float) -> void:
	_t_alvo -= delta
	if _t_alvo <= 0.0:
		_t_alvo = TROCA_ALVO
		_escolher_alvos()
	_t_vigia -= delta
	if _t_vigia <= 0.0:
		_t_vigia = 1.0
		_vigiar_travados(1.0)
	if faltam <= 0 and vivos.is_empty():
		_t_pausa -= delta
		if _t_pausa <= 0.0:
			_t_pausa = TEMPO_ENTRE_ONDAS
			_proxima_onda()
		return
	if faltam > 0 and vivos.size() < max_vivos(partida.quantos()):
		_t_spawn -= delta
		if _t_spawn <= 0.0:
			_t_spawn = maxf(2.0 - onda * 0.12, 0.5) / (1.0 + PRESSA_POR_JOGADOR * (partida.quantos() - 1))
			var n := _escolher_ponto()
			if not n.is_empty():
				if not _chefes_onda.is_empty() and faltam <= int(_chefes_onda[0]["em"]):
					nascer_chefe(String(_chefes_onda.pop_front()["nome"]), n["pos"], n.get("giro", 0.0))
				else:
					var t := _sortear_tipo()
					nascer(t[0], t[1], n["pos"], n.get("giro", 0.0))
				faltam -= 1


## Tamanho da onda n com esta quantidade de jogadores.
static func tamanho_com(n: int, jogadores: int) -> int:
	return roundi(tamanho_onda(n) * (1.0 + MAIS_POR_JOGADOR * (jogadores - 1)))


## Quanto a vida das criaturas comuns multiplica (chefes: ver nascer_chefe).
static func fator_vida(jogadores: int) -> float:
	return 1.0 + VIDA_POR_JOGADOR * (jogadores - 1)


static func max_vivos(jogadores: int) -> int:
	return MAX_VIVOS + VIVOS_POR_JOGADOR * (jogadores - 1)


func _montar_sombras() -> void:
	super()
	_sombras.multimesh.instance_count = max_vivos(Rede.MAX_JOGADORES) + 16


func _proxima_onda() -> void:
	onda += 1
	faltam = tamanho_com(onda, partida.quantos())
	_t_spawn = 0.5
	_chefes_onda.clear()
	var nomes := chefes_da_onda(onda)
	for k in nomes.size():  # espalhados pela onda, nunca todos juntos
		_chefes_onda.append({"nome": nomes[k], "em": faltam - roundi(faltam * (k + 1.0) / (nomes.size() + 1.0))})
	partida.onda_comecou(onda, faltam)


## A partir da 25 o ciclo de três segue as vagas já existentes, inclusive entre ondas.
static func chefes_da_onda(n: int) -> Array[String]:
	var l: Array[String] = []
	if n < CHEFE_DESDE:
		return l
	var quantos := 1 if (n - CHEFE_DESDE) % CHEFE_CADA == 0 else 0
	for marca: int in CHEFE_MAIS:
		quantos += 1 if n >= marca else 0
	if n >= REBOTE_DESDE:
		var anteriores := ceili(float(n - REBOTE_DESDE) / CHEFE_CADA)
		for marca: int in CHEFE_MAIS:
			anteriores += maxi(0, n - maxi(REBOTE_DESDE, marca))
		for k in quantos:
			l.append(ROTACAO[(anteriores + k) % ROTACAO.size()])
		return l
	@warning_ignore("integer_division")
	var vez := (n - CHEFE_DESDE) / CHEFE_CADA + (n - CHEFE_DESDE) % CHEFE_CADA
	for k in quantos:
		l.append("encarregado" if (vez + k) % 2 == 0 else "no_fantasma")
	return l


func nascer_chefe(nome: String, pos: Vector3, giro: float = 0.0) -> Zumbi:
	var z := nascer(ChefeSolto.TIPO[nome], false, pos, giro)
	z.vida_max = vida_onda(maxi(onda, 1)) * float(ChefeSolto.VIDA[nome]) * (1.0 + ChefeSolto.VIDA_POR_JOGADOR * (partida.quantos() - 1))
	z.vida = z.vida_max
	partida.virou_chefe(z.get_meta("id_rede"), nome, z.vida)
	ChefeSolto.soltar(z, nome, self)
	return z


## Chega para todos (o dono também): anúncio, e quem estava assistindo volta para o jogo.
func comecou_onda(n: int, quantas: int) -> void:
	onda = n
	faltam = quantas
	_anunciar("Onda %d" % onda)
	onda_mudou.emit(onda)
	if estado == Estado.MORTO:
		_renascer()


func _escolher_alvos() -> void:
	var lista := jogadores_vivos()
	for z in vivos:
		if z.servico and z.servico.modo != ServicoChicote.Modo.NADA:
			continue  # o chicote escolhe
		var melhor: Node3D = null
		var md := INF
		for j in lista:
			var d := z.global_position.distance_to(j.global_position)
			if j == z.alvo:
				d -= TEIMOSIA
			if d < md:
				md = d
				melhor = j
		z.alvo = melhor


## Como na Horda, mas a referência é um dos jogadores vivos, sorteado: cada grupo que se separa
## recebe criaturas perto dele. Fora da vista de todos, se der.
func _escolher_ponto(longe_min: float = 7.0) -> Dictionary:
	var lista := jogadores_vivos()
	if progressao == null or lista.is_empty():
		return {}
	var ref: Node3D = lista.pick_random()
	var minha := progressao.zona_jogador
	var zona := progressao.zona_em(ref.global_position)
	if zona != "":
		progressao.zona_jogador = zona
	var ativos := progressao.pontos_ativos()
	progressao.zona_jogador = minha
	if ativos.is_empty():
		return {}
	var espaco := get_world_3d().direct_space_state
	var bons: Array = []
	var resto: Array = []
	for n in ativos:
		var p: Vector3 = n["pos"]
		var perto := false
		var visto := false
		for j in lista:
			perto = perto or p.distance_to(j.global_position) < longe_min
			var q := PhysicsRayQueryParameters3D.create(j.global_position + Vector3(0, OLHO, 0), p + Vector3(0, 1.0, 0), 1)
			visto = visto or espaco.intersect_ray(q).is_empty()
		if not perto:
			(resto if visto else bons).append([p.distance_to(ref.global_position), n])
	var escolha := bons if not bons.is_empty() else resto
	if escolha.is_empty():
		return ativos.pick_random()
	escolha.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return escolha[randi() % mini(3, escolha.size())][1]


## Como na Horda, medindo pelo alvo de cada criatura e sem sumir na frente de ninguém.
func _vigiar_travados(dt: float) -> void:
	var lista := jogadores_vivos()
	if lista.is_empty():
		return
	var espaco := get_world_3d().direct_space_state
	for z in vivos:
		if z.morto or z._nascendo > 0.0 or z.na_equipe() or not is_instance_valid(z.alvo):
			continue
		var p := z.global_position
		var d := p.distance_to(z.alvo.global_position)
		var caiu_do_mapa := p.y < z.alvo.global_position.y - 12.0
		var ocupada := d < 3.0 or (z.na_janela != Vector3.INF and d < 25.0)
		if ocupada or d < z.melhor_dist - 0.5:
			z.melhor_dist = d
			z.sem_avanco = 0.0
		else:
			z.sem_avanco += dt
		if ocupada or z.ancora == Vector3.INF or p.distance_to(z.ancora) > 1.5:
			z.ancora = p
			z.parada = 0.0
		else:
			z.parada += dt
		if not caiu_do_mapa and z.parada < PARADA_MAX and z.sem_avanco < SEM_AVANCO:
			continue
		var visto := false
		for j in lista:
			var q := PhysicsRayQueryParameters3D.create(j.global_position + Vector3(0, OLHO, 0), z.centro(), 1)
			visto = visto or (p.distance_to(j.global_position) < 30.0 and espaco.intersect_ray(q).is_empty())
		if visto and not caiu_do_mapa:
			continue
		var n := _escolher_ponto()
		if not n.is_empty():
			z.reposicionar(n["pos"])
			reposicionados += 1


func _physics_process(delta: float) -> void:
	if dono:
		super(delta)


func nascer(tipo: int, corre: bool, pos: Vector3, giro: float = 0.0) -> Zumbi:
	var z := super(tipo, corre, pos, giro)
	z.vida_max *= fator_vida(partida.quantos())
	z.vida = z.vida_max
	_prox_id = _prox_id % 65000 + 1
	z.set_meta("id_rede", _prox_id)
	zumbis[_prox_id] = z
	partida.nasceu(_prox_id, z, corre)
	return z


## Nos convidados: a cópia da criatura que nasceu no PC do dono.
func nascer_remoto(id: int, tipo: int, corre: bool, pos: Vector3, giro: float, vida: float) -> void:
	var z := ZumbiRemoto.new(tipo)
	z.horda = self
	z.configurar(1.0, corre)
	z.vida = vida
	z.vida_max = vida
	add_child(z)
	z.global_position = pos
	z.rotation.y = giro
	z.comecar(id, partida)
	zumbis[id] = z
	vivos.append(z)
	if interativos:
		interativos.empurradores.append(z)


## Os últimos que morreram: o desenho do corte que matou pode chegar depois da notícia da morte.
var recem_mortos := {}


func lembrar_morto(id: int, z: Zumbi) -> void:
	recem_mortos[id] = z
	if recem_mortos.size() > 24:
		recem_mortos.erase(recem_mortos.keys()[0])


func criatura_morreu(z: Zumbi) -> void:
	super(z)
	if dono:
		var id: int = z.get_meta("id_rede")
		zumbis.erase(id)
		lembrar_morto(id, z)
		# espera o fim do golpe: a cabeça só solta depois de _morrer
		(func() -> void:
			if is_instance_valid(partida) and is_instance_valid(z):
				partida.morreu(id, ZumbiRemoto.mascara_soltos(z))).call_deferred()


## O que a arma de um convidado fez nesta criatura (ver ZumbiRemoto._mandar_golpes).
func golpe_de(quem: int, id: int, g: Dictionary) -> void:
	var z: Zumbi = zumbis.get(id)
	if not is_instance_valid(z) or z.morto:
		return
	var r: JogadorRemoto = partida.remotos.get(quem)
	var dir := (z.global_position - r.global_position).normalized() if r else z.global_basis.z
	if g.has("servico"):
		ServicoChicote.atender(z, quem, int(g["servico"][0]), int(g["servico"][1]))
		return
	if z.na_equipe() and not g.has("morto"):
		return  # tiro que saiu antes de o convidado saber que ela mudou de lado
	if g.has("escudo_no"):
		if z.escudo_no:
			z.escudo_no.absorver(maxf(float(g["escudo_no"]), 0.0))
		return
	var dano := maxf(float(g.get("dano", 0.0)), 0.0)
	# morto lá = morreu antes de o escudo chegar naquele PC: vale a morte (senão sobraria um invisível)
	if is_instance_valid(z.protetor) and not g.has("morto") and (dano > 0.0 or g.has("membros")):
		z.protetor.absorver()
		return
	if dano > 0.0:
		z.vida -= dano
		z._flash = 0.07
		z._flinch = minf(z._flinch + 0.15 + dano * 0.002, 0.5)
	if g.has("empurrao"):
		z.empurrao += (g["empurrao"] as Vector3).limit_length(8.0)
	if g.has("tonto") and "_atordoado" in z:
		z.set("_atordoado", float(g["tonto"]))
		z._ataque = -1.0
	if g.has("caiu"):
		z.escorregar(clampf(float(g["caiu"]), 0.0, 4.0), Vector3.ZERO, true)  # o tranco vem em "empurrao"
	if g.has("fone") and z.fone:
		z.fone.pedido(String(g["fone"][0]), g["fone"][1])
	if g.has("cara") and z.conexao:
		z.conexao.cara.pedido(quem, g["cara"])
	if g.has("morto") or z.vida <= 0.0:
		z._morrer()
		if not g.has("morto"):
			partida.dar_abate(quem)
	ZumbiRemoto.soltar_mascara(z, int(g.get("membros", 0)), dir)


# ------------------------------------------------------------------ minha vida
func ferir_jogador(dano: float, quem: Node3D) -> void:
	var z := quem as Zumbi
	if dono and z and z.alvo is JogadorRemoto:
		partida.ferir((z.alvo as JogadorRemoto).id, dano, z.get_meta("id_rede"))
		return
	levar(dano, quem)


## Dano em mim. Aqui a partida não para: menu aberto não protege.
func levar(dano: float, quem: Node3D) -> void:
	if estado != Estado.VIVO or partida.acabou:
		return
	var travado := jogador.travado
	jogador.travado = false
	super.ferir_jogador(dano, quem)
	if estado == Estado.VIVO:
		jogador.travado = travado


func _cair() -> void:
	vida_jogador = 0.0
	estado = Estado.CAIDO
	sangrando = TEMPO_SANGRANDO
	caiu.emit()
	_travar(true)
	jogador.sentado = true
	_anunciar("Você caiu!")


func levantar_de(nome: String) -> void:
	if estado != Estado.CAIDO:
		return
	_voltar_ao_jogo(VIDA_LEVANTADO)
	_anunciar("%s levantou você!" % nome)


func _voltar_ao_jogo(com_vida: float) -> void:
	estado = Estado.VIVO
	vida_jogador = minf(com_vida, vida_max)
	_t_dano = -1.5  # um respiro sem levar outro golpe
	jogador.sentado = false
	jogador.lento = 0.0
	_hud_gosma.limpar()
	jogador.velocity = Vector3.ZERO
	_travar(partida.menu_aberto)


func _travar(sim: bool) -> void:
	jogador.travado = sim
	var at: Atirador = partida.main.atirador
	at.bloqueado = sim
	at.visible = estado == Estado.VIVO


func _morrer_de_vez() -> void:
	estado = Estado.MORTO
	morreu_de_vez.emit()
	jogador.sentado = false
	jogador._forma.disabled = true
	jogador.set_physics_process(false)
	_assistindo = 0
	_giro_assistir = jogador.rotation.y
	partida.main.atirador.visible = false
	fantasma = AvatarPessoa.new(String(partida.rede.jogadores[partida.rede.meu_id()]["pers"]))
	fantasma.pose = AvatarPessoa.Pose.FANTASMA
	add_child(fantasma)
	fantasma.global_position = jogador.global_position
	fantasma.rotation.y = jogador.rotation.y


func _renascer() -> void:
	var onde := construtor.posicao_inicio()
	for r: JogadorRemoto in partida.remotos.values():
		if r.vivo():
			onde = r.global_position + Vector3(0, 0.1, 0)
			break
	if is_instance_valid(fantasma):
		fantasma.queue_free()
	fantasma = null
	jogador.set_physics_process(true)
	jogador._forma.disabled = false
	jogador.global_position = onde
	jogador.esquecer_seguro()
	_voltar_ao_jogo(vida_max)


func _meu_estado(delta: float) -> void:
	if partida.acabou:
		return
	if estado == Estado.CAIDO:
		sangrando -= delta
		if sangrando <= 0.0:
			_morrer_de_vez()
	elif estado == Estado.MORTO:
		_assistir()
		_flutuar(delta)


## Quem estou assistindo (null = ninguém de pé).
func assistido() -> JogadorRemoto:
	var lista: Array = partida.remotos.values().filter(func(r: JogadorRemoto) -> bool: return r.vivo())
	return null if lista.is_empty() else lista[posmod(_assistindo, lista.size())]


## Câmera atrás do amigo. O jogador vai junto, para a luz e as salas em volta serem as de lá.
func _assistir() -> void:
	var r := assistido()
	if r == null:
		return
	var foco := r.global_position + Vector3(0, 1.5, 0)
	var tras := Basis.from_euler(Vector3(jogador.inclinacao(), _giro_assistir, 0)) * Vector3(0.45, 0.25, 2.6)
	var q := PhysicsRayQueryParameters3D.create(foco, foco + tras, 1)
	var bate := get_world_3d().direct_space_state.intersect_ray(q)
	var fim: Vector3 = foco + tras if bate.is_empty() else (bate["position"] as Vector3) - tras.normalized() * 0.2
	jogador.rotation.y = _giro_assistir
	jogador.global_position = fim - Vector3(0, jogador.camera.position.y, 0)


## O fantasma acompanha o amigo, um pouco atrás e do lado (cada um do seu lado, se forem vários).
func _flutuar(delta: float) -> void:
	var r := assistido()
	if r == null or not is_instance_valid(fantasma):
		return
	var vez := maxi(partida.rede.jogadores.keys().find(partida.rede.meu_id()), 0)
	var lado := Vector3(-0.95 if vez % 2 == 0 else 0.95, 0, 0.35 + 0.5 * floorf(vez / 2.0))
	var peito := r.global_position + Vector3(0, 1.1, 0)
	var quer := Basis(Vector3.UP, r.rotation.y) * lado
	var q := PhysicsRayQueryParameters3D.create(peito, peito + quer * 1.3, 1)
	var bate := get_world_3d().direct_space_state.intersect_ray(q)
	if not bate.is_empty():
		quer *= maxf(peito.distance_to(bate["position"]) - 0.3, 0.0) / quer.length()
	var alvo := r.global_position + quer
	var k := 1.0 - exp(-5.0 * delta)
	fantasma.global_position = alvo if fantasma.global_position.distance_to(alvo) > 12.0 else fantasma.global_position.lerp(alvo, k)
	fantasma.rotation.y = lerp_angle(fantasma.rotation.y, r.rotation.y, k)


## Caído ou assistindo dá para olhar em volta; assistindo, o clique troca de amigo.
func _unhandled_input(event: InputEvent) -> void:
	if estado == Estado.VIVO or partida.menu_aberto or partida.acabou:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var gira: float = -event.relative.x * Jogador.SENSIBILIDADE
		if estado == Estado.CAIDO:
			jogador.rotate_y(gira)
		else:
			_giro_assistir += gira
		jogador.definir_inclinacao(jogador.inclinacao() - event.relative.y * Jogador.SENSIBILIDADE)
	elif event is InputEventMouseButton and event.pressed and estado == Estado.MORTO:
		_assistindo += 1 if event.button_index == MOUSE_BUTTON_LEFT else -1


## Sombra bolha embaixo dos amigos também (mesmo MultiMesh das criaturas).
func _atualizar_sombras() -> void:
	super()
	var mm := _sombras.multimesh
	var i := mm.visible_instance_count
	for r: JogadorRemoto in partida.remotos.values():
		if r.chegou and r.estado != Estado.MORTO and i < mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(0.9, 1, 0.9)), r.global_position + Vector3(0, 0.03, 0)))
			i += 1
	mm.visible_instance_count = i
