class_name Missao
extends Node
## Missão do térreo expandido (etapa 2): os 8 passos da rota em ordem, por cima das ondas sem fim.
## Os passos são objetos de cena com rótulo "terreo_N" (dados/dialogos/terreo_N.txt). Só o passo
## atual pode ser usado; os outros ficam ocultos. Também cuida de:
## - energia: antes do gerador (passo 4) a luz do mapa fica fraca e perks/Pack-a-Punch não funcionam;
## - defesa do gerador (segurar alguns segundos com mais criaturas);
## - chefes provisórios: Encarregado no Galpão (libera o passo 5) e Nó Fantasma na Arena (passo 7);
## - cartão do Encarregado: abre o portão Galpão > Pátio RODADAS_CARTAO ondas depois da vitória;
## - portões da história (não se compram: abrem pela missão);
## - fuga pelo elevador (passo 8): aguentar 90 s no Retorno e vencer.

signal passo_mudou(n: int)
signal energia_mudou(ligada: bool)
signal venceu

const ModelosArena = preload("res://scripts/modelos_arena.gd")
const ModelosRetorno = preload("res://scripts/modelos_retorno.gd")
const PREFIXO := "terreo_"
const TOTAL := 8
const BRILHO_SEM_ENERGIA := 0.8
const DEFESA_GERADOR := 30.0
const TEMPO_ELEVADOR := 90.0
const ZONA_FUGA := "Retorno"
## Segundos sem onda depois de vencer um chefe.
const TREGUA_CHEFE := 15.0
## Texto do adesivo de objetivo de cada passo.
const TEXTOS := {
	1: "Atender o SOS no Salão",
	2: "Ler o registro da Recepção",
	3: "Sintonizar o retransmissor do Estúdio",
	4: "Religar o gerador do NOC",
	5: "Passar o cartão no portão do Galpão",
	6: "Instalar o módulo no portão da Arena",
	7: "Libertar a Pong na Arena das Antenas",
	8: "Chamar o elevador no Retorno",
}
## Onda mínima para cada passo poder ser usado (antes disso o passo fica trancado e o adesivo
## diz "Sobreviva até a onda N"). Sem isso a missão acabava em 5 a 10 minutos (Jobiss, 16/12).
## Alvo: chegar no elevador perto da onda 15, uns 40 minutos. Números a calibrar.
const ONDA_MINIMA := {1: 0, 2: 3, 3: 5, 4: 7, 5: 9, 6: 11, 7: 13, 8: 15}
## O cartão do Encarregado só passa no portão quando começa a 2ª onda depois da vitória.
const RODADAS_CARTAO := 2
## Portões da história: [zona, zona, passo que abre, aviso enquanto trancado].
const PORTOES := [
	["Início", "Estúdio", 2, "leia o registro do plantão na Recepção"],
	["Galpão", "Pátio", 5, "o portão só abre com o cartão do Encarregado"],
	["Pátio", "Arena", 6, "falta instalar o módulo no portão"],
	["Galpão", "Arena", 6, "trancado pelo outro lado"],
	["Arena", "Retorno", 7, "o Nó Fantasma tranca a passagem"],
]
## Portas pagas que ficam trancadas até um passo e depois voltam a ser compradas com pontos.
## A Recepção > Pátio dava a volta no portão do Galpão: o Pátio abria antes do Encarregado.
const TRANCADAS_ATE := [
	["Recepção", "Pátio", 5, "o Pátio está isolado: o portão do Galpão abre com o cartão do Encarregado"],
]
## Chefes provisórios (etapa 4 troca pelos de verdade): tipo, vida x, onde nasce, nome.
## volta: onde o jogador levanta se cair na luta (dentro da sala, longe do chefe).
const CHEFES := {
	"encarregado": {"tipo": ModeloZumbi.Tipo.PESADO, "vida": 24.0, "pos": Vector3(52, 0, 24), "nome": "ENCARREGADO", "zona": "Galpão", "volta": Vector3(43, 0.1, 22)},
	"no_fantasma": {"tipo": ModeloZumbi.Tipo.GOTEJADOR, "vida": 42.0, "pos": Vector3(76, 0.5, 27), "nome": "NÓ FANTASMA", "zona": "Arena", "volta": Vector3(67, 0.1, 22)},
}

var cenas: Cenas
var horda: Horda
var progressao: Progressao
var jogador: Jogador
var construtor: Construtor

var ativa := false
var passo := 1
var energia := false
## Texto do objetivo agora (o HUD lê).
var objetivo := ""
## Segundos que faltam (defesa do gerador / elevador); -1 = sem contagem.
var contagem := -1.0
var vitoria := false
## Brilho da luz agora (luz_brilho do shader; o RenderingServer não deixa ler de volta no jogo).
var brilho := 1.0
## "": nada; "defesa": segurando o gerador; "encarregado"/"no_fantasma": chefe vivo; "fuga": elevador vindo.
var fase := ""

var _alvos: Dictionary = {}  # n -> alvo do Cenas
var _portoes: Array = []  # [porta, passo]
var _trancadas: Array = []  # [porta, passo]: voltam a ser pagas no passo
var _chefe: Zumbi
var _chefe_nome := ""
var _chefe_no: Chefes
var _chefes_mortos: Dictionary = {}
## Luta de chefe: começa quando o jogador entra na zona do chefe (a horda para e a arena fecha).
var em_luta := false
## Vida (0..1) do começo da fase em que o jogador caiu: o chefe volta dali.
var _fase_salva: Dictionary = {}
var _barreiras: Array[Node3D] = []
var _qte: Qte
var _t_reforco := 0.0
var _marcador: Label3D
var _hud: Control
var _fonte := SystemFont.new()
var ambiente: AmbienteTerreo
var musica: MusicaTerreo


## Tem missão neste mapa? (objetos de cena terreo_1 .. terreo_8)
static func tem_missao(c: Construtor) -> bool:
	var achou := {}
	for d in c.pecas:
		var r := String(d.get("rotulo", ""))
		if String(d["id"]) == "objeto_cena" and r.begins_with(PREFIXO):
			achou[r] = true
	return achou.size() >= TOTAL


