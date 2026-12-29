class_name Perks
extends Node
## Vantagens (perks) compradas nos Roteadores da Bitonet e na Máquina de Café, e o
## Retransmissor (Pack-a-Punch) que turbina a arma da mão, em 2 níveis (Turbo). Precisam de energia quando o mapa
## tem missão (o gerador do NOC liga). Quem morre perde as vantagens; cair e ser levantado não.
## O rótulo da peça diz qual é a vantagem; o preço vem da peça (ou o padrão daqui).
## Pagar começa a instalação (InstalarPerk: o item sai da máquina e o jogador o usa); a vantagem só
## vale no meio do gesto. O letreiro das máquinas é o LetreiroPerk, o cartão e os ícones o HudPerks.

const IDS := ["roteador_perk", "cafe_maquina", "maquina_cafe_copa", "pack_a_punch", "armario_fusivel_copa"]
## Copa (secundária A): com o armário do fusível no mapa, o Café Coado só liga depois do fusível.
const ID_FUSIVEL := "armario_fusivel_copa"
const COR_PRONTA := Color("#6FE08A")
const COR_DESLIGADA := Color("#E8505B")
## Retransmissor (modelo 22): apagado até sintonizar (passo 3), âmbar sem energia, menta pronto.
const COR_RETRANS := [Color("#4A3F5C"), Color("#FFB347"), Color("#7FE0B0")]
const DIST_USAR := 2.0
const PRECO_PAP := 5000
const VIDA_FIBRA := 175.0
## nome -> efeito, preço padrão, cor, ícone (dados/hud/perks), gesto e som ao usar, descrição curta
const LISTA := {
	"Café Coado": {"efeito": "recarga", "preco": 2000, "cor": "#C98B5A", "icone": "cafe_coado",
		"gesto": "beber", "som": "perk_gole", "desc": "recarrega 2x mais rápido"},
	"Fibra Blindada": {"efeito": "vida", "preco": 2500, "cor": "#F0607A", "icone": "fibra_blindada",
		"gesto": "peito", "som": "perk_escudo", "desc": "vida máxima 175"},
	"Banda Larga": {"efeito": "velocidade", "preco": 2000, "cor": "#45A9DC", "icone": "banda_larga",
		"gesto": "beber", "som": "perk_lata", "desc": "corre 15% mais"},
	"Ping Baixo": {"efeito": "cadencia", "preco": 3000, "cor": "#7CCB52", "icone": "ping_baixo",
		"gesto": "apertar", "som": "perk_relogio", "desc": "atira 33% mais rápido"},
}
## A Máquina de Café do Montador vem com o rótulo "Expresso": vale como Café Coado.
const APELIDOS := {"Expresso": "Café Coado", "Café": "Café Coado", "Fibra": "Fibra Blindada"}

var construtor: Construtor
var jogador: Jogador
var atirador: Atirador
var progressao: Progressao
var horda: Horda
var missao: Missao

var postos: Array = []  # {"tipo": "perk"/"pap", "nome", "preco", "pos"}
## Vantagens que o jogador tem (em ordem de compra).
var tem: Array = []
## Fusível da Copa colocado no armário.
var fusivel := false
var _precisa_fusivel := false
var _estado_luz := -1
var _estado_retrans := -1
var _mexidas: Dictionary = {}  # índice da peça -> true (refeitas ao sair do teste)
var _perto: Dictionary = {}
var _aviso: Label
var _hud: HudPerks
var _letreiros: Dictionary = {}  # índice da peça -> LetreiroPerk
## Compra em andamento (null = nenhuma) e o posto dela.
var instalando: InstalarPerk
var _posto_instalando: Dictionary = {}
var _fonte := SystemFont.new()


