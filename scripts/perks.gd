class_name Perks
extends Node
## Vantagens (perks) compradas nos Roteadores da Bitonet e na Máquina de Café, e o
## Retransmissor (Pack-a-Punch) que turbina a arma da mão. Precisam de energia quando o mapa
## tem missão (o gerador do NOC liga). Quem cai perde as vantagens, como no CoD Zombies.
## O rótulo da peça diz qual é a vantagem; o preço vem da peça (ou o padrão daqui).

const IDS := ["roteador_perk", "cafe_maquina", "pack_a_punch"]
const DIST_USAR := 2.0
const PRECO_PAP := 5000
const VIDA_FIBRA := 175.0
## nome -> efeito, preço padrão, cor do adesivo, letra do ícone, descrição curta
const LISTA := {
	"Café Coado": {"efeito": "recarga", "preco": 2000, "cor": "#C98B5A", "letra": "C", "desc": "recarrega 2x mais rápido"},
	"Fibra Blindada": {"efeito": "vida", "preco": 2500, "cor": "#E8A0A8", "letra": "F", "desc": "vida máxima 175"},
	"Banda Larga": {"efeito": "velocidade", "preco": 2000, "cor": "#8FD0E8", "letra": "B", "desc": "corre 15% mais"},
	"Ping Baixo": {"efeito": "cadencia", "preco": 3000, "cor": "#B4E88F", "letra": "P", "desc": "atira 33% mais rápido"},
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
var _perto: Dictionary = {}
var _aviso: Label
var _hud: Control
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
			postos.append({"tipo": "pap", "nome": "Retransmissor", "preco": _preco(d, PRECO_PAP), "pos": pos})
			continue
		var nome := String(d.get("rotulo", "")).strip_edges()
		nome = APELIDOS.get(nome, nome)
		if not LISTA.has(nome):
			if id == "cafe_maquina":
				nome = "Café Coado"
			else:
				push_warning("Roteador da Bitonet com rótulo desconhecido: '%s' (use %s)" % [nome, ", ".join(LISTA.keys())])
				continue
		postos.append({"tipo": "perk", "nome": nome, "preco": _preco(d, int(LISTA[nome]["preco"])), "pos": pos})
	if postos.is_empty():
		return
	horda.caiu.connect(perder_tudo)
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
	perder_tudo()
	for n in [_aviso, _hud]:
		if is_instance_valid(n):
			n.queue_free()


func com_energia() -> bool:
	return missao == null or not missao.ativa or missao.energia


func _process(_delta: float) -> void:
	if not is_instance_valid(jogador) or postos.is_empty():
		return
	_perto = {}
	var melhor := DIST_USAR
	for p in postos:
		var dist := (p["pos"] as Vector3).distance_to(jogador.global_position + Vector3.UP * 0.9)
		if dist < melhor:
			melhor = dist
			_perto = p
	_aviso.visible = not _perto.is_empty()
	if not _aviso.visible:
		return
	var cor := Color("#FFF0CF")
	var txt := ""
	var preco: int = _perto["preco"]
	if not com_energia():
		txt = "%s: sem energia (religue o gerador do NOC)" % _perto["nome"]
		cor = Color("#E8A0A8")
	elif _perto["tipo"] == "pap":
		var a := atirador.arma()
		if a.get("turbinada", false):
			txt = "%s já está turbinada" % a["nome"]
			cor = Color("#CFC7D9")
		else:
			txt = ("E: turbinar %s  (%d pts)" if progressao.pontos >= preco else "Turbinar %s: precisa de %d pts") % [a["nome"], preco]
	elif tem.has(_perto["nome"]):
		txt = "%s: você já tem" % _perto["nome"]
		cor = Color("#CFC7D9")
	else:
		var desc: String = LISTA[_perto["nome"]]["desc"]
		txt = ("E: %s, %s  (%d pts)" if progressao.pontos >= preco else "%s, %s: precisa de %d pts") % [_perto["nome"], desc, preco]
	if cor == Color("#FFF0CF") and progressao.pontos < preco:
		cor = Color("#E8A0A8")
	_aviso.text = txt
	_aviso.add_theme_color_override("font_color", cor)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_E:
		return
	if _perto.is_empty() or jogador.travado:
		return
	if usar(_perto):
		get_viewport().set_input_as_handled()


## Compra o que o posto vende. Devolve true se comprou.
func usar(p: Dictionary) -> bool:
	if not com_energia() or progressao.pontos < int(p["preco"]):
		return false
	if p["tipo"] == "pap":
		if not turbinar():
			return false
	else:
		if tem.has(p["nome"]):
			return false
		ganhar(p["nome"])
	progressao.dar_pontos(-int(p["preco"]))
	return true


func ganhar(nome: String) -> void:
	if tem.has(nome) or not LISTA.has(nome):
		return
	tem.append(nome)
	_aplicar(nome, true)
	horda._anunciar(nome + "!")


func perder_tudo() -> void:
	for nome in tem:
		_aplicar(nome, false)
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


## Pack-a-Punch: a arma da mão fica com o dobro de dano, 50% mais pente e reserva, uma vez só.
func turbinar() -> bool:
	var i := atirador.indice
	if i < 0 or i >= atirador.armas.size():
		return false
	var a: Dictionary = atirador.armas[i]
	if a.get("turbinada", false):
		return false
	a["turbinada"] = true
	a["dano"] = float(a["dano"]) * 2.0
	if a.has("dano_carregado"):
		a["dano_carregado"] = float(a["dano_carregado"]) * 2.0
	if int(a["pente"]) > 1:
		a["pente"] = ceili(int(a["pente"]) * 1.5)
	a["reserva"] = ceili(int(a["reserva"]) * 1.5)
	a["nome"] = String(a["nome"]) + " Turbo"
	atirador.municao[i] = {"pente": int(a["pente"]), "reserva": int(a["reserva"])}
	atirador.arma_trocada.emit()
	horda._anunciar("%s turbinada!" % a["nome"])
	return true