func ligar(c: Construtor, j: Jogador, cn: Cenas, h: Horda, prog: Progressao, hud: CanvasLayer) -> void:
	construtor = c
	jogador = j
	cenas = cn
	horda = h
	progressao = prog
	for a in cenas.alvos:
		var id := String(a["id"])
		if id.begins_with(PREFIXO) and id.substr(PREFIXO.length()).is_valid_int():
			_alvos[int(id.substr(PREFIXO.length()))] = a
	if _alvos.size() < TOTAL:
		return
	ativa = true
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700
	for g in PORTOES:
		var p := progressao.porta_entre(g[0], g[1])
		if p.is_empty():
			push_warning("Missão: sem porta entre %s e %s" % [g[0], g[1]])
			continue
		p["missao"] = true
		p["dica"] = g[3]
		_portoes.append([p, int(g[2])])
	for g in TRANCADAS_ATE:
		var p := progressao.porta_entre(g[0], g[1])
		if p.is_empty() or p["aberta"]:
			continue
		p["missao"] = true
		p["dica"] = g[3]
		_trancadas.append([p, int(g[2])])
	cenas.cena_acabou.connect(_ao_acabar_cena)
	cenas.cena_comecou.connect(_ao_comecar_cena)
	horda.esperando_inicio = true  # a 1ª onda espera o SOS (passo 1)
	horda.caiu.connect(_ao_cair)
	horda.onda_mudou.connect(func(_n: int) -> void:
		_atualizar_alvo()
		_atualizar_cartao(true))
	_marcador = Label3D.new()
	_marcador.name = "MarcadorObjetivo"
	_marcador.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marcador.no_depth_test = true
	_marcador.fixed_size = true
	_marcador.pixel_size = 0.0011
	_marcador.font = _fonte
	_marcador.font_size = 30
	_marcador.outline_size = 10
	_marcador.modulate = Color("#F7D154")
	_marcador.outline_modulate = Color("#211C2B")
	_marcador.render_priority = 10
	add_child(_marcador)
	_hud = HudMissao.new()
	_hud.name = "Objetivo"
	_hud.missao = self
	hud.add_child(_hud)
	_qte = Qte.new()
	hud.add_child(_qte)
	ambiente = AmbienteTerreo.new()
	ambiente.name = "Ambiente"
	add_child(ambiente)
	ambiente.ligar(self)
	musica = MusicaTerreo.new()
	musica.name = "Musica"
	add_child(musica)
	musica.ligar(self)
	_preparar_luzes_noc()
	_preparar_reles()
	_preparar_elevador()
	_preparar_leitor()
	_mostrar_encaixe(false)
	definir_energia(false)
	_ir_para(1)


func desligar() -> void:
	_brilho(1.0)
	if na_cutscene and is_instance_valid(cenas) and is_instance_valid(cenas.atirador):
		cenas.atirador.maos_ocupadas = false  # a arma volta depois da cena do elevador
	na_cutscene = false
	_abrir_arena()
	em_luta = false
	if is_instance_valid(_qte):
		_qte.cancelar()
		_qte.queue_free()
	for n in get_tree().get_nodes_in_group("palete_chefe"):
		n.queue_free()
	if horda:
		horda.esperando_inicio = false
		if horda.pausada:
			horda.pausar(false)
	for i in _encaixes:
		if int(i) < construtor._nos.size():
			construtor._refazer_no(int(i))
	_encaixes.clear()
	for l in _luzes_antena:
		if is_instance_valid(l):
			l.queue_free()
	_luzes_antena.clear()
	for r in _reles:
		if int(r["i"]) < construtor._nos.size():
			construtor._refazer_no(int(r["i"]))
		if is_instance_valid(r["rotulo"]):
			r["rotulo"].queue_free()
	_reles.clear()
	for i in _elevador_nos:
		if int(i) < construtor._nos.size():
			construtor._refazer_no(int(i))
	_elevador_nos.clear()
	if is_instance_valid(_visor):
		_visor.queue_free()
	if is_instance_valid(ping):
		ping.queue_free()
	if is_instance_valid(leitor):
		leitor.queue_free()
	if is_instance_valid(_mao_cartao):
		_mao_cartao.queue_free()
	if onda_cartao > 0 and _alvos.has(5) and _alvos[5].has("i"):
		construtor._refazer_no(int(_alvos[5]["i"]))
	onda_cartao = -1
	for l in _luzes_noc:
		if int(l["i"]) < construtor._nos.size():
			construtor._refazer_no(int(l["i"]))
	_luzes_noc.clear()
	if is_instance_valid(_hud):
		_hud.queue_free()
	ativa = false


func definir_energia(ligada: bool) -> void:
	energia = ligada
	if not ligada:
		_brilho(BRILHO_SEM_ENERGIA)
	else:
		# as luzes voltam em degraus, como um gerador pegando
		var tw := create_tween()
		for b in [0.85, 0.65, 1.0]:
			tw.tween_method(_brilho, brilho, b, 0.35)
			tw.tween_interval(0.15)
	_luzes_noc_acesas(ligada)
	energia_mudou.emit(ligada)


# ------------------------------------------------------------------ sequência de luz do NOC
## Luminárias do NOC: apagadas sem energia; quando o gerador pega, acendem uma a uma de 0,15 em
## 0,15 s, da mais longe do gerador (a porta) até ele.
const PASSO_LUZ_NOC := 0.15
const COR_LUZ_APAGADA := Color("#3A3550")
var _luzes_noc: Array = []  # {"i", "malhas": [[MeshInstance3D, Material]]}


func _preparar_luzes_noc() -> void:
	_luzes_noc.clear()
	var zona := Rect2()
	var gerador := Vector3.INF
	for i in construtor.pecas.size():
		var d: Dictionary = construtor.pecas[i]
		if d["id"] == "marcador_zona" and String(d.get("rotulo", "")) == "Servidores":
			var sx := float(d["sx"])
			var sz := float(d["sz"])
			zona = Rect2(float(d["x"]) - sx, float(d["z"]) - sz, sx * 2.0, sz * 2.0)
		elif d["id"] == "gerador_noc":
			gerador = construtor._nos[i].global_position
	if zona.size == Vector2.ZERO:
		return
	if gerador == Vector3.INF and _alvos.has(4):
		gerador = _alvos[4]["pos"]
	var lista: Array = []
	for i in construtor.pecas.size():
		var d: Dictionary = construtor.pecas[i]
		if d["id"] != "luz_quadrada" or not zona.has_point(Vector2(float(d["x"]), float(d["z"]))):
			continue
		var no: Node3D = construtor._nos[i]
		construtor.soltar_malhas(no)
		var malhas: Array = []
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).has_meta("tela"):
				malhas.append([mi, (mi as MeshInstance3D).material_override])
		var dist := Vector2(no.global_position.x - gerador.x, no.global_position.z - gerador.z).length()
		lista.append({"i": i, "malhas": malhas, "dist": dist})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["dist"] > b["dist"])
	_luzes_noc = lista


func _luzes_noc_acesas(acesas: bool) -> void:
	var apagada := Catalogo.material(COR_LUZ_APAGADA)
	for k in _luzes_noc.size():
		var l: Dictionary = _luzes_noc[k]
		if not acesas:
			for par in l["malhas"]:
				(par[0] as MeshInstance3D).material_override = apagada
			continue
		var tw := create_tween()
		tw.tween_interval(k * PASSO_LUZ_NOC)
		tw.tween_callback(func() -> void:
			for par in l["malhas"]:
				if is_instance_valid(par[0]):
					(par[0] as MeshInstance3D).material_override = par[1])