func ligar(c: Construtor, j: Jogador, at: Atirador, prog: Progressao, h: Horda, m: Missao, hud: CanvasLayer) -> void:
	construtor = c
	jogador = j
	atirador = at
	progressao = prog
	horda = h
	missao = m
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		var id := String(d["id"])
		if not id in IDS:
			continue
		var no: Node3D = c._nos[i]
		var pos := no.global_position + Vector3.UP * 1.0
		if id == "pack_a_punch":
			postos.append({"tipo": "pap", "nome": "Retransmissor", "preco": _preco(d, PRECO_PAP), "pos": pos, "i": i})
			continue
		if id == ID_FUSIVEL:
			_precisa_fusivel = true
			postos.append({"tipo": "fusivel", "nome": "Armário do fusível", "preco": 0, "i": i,
				"pos": no.global_position + Vector3.UP * 1.0 + no.global_basis.z * 0.3})
			continue
		var nome := String(d.get("rotulo", "")).strip_edges()
		nome = APELIDOS.get(nome, nome)
		if not LISTA.has(nome):
			if id == "cafe_maquina" or id == "maquina_cafe_copa":
				nome = "Café Coado"
			else:
				push_warning("Roteador da Bitonet com rótulo desconhecido: '%s' (use %s)" % [nome, ", ".join(LISTA.keys())])
				continue
		var topo := Catalogo.aabb(id, c._esc(d)).end.y
		postos.append({"tipo": "perk", "nome": nome, "preco": _preco(d, int(LISTA[nome]["preco"])), "pos": pos, "i": i,
			"saida": no.global_position + Vector3.UP * topo * (0.72 if id == "roteador_perk" else 0.9)})
		var letreiro := LetreiroPerk.new()
		add_child(letreiro)
		letreiro.montar(no, id, topo, LISTA[nome])
		_letreiros[i] = letreiro
	if postos.is_empty():
		return
	horda.caiu.connect(_desistir_da_compra)
	horda.morreu_de_vez.connect(perder_tudo)
	_aviso = Label.new()
	_aviso.name = "AvisoPerk"
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -420
	_aviso.offset_right = 420
	_aviso.offset_top = 104
	_aviso.offset_bottom = 144
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.add_theme_font_override("font", _fonte)
	_aviso.add_theme_font_size_override("font_size", 20)
	_aviso.add_theme_color_override("font_outline_color", Color("#211C2B"))
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.visible = false
	hud.add_child(_aviso)
	_hud = HudPerks.new()
	_hud.name = "Perks"
	_hud.perks = self
	hud.add_child(_hud)


func _preco(d: Dictionary, padrao: int) -> int:
	var p := int(d.get("preco", 0))
	return p if p > 0 else padrao


func desligar() -> void:
	_parar_instalacao()
	perder_tudo()
	for i in _letreiros:
		_letreiros[i].desligar()
	_letreiros.clear()
	fusivel = false
	if construtor:
		for i in _mexidas:
			if int(i) < construtor._nos.size():
				construtor._refazer_no(int(i))
	_mexidas.clear()
	for n in [_aviso, _hud]:
		if is_instance_valid(n):
			n.queue_free()


func com_energia() -> bool:
	return missao == null or not missao.ativa or missao.energia


## O posto funciona agora? (energia e, no Café Coado da Copa, o fusível)
func pronto(p: Dictionary) -> bool:
	if not com_energia():
		return false
	return not (p["tipo"] == "perk" and p["nome"] == "Café Coado" and _precisa_fusivel and not fusivel)


## Estado do Retransmissor: 0 apagado (passo 3 não feito), 1 sintonizado sem energia, 2 pronto.
func estado_retransmissor() -> int:
	var sintonizado := missao == null or not missao.ativa or missao.passo > 3
	if not sintonizado:
		return 0
	return 2 if com_energia() else 1


## Luzes de estado: máquinas de café (vermelha desligada, verde pronta) e o Retransmissor.
func _atualizar_luzes() -> void:
	for p in postos:
		if _letreiros.has(p["i"]):
			_letreiros[p["i"]].mudar(2 if tem.has(p["nome"]) else (1 if pronto(p) else 0))
	var estado := 1 if com_energia() and (fusivel or not _precisa_fusivel) else 0
	if estado != _estado_luz:
		_estado_luz = estado
		for p in postos:
			if p["tipo"] == "perk" and p["nome"] == "Café Coado" and p.has("i"):
				_pintar(p, "lampada_cafe", COR_PRONTA if estado == 1 else COR_DESLIGADA)
	var er := estado_retransmissor()
	if er != _estado_retrans:
		_estado_retrans = er
		for p in postos:
			if p["tipo"] == "pap":
				_pintar(p, "luz_retransmissor", COR_RETRANS[er])


func _pintar(p: Dictionary, meta: String, cor: Color) -> void:
	var no: Node3D = construtor._nos[int(p["i"])]
	var achou := false
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).has_meta(meta):
			if not achou:
				construtor.soltar_malhas(no)
				_mexidas[p["i"]] = true
				achou = true
			(mi as MeshInstance3D).material_override = Catalogo.material(cor, true)


