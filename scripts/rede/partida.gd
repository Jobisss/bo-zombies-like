class_name Partida
extends Node
## A partida do Multiplayer Endless: tudo que passa pela rede durante o jogo está aqui, em
## /root/Rede/Partida (mesmo caminho em todos os PCs). Quem manda em quê:
##   - cada PC: o próprio jogador, a vida, os pontos, as armas, as vantagens e a munição;
##   - o PC do dono: criaturas, ondas, janelas, lugar da Caixa da Bitonet, começo e fim da partida;
##   - portas: quem paga abre e avisa.
## O main chama ligar() depois de montar o mapa. A 1ª onda espera todo mundo terminar de carregar.

## Quantas vezes por segundo vão os estados (sem garantia: o próximo corrige).
const JOGADOR_HZ := 20.0
const CRIATURAS_HZ := 15.0
const DRONE_HZ := 15.0
## Efeitos de enfeite (sangue, poeira, traço) por quadro: passou disto, os outros não vão.
const MAX_ENFEITES := 24
const RESUMO := 1.0
const ESPERA_CARREGAR := 90.0
## Sem notícia de alguém por este tempo com o jogo rolando: a conexão dele morreu.
const SILENCIO := 20.0
const DIST_LEVANTAR := 2.2
const TEMPO_LEVANTAR := 3.0
const TAM_CRIATURA := 15
## Teclas de teste do Montador que não podem valer numa partida (voo, pontos, criaturas, ajustes).
const TECLAS_DE_TESTE := [KEY_N, KEY_P, KEY_H, KEY_Z, KEY_F1, KEY_F2]

var rede: Rede
var main: Node3D
var horda: HordaRede
var jogador: Jogador
## id -> JogadorRemoto (todos menos eu)
var remotos := {}
var valendo := false
var acabou := false
var menu_aberto := false
## Quem ganhou o quê no fim: [{nome, cor, abates, pontos}]
var placar: Array = []
var hud: HudPartida
## O Gato em cima de algum móvel, comentando de vez em quando.
var gato: GatoEndless
## Quem estou levantando agora e quanto falta (0 a 1).
var levantando: JogadorRemoto
var levantado := 0.0

var _prontos := {}
var _avisei := false
var _t_espera := 0.0
var _t_jogador := 0.0
var _t_criaturas := 0.0
var _t_resumo := 0.0
var _enfeites: Array = []
var _certos: Array = []
var _drone: DroneEntrega
var _drone_voando := false
var _t_drone := 0.0
var _caixas_antes := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000  # por último no quadro: ninguém deixa o tempo mais lento (ver _process)


func dono() -> bool:
	return rede.sou_dono()


func quantos() -> int:
	return maxi(rede.jogadores.size(), 1)


# ------------------------------------------------------------------ o main monta o jogo com isto
func nova_progressao() -> Progressao:
	var p := ProgressaoRede.new()
	p.partida = self
	return p


func nova_horda() -> Horda:
	var h := HordaRede.new()
	h.partida = self
	h.dono = dono()
	h.esperando_inicio = true
	return h


func novas_barricadas() -> Barricadas:
	var b := BarricadasRede.new()
	b.partida = self
	return b