## Quantas luminárias do NOC já estão acesas (para os testes).
func luzes_noc_acesas() -> int:
	var n := 0
	for l in _luzes_noc:
		if not l["malhas"].is_empty() and (l["malhas"][0][0] as MeshInstance3D).material_override == l["malhas"][0][1]:
			n += 1
	return n


func _brilho(v: float) -> void:
	brilho = v
	RenderingServer.global_shader_parameter_set("luz_brilho", v)


## Vai para o passo n: só ele fica visível para usar.
func _ir_para(n: int) -> void:
	passo = n
	for k in _alvos:
		(_alvos[k] as Dictionary)["oculto"] = true
	_atualizar_alvo()
	passo_mudou.emit(n)


## O passo atual só pode ser usado quando nada está segurando (chefe vivo, defesa, fuga).
func _atualizar_alvo() -> void:
	var livre := fase == "" and not vitoria and onda_ok()
	if passo == 5 and not _chefes_mortos.has("encarregado"):
		livre = false
	if passo == 7 and not _chefes_mortos.has("no_fantasma"):
		livre = false
	if _alvos.has(passo):
		(_alvos[passo] as Dictionary)["oculto"] = not livre
	_atualizar_texto()


## A onda atual já deixa usar o passo atual?
func onda_ok() -> bool:
	if passo == 5 and onda_cartao > 0:
		return rodadas_cartao() <= 0
	return horda.onda >= int(ONDA_MINIMA.get(passo, 1))


func _atualizar_texto() -> void:
	if vitoria:
		objetivo = "Você escapou com o Ping e a Pong!"
		return
	match fase:
		"defesa":
			objetivo = "Segure o gerador"
		"encarregado":
			objetivo = "Derrote o Encarregado" if em_luta else "Entre no Galpão: o Encarregado está esperando"
		"no_fantasma":
			if not em_luta:
				objetivo = "Entre na Arena das Antenas"
			elif is_instance_valid(_chefe) and _chefe.escudo:
				var livres := PackedStringArray()
				for r in _reles:
					if not r["ligado"]:
						livres.append(String(r["nome"]))
				objetivo = "Derrube o escudo: ligue o relé %s" % " ou ".join(livres)
			elif is_instance_valid(_chefe_no) and _chefe_no.golpe == "final":
				objetivo = "Puxe a Pong para fora (E no pedestal)"
			elif is_instance_valid(_chefe_no) and _chefe_no.luta != null and _chefe_no.luta.janela > 0.0:
				objetivo = "Atire! O escudo volta em %d s" % ceili(_chefe_no.luta.janela)
			else:
				objetivo = "Derrote o Nó Fantasma"
		"fuga":
			objetivo = "Aguente até o elevador chegar (fique no Retorno)"
		_:
			objetivo = TEXTOS.get(passo, "")
			if passo == 5 and onda_cartao > 0 and not onda_ok():
				objetivo = "O cartão libera o portão em %s" % _em_rodadas()
			elif not onda_ok():
				objetivo = "Sobreviva até a onda %d" % int(ONDA_MINIMA.get(passo, 1))
			elif passo == 7 and not _chefes_mortos.has("no_fantasma"):
				objetivo = "Entre na Arena das Antenas"


## Conversa começou: a horda congela até ela acabar.
func _ao_comecar_cena(id: String) -> void:
	horda.pausar(true)
	if id == PREFIXO + "5":
		_passar_cartao()


func _ao_acabar_cena(id: String) -> void:
	if id == CENA_FIM and despedida == "cabine":
		_pong_sai.call_deferred()
		return
	# cenas emendadas: só solta quando não tem mais diálogo aberto
	(func() -> void:
		if cenas.atual == "" and horda.pausada:
			horda.pausar(false)
			horda.respiro()).call_deferred()
	if id == PREFIXO + "1":
		horda.esperando_inicio = false
		horda.respiro()
	if not id.begins_with(PREFIXO):
		return
	var n := int(id.substr(PREFIXO.length()))
	if n != passo:
		return
	for g in _portoes:
		if int(g[1]) == n:
			progressao.abrir_pela_missao(g[0])
	for g in _trancadas:
		if int(g[1]) == n:
			g[0]["missao"] = false  # vira porta paga comum (atalho de volta)
			g[0].erase("dica")
	match n:
		6:
			_mostrar_encaixe(true)
		4:
			definir_energia(true)
			fase = "defesa"
			contagem = DEFESA_GERADOR
			_t_reforco = 1.0
			horda._anunciar("Energia! Segure o gerador")
		8:
			fase = "fuga"
			contagem = TEMPO_ELEVADOR
			_t_reforco = 1.0
			horda._anunciar("O elevador está vindo!")
			_estado_elevador(1)
	if n < TOTAL:
		_ir_para(n + 1)
	else:
		_atualizar_alvo()


func _process(delta: float) -> void:
	if not ativa or not is_instance_valid(jogador):
		return
	match fase:
		"defesa":
			contagem -= delta
			_reforcos(delta, 2.2)
			if contagem <= 0.0:
				contagem = -1.0
				fase = ""
				_chamar_chefe("encarregado")
		"fuga":
			contagem -= delta
			_reforcos(delta, 1.1)
			if contagem <= 0.0:
				contagem = -1.0
				fase = ""
				if progressao.zona_em(jogador.global_position) == ZONA_FUGA:
					_vencer()
				else:
					horda._anunciar("O elevador foi embora sem você")
					_estado_elevador(0)
					_ir_para(TOTAL)
		"encarregado", "no_fantasma":
			if is_instance_valid(_chefe) and _chefe.morto:
				_chefes_mortos[fase] = true
				_acabar_luta(true)
				if fase == "encarregado":
					_receber_cartao()
				elif fase == "no_fantasma":
					# a Pong volta a si na tela e some num brilho; aí o Ping aparece no pedestal
					get_tree().create_timer(ESPERA_PING, true, false, true).timeout.connect(soltar_ping)
				horda._anunciar("%s derrotado!" % String(CHEFES[fase]["nome"]).capitalize())
				progressao.dar_pontos(1000)
				_chefe = null
				fase = ""
				_atualizar_alvo()
			elif is_instance_valid(_chefe) and _chefe.is_queued_for_deletion():
				pass  # o chefe da luta perdida some neste quadro: começar com ele deixava os portões fechados
			elif not is_instance_valid(_chefe) and horda._caido <= 0.0:
				_nascer_chefe(fase)  # o jogador caiu e as criaturas sumiram: o chefe volta
			elif is_instance_valid(_chefe) and progressao.zona_em(_chefe.global_position) != CHEFES[fase]["zona"]:
				_chefe.global_position = CHEFES[fase]["pos"]  # nunca fica fora da arena dele
				_chefe.velocity = Vector3.ZERO
			elif is_instance_valid(_chefe) and not em_luta and is_instance_valid(_chefe_no) \
					and horda._caido <= 0.0 and progressao.zona_jogador == CHEFES[fase]["zona"]:
				_comecar_luta()
	# o Nó Fantasma acorda quando o jogador entra na Arena
	if passo == 7 and fase == "" and onda_ok() and not _chefes_mortos.has("no_fantasma") \
			and progressao.zona_jogador == CHEFES["no_fantasma"]["zona"]:
		_chamar_chefe("no_fantasma")
	_atualizar_reles()
	_pulsar_antena()
	if is_instance_valid(_visor):
		_visor.text = ("%02d" % ceili(maxf(contagem, 0.0))) if fase == "fuga" else ("T" if vitoria else "--")
	if fase != "":
		_atualizar_texto()
	_mover_marcador()