## Coloca o fusível: a porta do armário abre na dobradiça e a máquina de café pode ligar.
func colocar_fusivel(p: Dictionary) -> bool:
	if fusivel:
		return false
	fusivel = true
	var no: Node3D = construtor._nos[int(p["i"])]
	construtor.soltar_malhas(no)
	_mexidas[p["i"]] = true
	var dobradica: Vector3 = Catalogo.pecas()[ID_FUSIVEL].get("dobradica", Vector3.ZERO)
	for filho in no.find_children("*", "MeshInstance3D", true, false):
		var mi := filho as MeshInstance3D
		if not mi.has_meta("porta_abre"):
			continue
		var t0 := mi.transform
		var piv := Transform3D(Basis(), dobradica)
		var tw := mi.create_tween()
		tw.tween_method(func(a: float) -> void:
			mi.transform = piv * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * piv.affine_inverse() * t0,
			0.0, deg_to_rad(-105.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	horda._anunciar("Fusível no lugar!" if com_energia() else "Fusível no lugar! Falta a energia do NOC")
	return true


func _process(_delta: float) -> void:
	if not is_instance_valid(jogador) or postos.is_empty():
		return
	_atualizar_luzes()
	if instalando and jogador.travado:
		instalando.terminar_ja()  # começou uma conversa no meio (cair já passou por _desistir_da_compra)
	_perto = {}
	var melhor := DIST_USAR
	for p in postos:
		var dist := (p["pos"] as Vector3).distance_to(jogador.global_position + Vector3.UP * 0.9)
		if dist < melhor and jogador.alcanca(p["pos"], construtor._nos[p["i"]]):
			melhor = dist
			_perto = p
	# vantagem: cartão com o ícone; fusível e Retransmissor: aviso de texto
	var perk: bool = _perto.get("tipo", "") == "perk"
	var livre := not jogador.travado and not (instalando and instalando.na_mao())
	_hud.mostrar_cartao(_dados_cartao(_perto) if perk and livre else {})
	_aviso.visible = not _perto.is_empty() and not perk
	if not _aviso.visible:
		return
	var cor := Color("#FFF0CF")
	var txt := ""
	var preco: int = _perto["preco"]
	if _perto["tipo"] == "fusivel":
		txt = "Fusível no lugar" if fusivel else "E: colocar o fusível da máquina de café"
		cor = Color("#CFC7D9") if fusivel else cor
		preco = 0
	elif not com_energia():
		txt = "%s: sem energia (religue o gerador do NOC)" % _perto["nome"]
		cor = Color("#E8A0A8")
	else:
		var a := atirador.arma()
		preco = _preco_de(_perto)
		if Turbo.no_maximo(a):
			txt = "%s já está no máximo" % a["nome"]
			cor = Color("#CFC7D9")
			preco = 0
		else:
			var segundo := Turbo.nivel(a) == 1
			txt = "%s%s em %s" % ["E: " if progressao.pontos >= preco else "", "2º turbo" if segundo else "turbo", a["sem_turbo"]["nome"] if segundo else a["nome"]]
			txt += "  (%d pts)" % preco if progressao.pontos >= preco else ": precisa de %d pts" % preco
			txt += "\n%s  •  %s" % [Turbo.texto_do_dano(a), Turbo.texto_do_proximo(a)]
			if segundo:
				var f := atirador.especiais.ficha(a["id"])
				txt += "\nEspecial (G): %s  •  %s" % [f["nome"], f["desc"]]
	if cor == Color("#FFF0CF") and progressao.pontos < preco:
		cor = Color("#E8A0A8")
	_aviso.text = txt
	_aviso.add_theme_color_override("font_color", cor)


## O que o cartão da máquina mostra. preco 0 = só nome e recado.
func _dados_cartao(p: Dictionary) -> Dictionary:
	var nome: String = p["nome"]
	var d := {"nome": nome, "linha": String(LISTA[nome]["desc"]), "ligado": true, "preco": int(p["preco"]),
		"falta": int(p["preco"]) - progressao.pontos, "progresso": -1.0}
	if instalando and not tem.has(nome) and _posto_instalando == p:
		d["linha"] = "instalando..."
		d["progresso"] = snappedf(instalando.progresso(), 0.02)
	elif tem.has(nome):
		d["linha"] = "instalado: " + d["linha"]
		d["preco"] = 0
	elif not com_energia():
		d.merge({"linha": "sem energia: religue o gerador do NOC", "ligado": false, "preco": 0}, true)
	elif not pronto(p):
		d.merge({"linha": "sem fusível: procure o armário da Copa", "ligado": false, "preco": 0}, true)
	return d


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_E:
		return
	if _perto.is_empty() or jogador.travado:
		return
	if usar(_perto):
		get_viewport().set_input_as_handled()


## Compra o que o posto vende. Devolve true se comprou (a vantagem passa a valer em ganhar()).
func usar(p: Dictionary) -> bool:
	if p["tipo"] == "fusivel":
		return colocar_fusivel(p)
	var preco := _preco_de(p)
	if not pronto(p) or progressao.pontos < preco:
		return false
	if p["tipo"] == "pap":
		if not turbinar():
			return false
	else:
		if tem.has(p["nome"]) or instalando or atirador.maos_ocupadas:
			return false
		_instalar(p)
	progressao.dar_pontos(-preco)
	return true


## O 2º turbo tem preço próprio; o resto custa o que a peça diz.
func _preco_de(p: Dictionary) -> int:
	return Turbo.PRECO_2 if p["tipo"] == "pap" and Turbo.nivel(atirador.arma()) == 1 else int(p["preco"])


func _instalar(p: Dictionary) -> void:
	_posto_instalando = p
	instalando = InstalarPerk.new()
	add_child(instalando)
	var maquina: Node3D = construtor._nos[int(p["i"])]
	construtor.soltar_malhas(maquina)  # sai do lote para poder tremer
	_mexidas[p["i"]] = true
	instalando.instalou.connect(ganhar)
	instalando.acabou.connect(func() -> void: instalando = null)
	instalando.comecar(p["nome"], LISTA[p["nome"]], atirador, maquina, p["saida"])


## Interrompe a compra em andamento. Devolve true se a vantagem ainda não valia.
func _parar_instalacao() -> bool:
	if instalando == null:
		return false
	var faltava := not tem.has(instalando.nome)
	instalando.cancelar()
	instalando = null
	return faltava


func ganhar(nome: String) -> void:
	if tem.has(nome) or not LISTA.has(nome):
		return
	tem.append(nome)
	_aplicar(nome, true)
	if is_instance_valid(_hud):
		_hud.revelar(nome)
	var s := SonsCenas.de(self)
	if s:
		s.tocar("perk")


## Caiu antes de usar o item: os pontos voltam. As vantagens que já valem ficam.
func _desistir_da_compra() -> void:
	if _parar_instalacao():
		progressao.dar_pontos(int(_posto_instalando["preco"]))


## O jogador morreu ou o mapa fechou.
func perder_tudo() -> void:
	_desistir_da_compra()
	for nome in tem:
		_aplicar(nome, false)
	if is_instance_valid(_hud):
		_hud.descolar(tem)
	tem.clear()


func _aplicar(nome: String, liga: bool) -> void:
	match String(LISTA[nome]["efeito"]):
		"recarga":
			atirador.mult_recarga = 0.5 if liga else 1.0
		"vida":
			horda.vida_max = VIDA_FIBRA if liga else Horda.VIDA_JOGADOR
			if liga:
				horda.vida_jogador = horda.vida_max
			else:
				horda.vida_jogador = minf(horda.vida_jogador, horda.vida_max)
		"velocidade":
			jogador.bonus_vel = 1.15 if liga else 1.0
		"cadencia":
			atirador.mult_cadencia = 1.33 if liga else 1.0


## Pack-a-Punch: sobe um nível de turbo na arma da mão (ver Turbo) e enche a munição dela.
func turbinar() -> bool:
	var i := atirador.indice
	if i < 0 or i >= atirador.armas.size():
		return false
	var a: Dictionary = atirador.armas[i]
	if not Turbo.subir(a):
		return false
	var som := SonsCenas.de(self)
	if som:
		som.tocar("retransmissor")
	atirador.recarregando = false
	atirador.municao[i] = {"pente": int(a["pente"]), "reserva": int(a["reserva"])}
	atirador.vestir_turbo()
	atirador.arma_trocada.emit()
	if Turbo.no_maximo(a):
		horda._anunciar("Aperte G: %s!" % atirador.especiais.ficha(a["id"])["nome"])
	else:
		horda._anunciar("%s turbinada!" % a["nome"])
	return true