func ligar(m: Node3D) -> void:
	main = m
	horda = main.horda
	jogador = main.jogador
	var vaga := 0
	for id: int in rede.jogadores:
		if id != rede.meu_id():
			var r := JogadorRemoto.new()
			main.add_child(r)
			r.montar(id, rede.jogadores[id], vaga, main.loja, self)
			remotos[id] = r
			main.interativos.empurradores.append(r)
		vaga += 1
	# cada um começa num canto do ponto inicial, não um dentro do outro
	var minha := rede.jogadores.keys().find(rede.meu_id())
	if minha > 0:
		var lado: Vector3 = jogador.global_basis * [Vector3(1.1, 0, 0), Vector3(-1.1, 0, 0), Vector3(0, 0, 1.1)][minha - 1]
		if not jogador.test_move(jogador.global_transform, lado):
			jogador.global_position += lado
	(main.atirador as Atirador).visual.connect(_anotar_efeito)
	hud = HudPartida.new()
	hud.partida = self
	main.get_node("Hud").add_child(hud)
	var musica := MusicaEndless.new()
	musica.name = "Musica"
	main.add_child(musica)
	musica.comecar(horda)
	gato = GatoEndless.new()
	gato.name = "Gato"
	main.add_child(gato)
	gato.ligar(self, horda, main.progressao, jogador, main.get_node("Hud") as CanvasLayer)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode in TECLAS_DE_TESTE:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_instance_valid(main) or not is_instance_valid(jogador) or not jogador.is_inside_tree():
		return
	# cada PC no seu tempo desencontra a partida: sem câmera lenta (roda de armas, impacto do tiro)
	Engine.time_scale = 1.0
	if get_tree().paused:
		return  # ainda acendendo as luzes
	if not _avisei:
		_avisei = true
		_carreguei.rpc_id(1)
	if dono() and not valendo:
		_t_espera += delta
		if _prontos.size() >= rede.jogadores.size() or _t_espera > ESPERA_CARREGAR:
			_valendo.rpc()
	_t_jogador -= delta
	if _t_jogador <= 0.0:
		_t_jogador = 1.0 / JOGADOR_HZ
		_mandar_estado()
	_ver_drone(delta)
	_mandar_efeitos()
	_levantar(delta)
	_ver_silencio(delta)
	if dono():
		_como_dono(delta)
	else:
		_ver_caixa()


# ------------------------------------------------------------------ jogadores
func _mandar_estado() -> void:
	if remotos.is_empty():
		return
	var at: Atirador = main.atirador
	var b := PackedByteArray()
	b.resize(31)
	# assistindo, quem os outros veem é o meu fantasma, não a minha câmera
	var corpo: Node3D = horda.fantasma if is_instance_valid(horda.fantasma) else jogador
	b.encode_float(0, corpo.global_position.x)
	b.encode_float(4, corpo.global_position.y)
	b.encode_float(8, corpo.global_position.z)
	b.encode_half(12, wrapf(corpo.rotation.y, -PI, PI))
	b.encode_half(14, jogador.inclinacao())
	var v := jogador.velocity if horda.estado == HordaRede.Estado.VIVO else Vector3.ZERO
	b.encode_half(16, v.x)
	b.encode_half(18, v.z)
	var no_ar := horda.estado == HordaRede.Estado.VIVO and not jogador.is_on_floor()
	b[20] = horda.estado | (4 if jogador.agachado else 0) | (8 if no_ar else 0) | (16 if at.recarregando else 0) | Turbo.nivel(at.arma()) << 5
	b[21] = clampi(at.indice, 0, 255)
	b[22] = clampi(ceili(horda.vida_jogador / horda.vida_max * 255.0), 0, 255)
	b.encode_u32(23, main.progressao.pontos)
	b.encode_u32(27, at.abates)
	_estado.rpc(b)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _estado(b: PackedByteArray) -> void:
	var r: JogadorRemoto = remotos.get(multiplayer.get_remote_sender_id())
	if r == null or b.size() != 31:
		return
	r.receber({
		"pos": Vector3(b.decode_float(0), b.decode_float(4), b.decode_float(8)),
		"giro": b.decode_half(12), "mira": b.decode_half(14),
		"vel": Vector3(b.decode_half(16), 0, b.decode_half(18)),
		"estado": b[20] & 3, "agachado": b[20] & 4 != 0, "no_ar": b[20] & 8 != 0, "recarregando": b[20] & 16 != 0, "turbo": b[20] >> 5 & 3,
		"arma": b[21], "vida": b[22] / 255.0, "pontos": b.decode_u32(23), "abates": b.decode_u32(27)})


# ------------------------------------------------------------------ o que as armas mostram
## O Atirador avisa tudo que desenha e toca (Atirador._avisar); aqui junta o quadro num pacote só.
func _anotar_efeito(nome: String, dados: Array) -> void:
	if remotos.is_empty() or (nome == "som" and dados[0] in EfeitosAmigo.SO_MEUS):
		return
	var certo := nome in EfeitosAmigo.CERTOS or nome.begins_with("_fx_")
	var fila := _certos if certo else _enfeites
	if certo or fila.size() < MAX_ENFEITES:
		fila.append([nome, EfeitosAmigo.empacotar(dados)])


func _mandar_efeitos() -> void:
	if not _enfeites.is_empty():
		_efeitos.rpc(_enfeites)
		_enfeites = []
	if not _certos.is_empty():
		_efeitos_certos.rpc(_certos)
		_certos = []