func _mover_marcador() -> void:
	var alvo := Vector3.ZERO
	var tem := false
	if fase in ["encarregado", "no_fantasma"] and is_instance_valid(_chefe):
		# no Nó Fantasma o monitor avisa o próximo golpe: a seta fica acima dele, sem tapar
		alvo = _chefe.global_position + Vector3.UP * (4.6 if fase == "no_fantasma" else 2.6)
		if _chefe_no and _chefe_no.luta and not _chefe_no.luta.copias.is_empty():
			alvo = CHEFES[fase]["pos"] + Vector3.UP * 4.6  # não entrega qual é o verdadeiro
		if fase == "no_fantasma" and em_luta and _chefe.escudo:
			# com escudo a seta mostra o relé pronto mais perto
			var melhor := INF
			for r in _reles:
				var d: float = (r["pos"] as Vector3).distance_to(jogador.global_position)
				if not r["ligado"] and d < melhor:
					melhor = d
					alvo = (r["pos"] as Vector3) + Vector3.UP * 2.7
		tem = true
	elif not vitoria and fase == "" and _alvos.has(passo):
		var a: Dictionary = _alvos[passo]
		if not a.get("oculto", false):
			alvo = (a["pos"] as Vector3) + Vector3.UP * 0.6
			tem = true
		elif passo == 7 and onda_ok():
			alvo = CHEFES["no_fantasma"]["pos"] + Vector3.UP * 2.0
			tem = true
	if is_instance_valid(_chefe_no) and _chefe_no.golpe == "final" and fase == "encarregado":
		tem = false  # cena final: nada na frente dele
	_marcador.visible = tem
	if tem:
		_marcador.global_position = alvo
		_marcador.text = "▼\n%d m" % roundi(alvo.distance_to(jogador.global_position))


## Mais criaturas enquanto segura o gerador ou espera o elevador.
func _reforcos(delta: float, intervalo: float) -> void:
	if not horda.ligada or horda._caido > 0.0:
		return
	_t_reforco -= delta
	if _t_reforco > 0.0:
		return
	_t_reforco = intervalo
	if horda.vivos.size() >= Horda.MAX_VIVOS:
		return
	var ponto := horda._escolher_ponto(6.0)
	if ponto.is_empty():
		return
	var t := horda._sortear_tipo()
	horda.nascer(t[0], t[1] or randf() < 0.4, ponto["pos"], ponto.get("giro", 0.0))


func _chamar_chefe(qual: String) -> void:
	fase = qual
	_nascer_chefe(qual)
	if qual == "encarregado":
		horda._anunciar("O Encarregado espera no Galpão")
	_atualizar_alvo()


## O jogador entrou na zona do chefe: a onda vai embora, as portas da zona fecham, o tempo fica
## lento um instante com o nome dele na tela e o chefe acorda.
func _comecar_luta() -> void:
	em_luta = true
	horda.comecar_luta(_chefe)
	_fechar_arena(String(CHEFES[fase]["zona"]))
	_chefe_no.acordar()
	horda._anunciar(_chefe_nome)
	if not Qte.ativo:
		Engine.time_scale = 0.35
		get_tree().create_timer(1.2, true, false, true).timeout.connect(func() -> void:
			if not Qte.ativo:
				Engine.time_scale = 1.0)
	_atualizar_alvo()


## Fim da luta (venceu) ou queda (venceu = false): portas abrem e a onda volta depois de uma trégua.
func _acabar_luta(venceu: bool) -> void:
	if venceu:
		_fase_salva.erase(fase)
		Engine.time_scale = 0.3  # câmera lenta no golpe que vence
		get_tree().create_timer(1.0, true, false, true).timeout.connect(func() -> void:
			if not Qte.ativo:
				Engine.time_scale = 1.0)
	em_luta = false
	horda.acabar_luta(TREGUA_CHEFE if venceu else 0.0)
	_abrir_arena()


## Barreiras nas portas da zona (todas as porta_paga com um lado dentro dela).
func _fechar_arena(zona: String) -> void:
	_abrir_arena()
	for pt in progressao.portas:
		var d: Dictionary = construtor.pecas[int(pt["i"])]
		var no: Node3D = pt["no"]
		var giro := deg_to_rad(float(d.get("giro", 0.0)))
		var normal := Basis(Vector3.UP, giro) * Vector3(0, 0, 1)
		var pos := Vector3(float(d["x"]), float(d["y"]), float(d["z"]))
		if progressao.zona_em(pos + normal * 1.2) != zona and progressao.zona_em(pos - normal * 1.2) != zona:
			continue
		var largura := 2.0 * float(d.get("sx", 1.0)) + 0.2  # a porta paga tem 2 m × sx de largura
		var b := StaticBody3D.new()
		b.name = "BarreiraChefe"
		b.collision_layer = 1
		b.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(largura, 3.2, 0.3)
		cs.shape = bx
		cs.position = Vector3(0, 1.6, 0)
		b.add_child(cs)
		# portão de aço que desce do alto da porta: lâminas, faixa zebrada embaixo e giroflex
		var cortina := Node3D.new()
		cortina.name = "Cortina"
		cortina.position = Vector3(0, ALTURA_BARREIRA, 0)
		b.add_child(cortina)
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(largura, ALTURA_BARREIRA)
		mi.mesh = qm
		mi.position = Vector3(0, -ALTURA_BARREIRA * 0.5, 0)
		mi.material_override = _material_barreira()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter("largura", largura)
		cortina.add_child(mi)
		var lampada := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.34, 0.2, 0.34)
		lampada.mesh = lm
		lampada.position = Vector3(0, ALTURA_BARREIRA + 0.12, 0)
		lampada.material_override = _material_giroflex()
		lampada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(lampada)
		add_child(b)
		b.global_position = pos
		b.rotation.y = giro
		_barreiras.append(b)
	for b in _barreiras:
		var c: Node3D = b.get_node("Cortina")
		c.scale = Vector3(1, 0.01, 1)
		c.create_tween().tween_property(c, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _abrir_arena() -> void:
	for b in _barreiras:
		if is_instance_valid(b):
			b.queue_free()
	_barreiras.clear()


const ALTURA_BARREIRA := 3.0
static var _mat_barreira: ShaderMaterial
static var _mat_giroflex: ShaderMaterial

## Portão de aço no estilo HQ: lâminas cinza-lilás com risco de nanquim, contorno grosso,
## faixa zebrada amarela/nanquim embaixo. Opaco (mais barato que transparente).
static func _material_barreira() -> ShaderMaterial:
	if _mat_barreira:
		return _mat_barreira
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
instance uniform float largura = 2.0;
const vec3 TINTA = vec3(0.13, 0.11, 0.17);
const vec3 ACO = vec3(0.62, 0.59, 0.74);
const vec3 ACO_ESCURO = vec3(0.47, 0.44, 0.59);
const vec3 AMARELO = vec3(0.95, 0.77, 0.42);
void fragment() {
	float alt = 3.0;
	vec2 m = vec2(UV.x * largura, (1.0 - UV.y) * alt);  // metros, y de baixo para cima
	float borda = min(min(m.x, largura - m.x), alt - m.y);
	// lâminas de 0,25 m: meia lâmina mais escura e um risco de nanquim entre elas
	float l = fract(m.y / 0.25);
	vec3 cor = mix(ACO, ACO_ESCURO, step(0.55, l));
	cor = mix(cor, vec3(0.85, 0.82, 0.93), step(0.08, l) * (1.0 - step(0.16, l)));
	cor = mix(cor, TINTA, 1.0 - step(0.035, l));
	// faixa zebrada embaixo
	if (m.y < 0.5) {
		float z = step(0.5, fract((m.x + m.y) / 0.36));
		cor = mix(AMARELO, TINTA, z);
	}
	if (abs(m.y - 0.5) < 0.035) cor = TINTA;
	// contorno grosso nas laterais e no alto
	cor = mix(cor, TINTA, 1.0 - step(0.07, borda));
	ALBEDO = cor;
}
"""
	_mat_barreira = ShaderMaterial.new()
	_mat_barreira.shader = sh
	return _mat_barreira


## Luz vermelha piscando em cima do portão (piscar no shader, sem script).
static func _material_giroflex() -> ShaderMaterial:
	if _mat_giroflex:
		return _mat_giroflex
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() {
	float p = 0.5 + 0.5 * sin(TIME * 7.0);
	ALBEDO = mix(vec3(0.45, 0.08, 0.12), vec3(1.0, 0.3, 0.32), p);
}
"""
	_mat_giroflex = ShaderMaterial.new()
	_mat_giroflex.shader = sh
	return _mat_giroflex


## Barra de vida do chefe: onde as fases mudam (0..1).
func marcas_chefe() -> Array:
	match fase:
		"encarregado":
			return Chefes.LIMIARES
		"no_fantasma":
			return Chefes.LIMIARES
	return []


func _nascer_chefe(qual: String) -> void:
	var c: Dictionary = CHEFES[qual]
	_chefe = horda.nascer(int(c["tipo"]), false, c["pos"], 0.0)
	_chefe.vida_max *= float(c["vida"])
	_chefe.vida = _chefe.vida_max
	_chefe_nome = String(c["nome"])
	_chefe_no = Chefes.vestir(_chefe, qual, horda)
	_chefe_no.missao = self
	_chefe_no.qte = _qte
	_chefe_no.acordado = false
	if qual == "encarregado":
		_chefe.fixo = true
	if _fase_salva.has(qual):
		var r: float = _fase_salva[qual]
		_chefe.vida = _chefe.vida_max * r
		var f := 1 if r > Chefes.LIMIARES[0] else (2 if r > Chefes.LIMIARES[1] else 3)
		_chefe_no.comecar_na_fase(f)
	em_luta = false
	if qual == "no_fantasma":
		_chefe.global_position = c["pos"]  # em cima do pedestal, sem o desvio do nascimento
	if qual == "no_fantasma" and not _reles.is_empty():
		var com := _chefe_no.fase_luta == 1  # da fase 2 em diante não tem mais escudo
		for r in _reles:
			_definir_rele(r, not com)
		if com:
			_por_escudo(_chefe)
	var nome := Label3D.new()
	nome.text = _chefe_nome
	nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nome.font = _fonte
	nome.font_size = 48
	nome.outline_size = 12
	nome.pixel_size = 0.0032
	nome.modulate = Color("#E8A0A8")
	nome.outline_modulate = Color("#211C2B")
	nome.position = Vector3.UP * (3.6 if qual == "no_fantasma" else 2.4)
	nome.name = "Placa"
	_chefe.add_child(nome)


## Vida do chefe vivo (0..1), ou -1.
func vida_chefe() -> float:
	if not is_instance_valid(_chefe) or _chefe.morto:
		return -1.0
	return clampf(_chefe.vida / maxf(_chefe.vida_max, 1.0), 0.0, 1.0)


func nome_chefe() -> String:
	return _chefe_nome


## Portão da Arena (modelo 36): o módulo encaixado só aparece no passo 6 e a luz vai de vermelha a verde.
func _mostrar_encaixe(encaixado: bool) -> void:
	for l in _luzes_antena:
		if is_instance_valid(l):
			l.queue_free()
	_luzes_antena.clear()
	for i in construtor.pecas.size():
		if construtor.pecas[i]["id"] == "torre_antena" and encaixado:
			_acender_antena(construtor._nos[i])
		if construtor.pecas[i]["id"] != "portao_arena_patio":
			continue
		var no: Node3D = construtor._nos[i]
		construtor.soltar_malhas(no)
		if not _encaixes.has(i):
			_encaixes.append(i)
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if mi.has_meta("modulo_encaixe"):
				mi.visible = encaixado
			elif mi.has_meta("luz_encaixe"):
				mi.material_override = Catalogo.material(Color("#7FE0B0") if encaixado else Color("#E8505B"), true)


## Módulo já está no portão da Arena?
func modulo_encaixado() -> bool:
	for i in _encaixes:
		for filho in construtor._nos[int(i)].find_children("*", "MeshInstance3D", true, false):
			if filho.has_meta("modulo_encaixe"):
				return filho.visible
	return false


var _encaixes: Array = []
var _luzes_antena: Array = []


## A antena da Arena acende quando o módulo entra no portão: uma luz vermelha que pulsa no topo
## de cada torre (nó próprio; a torre fica no lote da paleta).
func _acender_antena(torre: Node3D) -> void:
	var luz := MeshInstance3D.new()
	luz.name = "LuzAntena"
	var m := SphereMesh.new()
	m.radius = 0.22
	m.height = 0.44
	m.radial_segments = 10
	m.rings = 5
	luz.mesh = m
	luz.material_override = Catalogo.material(Color("#FF5A6A"), true)
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(luz)
	luz.global_position = torre.global_transform * ModelosArena.TOPO_LUZ
	_luzes_antena.append(luz)


func _pulsar_antena() -> void:
	if _luzes_antena.is_empty():
		return
	var s := 1.0 + 0.45 * maxf(sin(Time.get_ticks_msec() * 0.004), 0.0)
	for mi in _luzes_antena:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).scale = Vector3.ONE * s