@rpc("any_peer", "call_remote", "unreliable", 2)
func _efeitos(lista: Array) -> void:
	_mostrar_efeitos(multiplayer.get_remote_sender_id(), lista)


@rpc("any_peer", "call_remote", "reliable", 2)
func _efeitos_certos(lista: Array) -> void:
	_mostrar_efeitos(multiplayer.get_remote_sender_id(), lista)


func _mostrar_efeitos(id: int, lista: Array) -> void:
	var r: JogadorRemoto = remotos.get(id)
	if r == null or not r.chegou or not is_instance_valid(horda):
		return
	for e: Array in lista:
		r.efeitos.mostrar(e[0], e[1])


## O drone é um nó solto no mundo: vai a posição dele enquanto voa e cada bolinha que sai.
func _ver_drone(delta: float) -> void:
	var d: DroneEntrega = main.atirador.drone
	if not is_instance_valid(d):
		return
	if d != _drone:
		_drone = d
		d.bolinha.connect(func(pos: Vector3, dir: Vector3, alcance: float) -> void:
			if not remotos.is_empty():
				_bolinha.rpc(pos, dir, alcance))
		horda.ligar_rotas()  # no convidado: sem o mapa de caminhos o drone não acha ninguém atrás da parede
	_t_drone -= delta
	var voando := d.modelo.visible
	if remotos.is_empty() or (not voando and not _drone_voando) or (voando and _t_drone > 0.0):
		return
	_t_drone = 1.0 / DRONE_HZ
	_drone_voando = voando
	if voando:
		_drone_em.rpc(d.global_position, d.rotation.y, d.fase == DroneEntrega.Fase.CACANDO, d.bateria())
	else:
		_drone_pousou.rpc()


@rpc("any_peer", "call_remote", "unreliable_ordered", 5)
func _drone_em(pos: Vector3, giro: float, cacando: bool, carga: float) -> void:
	var r: JogadorRemoto = remotos.get(multiplayer.get_remote_sender_id())
	if r and is_instance_valid(main):
		r.pegar_drone(jogador).receber(true, pos, giro, cacando, carga)


@rpc("any_peer", "call_remote", "reliable", 5)
func _drone_pousou() -> void:
	var r: JogadorRemoto = remotos.get(multiplayer.get_remote_sender_id())
	if r and r.drone:
		r.drone.receber(false, Vector3.ZERO, 0.0, false, 0.0)


@rpc("any_peer", "call_remote", "unreliable", 5)
func _bolinha(pos: Vector3, dir: Vector3, alcance: float) -> void:
	var r: JogadorRemoto = remotos.get(multiplayer.get_remote_sender_id())
	if r and r.drone:
		r.drone.atirar_bolinha(pos, dir, alcance)


## O dono tira quem parou de responder; o convidado sai se quem parou foi o dono.
func _ver_silencio(delta: float) -> void:
	if not valendo:
		return
	for r: JogadorRemoto in remotos.values():
		if not r.chegou:
			continue
		r.silencio += minf(delta, 0.25)  # travada daqui não conta como silêncio de lá
		if r.silencio < SILENCIO:
			continue
		r.silencio = 0.0
		if dono():
			multiplayer.multiplayer_peer.disconnect_peer(r.id)
		elif r.id == 1:
			rede.cair("caiu")
			return


func nome_de(id: int) -> String:
	return String(rede.jogadores[id]["nome"]) if rede.jogadores.has(id) else "Alguém"


## Saiu da sala no meio do jogo (só o dono fica sabendo direto; ele avisa os outros).
func jogador_saiu(id: int, nome: String) -> void:
	_saiu.rpc(id, nome)


@rpc("authority", "call_local", "reliable")
func _saiu(id: int, nome: String) -> void:
	var r: JogadorRemoto = remotos.get(id)
	remotos.erase(id)
	_prontos.erase(id)
	if is_instance_valid(r):
		main.interativos.empurradores.erase(r)
		r.queue_free()
	if is_instance_valid(hud) and not acabou:
		hud.avisar("%s saiu da partida" % nome)


# ------------------------------------------------------------------ levantar um amigo
func amigo_caido_perto() -> JogadorRemoto:
	if horda.estado != HordaRede.Estado.VIVO:
		return null
	for r: JogadorRemoto in remotos.values():
		if r.caido() and r.global_position.distance_to(jogador.global_position) < DIST_LEVANTAR:
			return r
	return null