# ------------------------------------------------------------------ elevador do Retorno (41 e 42)
## Estado do elevador: 0 parado (luz apagada, botão vermelho), 1 vindo (âmbar, contador no painel),
## 2 chegou (verde, "ding", portas abrem).
const COR_ELEVADOR := [Color("#423749"), Color("#FFB347"), Color("#7FE0B0")]
const COR_BOTAO := [Color("#E8505B"), Color("#FFB347"), Color("#7FE0B0")]
var estado_elevador := 0
var _elevador_nos: Array = []
var _visor: Label3D


func _preparar_elevador() -> void:
	for i in construtor.pecas.size():
		var id := String(construtor.pecas[i]["id"])
		if id == "painel_chamada_retorno" and not is_instance_valid(_visor):
			var no: Node3D = construtor._nos[i]
			_visor = Label3D.new()
			_visor.name = "VisorElevador"
			_visor.font = _fonte
			_visor.font_size = 64
			_visor.pixel_size = 0.0022
			_visor.outline_size = 0
			_visor.modulate = Color("#7FE8C8")
			_visor.text = "--"
			add_child(_visor)
			_visor.global_transform = no.global_transform * Transform3D(Basis(), ModelosRetorno.VISOR_PAINEL)


func _estado_elevador(e: int) -> void:
	if estado_elevador == e:
		return
	estado_elevador = e
	for i in construtor.pecas.size():
		var id := String(construtor.pecas[i]["id"])
		if not id in ["elevador_retorno", "painel_chamada_retorno"]:
			continue
		var no: Node3D = construtor._nos[i]
		construtor.soltar_malhas(no)
		if not _elevador_nos.has(i):
			_elevador_nos.append(i)
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if mi.has_meta("luz_elevador"):
				mi.material_override = Catalogo.material(COR_ELEVADOR[e], e > 0)
			elif mi.has_meta("botao_elevador"):
				mi.material_override = Catalogo.material(COR_BOTAO[e], true)
			elif e == 2 and (mi.has_meta("porta_elev_esq") or mi.has_meta("porta_elev_dir")):
				var lado := -1.0 if mi.has_meta("porta_elev_esq") else 1.0
				if not mi.has_meta("x_fechada"):
					mi.set_meta("x_fechada", mi.position.x)
				var tw := mi.create_tween()
				tw.tween_interval(0.5)
				tw.tween_property(mi, "position:x", mi.position.x + lado * 1.1, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if e == 2 and cenas and cenas.sons:
		cenas.sons.tocar("ding")


## Portas do elevador abertas (para os testes).
func portas_elevador_abertas() -> bool:
	for i in _elevador_nos:
		if construtor.pecas[int(i)]["id"] != "elevador_retorno":
			continue
		for filho in construtor._nos[int(i)].find_children("*", "MeshInstance3D", true, false):
			if filho.has_meta("porta_elev_dir") and filho.position.x > 1.2:
				return true
	return false


# ------------------------------------------------------------------ Ping (resgatado na Arena)
## Ping aparece no pedestal quando o Nó Fantasma cai, acena e passa a seguir o jogador; quando o
## elevador chega, entra na cabine e acena de lá.
const PEDESTAL_PING := Vector3(76.0, 0.45, 27.0)
const ESPERA_PING := 2.6
var ping: PingNpc
## A Pong (irmã do Ping) sai junto quando o Nó Fantasma cai.
var pong: PongNpc


func soltar_ping() -> void:
	if is_instance_valid(ping) or not ativa:
		return
	ping = PingNpc.new()
	ping.name = "Ping"
	ping.jogador = jogador
	ping.horda = horda
	add_child(ping)
	var onde := PEDESTAL_PING
	for i in construtor.pecas.size():
		if construtor.pecas[i]["id"] == "pedestal_no_fantasma":
			onde = (construtor._nos[i] as Node3D).global_position + Vector3.UP * 0.45
	ping.global_position = onde
	ping.estado = "acenar"
	if not is_instance_valid(pong):
		pong = PongNpc.new()
		pong.name = "Pong"
		pong.jogador = jogador
		pong.horda = horda
		add_child(pong)
		pong.global_position = onde + Vector3(-1.3, 0, 0.4)
		pong.rotation.y = PI * 0.15
		pong.estado = "acenar"
	horda._anunciar("O Ping e a Pong estão livres!")
	var t := get_tree().create_timer(2.8)
	t.timeout.connect(func() -> void:
		if is_instance_valid(ping) and ping.estado == "acenar":
			ping.estado = "seguir"
		if is_instance_valid(pong) and pong.estado == "acenar":
			pong.estado = "seguir")


func _ping_entra_no_elevador() -> void:
	if not is_instance_valid(ping):
		return
	for i in construtor.pecas.size():
		if construtor.pecas[i]["id"] == "elevador_retorno":
			var no: Node3D = construtor._nos[i]
			ping.ponto = no.global_transform * Vector3(0.45, 0.06, 0.8)  # meio da cabine
			ping.olhar = no.global_transform.basis.z  # virado para fora
			ping.estado = "entrar"
			if is_instance_valid(pong):
				pong.ponto = no.global_transform * Vector3(-0.45, 0.06, 0.8)
				pong.olhar = ping.olhar
				pong.estado = "entrar"
			return


# ------------------------------------------------------------------ relés da Arena (modelo 39)
## Cada relé (R1, R2) derruba o escudo do Nó Fantasma por alguns segundos: chegar perto e apertar E
## na luta. Quando o escudo volta, o relé usado fica descansando e só o OUTRO funciona.
const DIST_RELE := 2.0
const COR_RELE_DESLIGADO := Color("#E8505B")
const COR_RELE_LIGADO := Color("#7FE0B0")
var _reles: Array = []  # {"i", "nome", "pos", "ligado", "rotulo"}
var _rele_perto: Dictionary = {}


func _preparar_reles() -> void:
	for i in construtor.pecas.size():
		if construtor.pecas[i]["id"] != "rele_arena":
			continue
		var no: Node3D = construtor._nos[i]
		var nome := "R%d" % (int(construtor.pecas[i].get("variante", 0)) + 1)
		var rot := Label3D.new()
		rot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rot.font = _fonte
		rot.font_size = 40
		rot.outline_size = 10
		rot.pixel_size = 0.006
		rot.modulate = Color("#F7D154")
		rot.outline_modulate = Color("#211C2B")
		rot.visible = false
		add_child(rot)
		rot.global_position = no.global_position + Vector3.UP * 3.1
		_reles.append({"i": i, "nome": nome, "pos": no.global_transform * Vector3(0, 1.0, 0.9), "ligado": false, "rotulo": rot})
	_reles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["nome"] < b["nome"])


func reles_ligados() -> int:
	var n := 0
	for r in _reles:
		if r["ligado"]:
			n += 1
	return n


func _atualizar_reles() -> void:
	_rele_perto = {}
	var com_escudo := fase == "no_fantasma" and is_instance_valid(_chefe) and _chefe.escudo
	for r in _reles:
		var rot: Label3D = r["rotulo"]
		rot.visible = (com_escudo and em_luta) or (fase == "no_fantasma" and r["ligado"])
		if not rot.visible:
			continue
		var perto: bool = not r["ligado"] and com_escudo and em_luta and (r["pos"] as Vector3).distance_to(jogador.global_position + Vector3.UP * 0.9) < DIST_RELE
		if perto:
			_rele_perto = r
		rot.text = ("%s descansando" % r["nome"] if com_escudo else "%s ligado" % r["nome"]) if r["ligado"] else (("E: ligar %s" if perto else "%s") % r["nome"])
		rot.modulate = COR_RELE_LIGADO if r["ligado"] else Color("#F7D154")


func _unhandled_input(event: InputEvent) -> void:
	if not ativa or not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_E:
		return
	if jogador.travado:
		return
	if is_instance_valid(_chefe_no) and _chefe_no.usar():
		get_viewport().set_input_as_handled()
		return
	if _rele_perto.is_empty():
		return
	if ligar_rele(_rele_perto):
		get_viewport().set_input_as_handled()


## Liga um relé: a alavanca desce, a luz fica verde e o escudo cai por uma janela de tempo. O outro
## relé volta a ficar pronto (tem de alternar).
func ligar_rele(r: Dictionary) -> bool:
	if r["ligado"] or not is_instance_valid(_chefe) or not _chefe.escudo:
		return false
	for outro in _reles:
		if outro != r:
			_definir_rele(outro, false)
	_definir_rele(r, true)
	_tirar_escudo(_chefe)
	if is_instance_valid(_chefe_no) and _chefe_no.luta != null:
		_chefe_no.luta.abrir_janela()
	horda._anunciar("%s ligado: escudo caiu! ATIRE!" % r["nome"])
	_atualizar_texto()
	return true


## A janela do relé acabou (LutaNoFantasma chama). false = não é mais hora de escudo.
func escudo_voltou() -> bool:
	if not is_instance_valid(_chefe) or _chefe.morto or _chefe.escudo:
		return false
	_por_escudo(_chefe)
	for r in _reles:
		if not r["ligado"]:
			horda._anunciar("O escudo voltou! Corra para o %s" % r["nome"])
	_atualizar_texto()
	return true


## Fase 2 em diante: sem escudo, os dois relés ficam ligados.
func escudo_acabou() -> void:
	if is_instance_valid(_chefe):
		_tirar_escudo(_chefe)
	for r in _reles:
		_definir_rele(r, true)


## Alavanca e luz do relé (ligado = desce e fica verde).
func _definir_rele(r: Dictionary, ligado: bool) -> void:
	if r["ligado"] == ligado:
		return
	r["ligado"] = ligado
	var no: Node3D = construtor._nos[int(r["i"])]
	construtor.soltar_malhas(no)
	var piv: Vector3 = Catalogo.pecas()["rele_arena"].get("alavanca", Vector3.ZERO)
	for filho in no.find_children("*", "MeshInstance3D", true, false):
		var mi := filho as MeshInstance3D
		if mi.has_meta("luz_rele"):
			mi.material_override = Catalogo.material(COR_RELE_LIGADO if ligado else COR_RELE_DESLIGADO, true)
		elif mi.has_meta("alavanca"):
			if not mi.has_meta("pose_solta"):
				mi.set_meta("pose_solta", mi.transform)
			var t0: Transform3D = mi.get_meta("pose_solta")
			var t_piv := Transform3D(Basis(), piv)
			var de := float(mi.get_meta("angulo", 0.0))
			var ate := deg_to_rad(110.0) if ligado else 0.0
			mi.set_meta("angulo", ate)
			var tw := mi.create_tween()
			tw.tween_method(func(a: float) -> void:
				mi.transform = t_piv * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO) * t_piv.affine_inverse() * t0,
				de, ate, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _por_escudo(z: Zumbi) -> void:
	z.escudo = true
	var bolha := MeshInstance3D.new()
	bolha.name = "Escudo"
	var m := SphereMesh.new()
	m.radius = 1.5
	m.height = 3.0
	m.radial_segments = 16
	m.rings = 8
	bolha.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.5, 0.95, 0.9, 0.22)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bolha.material_override = mat
	bolha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolha.position = Vector3.UP * (1.65 if z.fixo else 1.1)
	if z.fixo:
		bolha.scale = Vector3.ONE * 1.3
	z.add_child(bolha)


func _tirar_escudo(z: Zumbi) -> void:
	z.escudo = false
	var bolha := z.get_node_or_null("Escudo")
	if bolha:
		bolha.queue_free()


# ------------------------------------------------------------------ cartão do Encarregado
## Vencido, o jogador fica com o módulo (portão da Arena, passo 6) e com o cartão. O passo 5 vira
## passar o cartão no leitor do portão, liberado quando chega a onda onda_cartao.
var onda_cartao := -1
var leitor: LeitorCartao
var _mao_cartao: MaoCena


## O leitor fica no pilar ao lado do portão de enrolar, virado para dentro do Galpão.
func _preparar_leitor() -> void:
	var porta := progressao.porta_entre("Galpão", "Pátio")
	for i in construtor.pecas.size():
		if porta.is_empty() or construtor.pecas[i]["id"] != "portao_enrolar_galpao":
			continue
		var no: Node3D = construtor._nos[i]
		if no.global_position.distance_to((porta["no"] as Node3D).global_position) > 3.2:
			continue
		leitor = LeitorCartao.new(_fonte)
		add_child(leitor)
		leitor.global_transform = no.global_transform * Transform3D(Basis(), Vector3(2.7, 1.35, 0.145))
		return


func rodadas_cartao() -> int:
	return maxi(onda_cartao - horda.onda, 0) if onda_cartao > 0 else -1


func _em_rodadas() -> String:
	var n := rodadas_cartao()
	return "1 rodada" if n == 1 else "%d rodadas" % n