func _levantar(delta: float) -> void:
	var r := amigo_caido_perto()
	if r != levantando:
		levantando = r
		levantado = 0.0
	if r == null or menu_aberto or is_instance_valid(CurtoNaCara.meu) or not Input.is_physical_key_pressed(KEY_E):
		levantado = 0.0
		return
	levantado += delta / TEMPO_LEVANTAR
	if levantado >= 1.0:
		levantado = 0.0
		r.estado = HordaRede.Estado.VIVO  # não manda duas vezes; o próximo estado dele confirma
		_levantou.rpc_id(r.id)


@rpc("any_peer", "call_remote", "reliable")
func _levantou() -> void:
	horda.levantar_de(nome_de(multiplayer.get_remote_sender_id()))


# ------------------------------------------------------------------ começo e fim
@rpc("any_peer", "call_local", "reliable")
func _carreguei() -> void:
	if dono():
		_prontos[multiplayer.get_remote_sender_id()] = true


## Quem ainda está carregando (para o aviso na tela do dono).
func faltando() -> int:
	return maxi(rede.jogadores.size() - _prontos.size(), 0)


@rpc("authority", "call_local", "reliable")
func _valendo() -> void:
	valendo = true
	if is_instance_valid(horda):
		horda.esperando_inicio = false


func _ver_fim() -> void:
	if not valendo or acabou or not horda.jogadores_vivos().is_empty():
		return
	for r: JogadorRemoto in remotos.values():
		if not r.chegou:
			return  # ainda carregando: tem mais gente vindo
	var linhas: Array = []
	for id: int in rede.jogadores:
		var r: JogadorRemoto = remotos.get(id)
		linhas.append({"nome": nome_de(id), "pers": rede.jogadores[id]["pers"],
			"abates": r.abates if r else main.atirador.abates, "pontos": r.pontos if r else main.progressao.pontos})
	linhas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["abates"] > b["abates"])
	_fim.rpc(horda.onda, linhas)


@rpc("authority", "call_local", "reliable")
func _fim(onda: int, linhas: Array) -> void:
	acabou = true
	placar = linhas
	horda.onda = onda
	horda.esperando_inicio = true
	horda._travar(true)
	main.fechar_pausa()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.mostrar_fim()


# ------------------------------------------------------------------ criaturas
func _como_dono(delta: float) -> void:
	_ver_fim()
	if remotos.is_empty():
		return
	_t_criaturas -= delta
	if _t_criaturas <= 0.0:
		_t_criaturas = 1.0 / CRIATURAS_HZ
		_mandar_criaturas()
	_t_resumo -= delta
	if _t_resumo <= 0.0:
		_t_resumo = RESUMO
		var caixa: CaixaBitonet = main.loja.caixa
		_resumo.rpc(main.barricadas.contas(), caixa.ativo if caixa else -1)


func _mandar_criaturas() -> void:
	var b := PackedByteArray()
	b.resize(2 + horda.zumbis.size() * TAM_CRIATURA)
	b.encode_u16(0, horda.faltam)
	var o := 2
	for id: int in horda.zumbis:
		var z: Zumbi = horda.zumbis[id]
		b.encode_u16(o, id)
		b.encode_s16(o + 2, roundi(z.global_position.x * 100.0))
		b.encode_s16(o + 4, roundi(z.global_position.y * 100.0))
		b.encode_s16(o + 6, roundi(z.global_position.z * 100.0))
		b[o + 8] = roundi(wrapf(z.rotation.y, 0.0, TAU) / TAU * 255.0) & 255
		b[o + 9] = clampi(roundi(z.velocity.x * 10.0) + 128, 0, 255)
		b[o + 10] = clampi(roundi(z.velocity.z * 10.0) + 128, 0, 255)
		b[o + 11] = (1 if z._ataque >= 0.0 else 0) | (2 if z._escalando >= 0.0 else 0) | (4 if z.caido() else 0)
		b[o + 12] = ZumbiRemoto.mascara_soltos(z)
		# Em ondas altas a vida dos chefes passa de 65535: vai como fração (senão a fúria do Sargento começava antes nos convidados).
		var vida := z.vida
		if z.vida_max > 65535.0:
			vida = 65535.0 * z.vida / z.vida_max
		b.encode_u16(o + 13, clampi(ceili(vida), 0, 65535))
		o += TAM_CRIATURA
	_criaturas.rpc(b)


@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _criaturas(b: PackedByteArray) -> void:
	if not is_instance_valid(horda):
		return
	horda.faltam = b.decode_u16(0)
	for o in range(2, b.size() - TAM_CRIATURA + 1, TAM_CRIATURA):
		var z := horda.zumbis.get(b.decode_u16(o)) as ZumbiRemoto
		if z:
			var vida := float(b.decode_u16(o + 13))
			if z.vida_max > 65535.0:
				vida *= z.vida_max / 65535.0
			z.receber(Vector3(b.decode_s16(o + 2), b.decode_s16(o + 4), b.decode_s16(o + 6)) * 0.01,
				b[o + 8] / 255.0 * TAU, Vector3(b[o + 9] - 128, 0, b[o + 10] - 128) * 0.1,
				vida, b[o + 11], b[o + 12])


func nasceu(id: int, z: Zumbi, corre: bool) -> void:
	_nasceu.rpc(id, z.tipo, corre, z.global_position, z.rotation.y, z.vida)


@rpc("authority", "call_remote", "reliable")
func _nasceu(id: int, tipo: int, corre: bool, pos: Vector3, giro: float, vida: float) -> void:
	if is_instance_valid(horda):
		horda.nascer_remoto(id, tipo, corre, pos, giro, vida)


## A criatura que acabou de nascer é um chefe (ver ChefeSolto).
func virou_chefe(id: int, nome: String, vida: float) -> void:
	_virou_chefe.rpc(id, nome, vida)


@rpc("authority", "call_remote", "reliable")
func _virou_chefe(id: int, nome: String, vida: float) -> void:
	var z: Variant = horda.zumbis.get(id) if is_instance_valid(horda) else null
	if is_instance_valid(z):
		(z as ZumbiRemoto).virar_chefe(nome, vida)


## O chefe (ou o Ramal, ou o Gotejador) começou um golpe: cada PC mostra e confere se pegou no próprio jogador.
func golpe_chefe(id: int, golpe: String, v: Vector3) -> void:
	_golpe_chefe.rpc(id, golpe, v)


@rpc("authority", "call_remote", "reliable")
func _golpe_chefe(id: int, golpe: String, v: Vector3) -> void:
	var z: Variant = horda.zumbis.get(id) if is_instance_valid(horda) else null
	if is_instance_valid(z) and golpe in ["escudo_no", "cura_no"]:
		EscudoNo.de_longe(z, golpe, v)
	elif is_instance_valid(z) and (z as Zumbi).has_node("Chefe"):
		((z as Zumbi).get_node("Chefe") as ChefeSolto).comecar(golpe, v)
	elif is_instance_valid(z) and (z as Zumbi).fone:
		(z as Zumbi).fone.de_longe(golpe, v)
	elif is_instance_valid(z) and (z as Zumbi).gosma:
		(z as Zumbi).gosma.comecar(golpe, v)
	elif is_instance_valid(z) and (z as Zumbi).conexao:
		if golpe == "bote":
			(z as Zumbi).conexao.armar_bote(v)
		elif golpe in ["cara", "solta"]:
			(z as Zumbi).conexao.cara.de_longe(golpe, v)
		else:
			(z as Zumbi).conexao.de_longe(v)


func morreu(id: int, membros: int) -> void:
	_morreu.rpc(id, membros)


@rpc("authority", "call_remote", "reliable")
func _morreu(id: int, membros: int) -> void:
	if not is_instance_valid(horda):
		return
	var z: Variant = horda.zumbis.get(id)
	horda.zumbis.erase(id)
	if is_instance_valid(z):
		horda.lembrar_morto(id, z)
		(z as ZumbiRemoto).morrer_de_longe(membros)


## O que as minhas armas fizeram numa criatura do dono (ver ZumbiRemoto).
func golpe(id: int, g: Dictionary) -> void:
	_golpe.rpc_id(1, id, g)


@rpc("any_peer", "call_remote", "reliable")
func _golpe(id: int, g: Dictionary) -> void:
	if dono() and is_instance_valid(horda):
		horda.golpe_de(multiplayer.get_remote_sender_id(), id, g)