func _receber_cartao() -> void:
	onda_cartao = horda.onda + RODADAS_CARTAO
	if _alvos.has(5) and is_instance_valid(leitor):
		var a: Dictionary = _alvos[5]
		var onde := leitor.global_transform * Vector3(0, 0, 0.12)
		var no: Node3D = a.get("no")
		if is_instance_valid(no):
			no.global_position = onde
		a["pos"] = onde
	_atualizar_cartao(false)


## Visor do leitor e aviso da porta; na onda em que libera, avisa na tela.
func _atualizar_cartao(avisar: bool) -> void:
	if onda_cartao <= 0 or passo != 5:
		return
	var n := rodadas_cartao()
	if is_instance_valid(leitor):
		leitor.mostrar(n)
	var dica := "passe o cartão no leitor ao lado" if n == 0 else "o cartão libera em %s" % _em_rodadas()
	for g in _portoes:
		if int(g[1]) == 5:
			g[0]["dica"] = dica
	for g in _trancadas:
		if int(g[1]) == 5:
			g[0]["dica"] = "abre junto com o portão do Galpão"
	if avisar and n == 0:
		get_tree().create_timer(2.5, false).timeout.connect(func() -> void:
			if passo == 5:
				horda._anunciar("Cartão liberado!"))


## A mão passa o cartão no leitor enquanto a conversa do passo 5 abre.
func _passar_cartao() -> void:
	if not is_instance_valid(leitor):
		return
	jogador.parar_impulsos()
	jogador.enquadrar(leitor.global_position, jogador.global_position, 0.25)
	_mao_cartao = MaoCena.coisa(jogador.camera, "cartao")
	if cenas.atirador:
		cenas.atirador.maos_ocupadas = true
	var m := _mao_cartao
	m.alvo = Vector3(0.09, 0.02, -0.42)
	m.giro = Vector3(0.0, 0.9, 0.0)
	var tw := m.create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void: m.alvo = Vector3(0.09, -0.20, -0.42))
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void:
		if cenas and cenas.sons:
			cenas.sons.tocar("ding"))
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void: m.alvo = MaoCena.FORA)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		m.queue_free()
		if cenas.atirador:
			cenas.atirador.maos_ocupadas = false)


func _ao_cair() -> void:
	if fase in ["encarregado", "no_fantasma"]:
		# caiu na luta: o chefe volta (esperando) no começo da fase em que estava
		if is_instance_valid(_chefe_no):
			_fase_salva[fase] = _chefe_no.inicio_da_fase()
		if is_instance_valid(_qte):
			_qte.cancelar()
		if em_luta:
			_acabar_luta(false)
			# levanta dentro da sala, olhando para o chefe: a luta recomeça ali mesmo
			var c: Dictionary = CHEFES[fase]
			var d: Vector3 = (c["pos"] as Vector3) - (c["volta"] as Vector3)
			horda.volta = c["volta"]
			horda.giro_volta = atan2(-d.x, -d.z)
	if fase == "fuga":
		# caiu esperando o elevador: ele volta a subir, tem que chamar de novo
		fase = ""
		contagem = -1.0
		_estado_elevador(0)
		_ir_para(TOTAL)


func _vencer() -> void:
	vitoria = true
	_estado_elevador(2)
	_ping_entra_no_elevador()
	if horda.ligada:
		horda.alternar()
	horda._anunciar("Você escapou!")
	_atualizar_alvo()
	venceu.emit()
	_comecar_despedida()


# ------------------------------------------------------------------ final: despedida no elevador
## Depois de vencer: os três na cabine, conversa (terreo_fim), a Pong sai para defender o mundo
## dela e acena, as portas fecham e terreo_subir leva de volta ao mundo real (sala do Fabiano).
const CENA_FIM := "terreo_fim"
const CENA_SUBIR := "terreo_subir"
var despedida := ""  # "", "cabine", "pong_sai", "subindo"
## A cena do elevador já começou (o HUD esconde o "Você escapou").
var na_cutscene := false


func _no_elevador() -> Node3D:
	for i in construtor.pecas.size():
		if construtor.pecas[i]["id"] == "elevador_retorno":
			return construtor._nos[i]
	return null


func _comecar_despedida() -> void:
	var el := _no_elevador()
	if el == null or cenas == null or not is_instance_valid(ping) or not FileAccess.file_exists("res://dados/dialogos/%s.txt" % CENA_FIM):
		return
	despedida = "cabine"
	jogador.travado = true
	get_tree().create_timer(2.6, true, false, true).timeout.connect(func() -> void:
		cenas._fade(Color(0, 0, 0, 1), 0.5, func() -> void:
			var t := el.global_transform
			for cs in el.find_children("*", "CollisionShape3D", true, false):
				(cs as CollisionShape3D).disabled = true  # a peça é um bloco sólido: deixa entrar na cabine
			na_cutscene = true
			if cenas.atirador:
				cenas.atirador.maos_ocupadas = true  # arma abaixada na cena
			jogador.global_position = t * Vector3(0, 0.08, 0.3)
			jogador.velocity = Vector3.ZERO
			var fora := t.basis.z
			jogador.rotation.y = atan2(-fora.x, -fora.z)
			jogador.definir_inclinacao(-0.12)
			for par in [[ping, 0.65], [pong, -0.65]]:
				var npc: PingNpc = par[0]
				if is_instance_valid(npc):
					npc.ponto = t * Vector3(float(par[1]) * 1.1, 0.06, 1.5)
					npc.global_position = npc.ponto
					npc.olhar = (t * Vector3(0, 0, 0.3) - npc.ponto).normalized()  # virados para você
					npc.estado = "entrar"
			cenas._fade(Color(0, 0, 0, 0), 0.7, func() -> void:
				cenas.tocar(CENA_FIM, false, true))))


func _pong_sai() -> void:
	var el := _no_elevador()
	despedida = "pong_sai"
	jogador.travado = true
	if is_instance_valid(pong) and el:
		var t := el.global_transform
		pong.ponto = t * Vector3(-0.3, 0.06, 3.0)
		pong.olhar = -t.basis.z  # de frente para a cabine
		pong.reto = true
		pong.estado = "entrar"
	if is_instance_valid(ping):
		ping.olhar = el.global_transform.basis.z if el else ping.olhar
	get_tree().create_timer(3.2, true, false, true).timeout.connect(func() -> void:
		_fechar_portas_elevador()
		get_tree().create_timer(1.8, true, false, true).timeout.connect(func() -> void:
			despedida = "subindo"
			cenas.tocar(CENA_SUBIR, false, true)))


func _fechar_portas_elevador() -> void:
	for i in _elevador_nos:
		var no: Node3D = construtor._nos[int(i)]
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if mi.has_meta("x_fechada"):
				mi.create_tween().tween_property(mi, "position:x", float(mi.get_meta("x_fechada")), 1.4) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if cenas and cenas.sons:
		cenas.sons.tocar("ding")