## A criatura foi plugada pelo chicote de "quem" (ver ServicoChicote): os convidados põem a roupa nela.
func mudou_de_lado(id: int, modo: int, nivel: int, quem: int) -> void:
	_mudou_de_lado.rpc(id, modo, nivel, quem)


@rpc("authority", "call_remote", "reliable")
func _mudou_de_lado(id: int, modo: int, nivel: int, quem: int) -> void:
	var z: Variant = horda.zumbis.get(id) if is_instance_valid(horda) else null
	if is_instance_valid(z) and not (z as Zumbi).morto:
		ServicoChicote.comecar(z, modo, nivel, quem)


## A criatura morreu no PC do dono com o golpe de um convidado que ainda não sabia: os pontos são dele.
func dar_abate(id: int) -> void:
	_abate.rpc_id(id)


@rpc("authority", "call_remote", "reliable")
func _abate() -> void:
	main.atirador.abates += 1
	main.progressao.dar_pontos(Progressao.PONTOS_ABATE)


func ferir(id: int, dano: float, criatura: int) -> void:
	_ferir.rpc_id(id, dano, criatura)


@rpc("authority", "call_remote", "reliable")
func _ferir(dano: float, criatura: int) -> void:
	if not is_instance_valid(horda):
		return
	var z: Variant = horda.zumbis.get(criatura)
	horda.levar(dano, z if is_instance_valid(z) else null)


func onda_comecou(n: int, quantas: int) -> void:
	_onda.rpc(n, quantas)


@rpc("authority", "call_local", "reliable")
func _onda(n: int, quantas: int) -> void:
	if is_instance_valid(horda):
		horda.comecou_onda(n, quantas)


# ------------------------------------------------------------------ mapa: portas, janelas e caixa
func abri_porta(k: int) -> void:
	_porta.rpc(k)


@rpc("any_peer", "call_remote", "reliable")
func _porta(k: int) -> void:
	if not is_instance_valid(main):
		return
	var quem := multiplayer.get_remote_sender_id()
	(main.progressao as ProgressaoRede).abrir_de_longe(k, quem)
	if k >= 0 and k < main.progressao.portas.size():
		hud.avisar("%s abriu %s" % [nome_de(quem), main.progressao.portas[k]["area"]])


func mexi_janela(k: int, prega: bool) -> void:
	_janela.rpc(k, prega)


@rpc("any_peer", "call_remote", "reliable")
func _janela(k: int, prega: bool) -> void:
	# arrancar tábua é só com o dono
	if is_instance_valid(main) and (prega or multiplayer.get_remote_sender_id() == 1):
		(main.barricadas as BarricadasRede).mexer_de_longe(k, prega)


@rpc("authority", "call_remote", "reliable")
func _resumo(tabuas: PackedByteArray, bau: int) -> void:
	if not is_instance_valid(main):
		return
	(main.barricadas as BarricadasRede).corrigir(tabuas)
	var c: CaixaBitonet = main.loja.caixa
	if c == null or bau == c.ativo or bau >= c.baus.size() or c.estado != "pronta":
		return
	if c.ativo >= 0:
		(c.baus[c.ativo]["mat"] as ShaderMaterial).set_shader_parameter("flash", 0.0)
	c.ativo = bau
	c._colocar_feixe()
	c._atualizar_ativos()


## A Caixa da Bitonet fica no mesmo lugar para todos, mas cada um abre a sua. Só o dono muda a caixa
## de lugar, contando as aberturas de todo mundo.
func _ver_caixa() -> void:
	var c: CaixaBitonet = main.loja.caixa
	if c == null:
		return
	c.aberturas = 0
	if c.aberturas_total > _caixas_antes:
		_caixas_antes = c.aberturas_total
		_abri_caixa.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _abri_caixa() -> void:
	if not dono() or not is_instance_valid(main) or main.loja.caixa == null:
		return
	var c: CaixaBitonet = main.loja.caixa
	c.aberturas += 1
	if c.aberturas >= CaixaBitonet.ABERTURAS and c.estado == "pronta" and c.baus.size() > 1:
		# espera a roleta de quem abriu terminar antes de sumir com a caixa
		get_tree().create_timer(CaixaBitonet.TEMPO_GIRO + CaixaBitonet.TEMPO_PEGAR).timeout.connect(func() -> void:
			if is_instance_valid(c) and c.aberturas >= CaixaBitonet.ABERTURAS and c.estado == "pronta":
				c._mudar_de_lugar())
