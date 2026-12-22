class_name Loja
extends Node3D
## O que o jogador usa no mapa durante o teste (modo sobrevivência):
##   - "Arma na parede": o rótulo é o nome (ou id) da arma, o preço é o da peça. A arma de verdade
##     fica pendurada na placa. E compra; se já tem, E compra munição pela metade do preço;
##   - "Caixa de munição": E enche a munição das armas que o jogador tem; a caixa fecha e volta
##     cheia depois de VOLTA_MUNICAO segundos;
##   - "Kit médico": E devolve CURA de vida; o kit some e volta depois de VOLTA_MEDICO segundos.
##   - "Baú do Gato" (bau_gato): a Caixa da Bitonet (CaixaBitonet), paga e sorteia uma arma.
## A caixa e o kit do Montador são só rascunho: no jogo eles saem do lote e aparecem os modelos
## de ModeloItens (com a luz assada lida no lugar, como as criaturas).

const IDS_ITENS := ["caixa_municao", "kit_medico", "bau_gato"]
const DIST_USAR := 1.9
const VOLTA_MUNICAO := 45.0  # era 60: da onda 7 em diante uma onda gasta mais que pente + reserva
const VOLTA_MEDICO := 75.0
const CURA := 60.0
const TAMPA_ABERTA := -1.95
const LARGURA_ARMA := 0.82  # m que a arma ocupa na placa
## Outros nomes que a gente escreve no rótulo
const APELIDOS := {"escopeta": "escopta", "metralhadora": "smg", "furafila": "lutogun",
	"bia": "biatrix", "pistolard": "pistola", "ping": "pingpong", "pong": "pingpong",
	"pistolasduplas": "pingpong", "fibra": "katana", "espada": "katana",
	"grampo": "grampeador", "grampeadorpneumatico": "grampeador"}

var construtor: Construtor
var jogador: Jogador
var atirador: Atirador
var progressao: Progressao
var horda: Horda
## [{i, no, arma, preco, centro}]
var postos: Array = []
## [{i, tipo, no, modelo, tampa, balas, mat, centro, pronto, t}]
var itens: Array = []
## Caixa da Bitonet (null se o mapa não tem baú)
var caixa: CaixaBitonet
const Utilitarios = preload("res://scripts/utilitarios.gd")
var utilitarios: Utilitarios

var _perto: Dictionary = {}
var _aviso: Label
var _recado: Label
var _t_recado := 0.0
var _t := 0.0
var _t_luz := 0.0
var _fonte := SystemFont.new()


## Esconde o rascunho da caixa e do kit ANTES de juntar as malhas (no jogo entram os modelos).
static func esconder(c: Construtor) -> void:
	for i in c.pecas.size():
		if String(c.pecas[i]["id"]) in IDS_ITENS:
			c._nos[i].visible = false


static func _normalizar(t: String) -> String:
	var r := ""
	for ch in t.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			r += ch
	return r


## Índice da arma que o rótulo da placa pede (ou -1).
static func arma_do_rotulo(armas: Array, rotulo: String) -> int:
	var r := _normalizar(rotulo)
	r = APELIDOS.get(r, r)
	for i in armas.size():
		if _normalizar(armas[i]["id"]) == r or _normalizar(armas[i]["nome"]) == r:
			return i
	return -1


func ligar(c: Construtor, j: Jogador, at: Atirador, prog: Progressao, h: Horda, hud: CanvasLayer) -> void:
	construtor = c
	jogador = j
	atirador = at
	progressao = prog
	horda = h
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700
	var baus: Array = []
	for i in c.pecas.size():
		match String(c.pecas[i]["id"]):
			"arma_parede":
				_montar_posto(i)
			"caixa_municao", "kit_medico":
				_montar_item(i)
			"bau_gato":
				baus.append(i)
	if not baus.is_empty():
		caixa = CaixaBitonet.new()
		caixa.name = "CaixaBitonet"
		add_child(caixa)
		caixa.montar(self, atirador, c, baus)
	_montar_hud(hud)
	utilitarios = Utilitarios.new()
	add_child(utilitarios)
	utilitarios.ligar(self, hud)


func desligar() -> void:
	if is_instance_valid(utilitarios):
		utilitarios.desligar()
	if is_instance_valid(_aviso):
		_aviso.queue_free()
	if is_instance_valid(_recado):
		_recado.queue_free()
	if is_instance_valid(caixa):
		caixa.queue_free()
	caixa = null
	for p in postos:
		if is_instance_valid(p["no"]):
			p["no"].queue_free()
	for it in itens:
		if is_instance_valid(it["no"]):
			it["no"].queue_free()
	if construtor:
		for i in construtor.pecas.size():
			if construtor.pecas[i]["id"] in IDS_ITENS:
				construtor._nos[i].visible = true
			if construtor.pecas[i]["id"] in IDS_ITENS or construtor.pecas[i]["id"] == "arma_parede":
				construtor._aplicar_vis(construtor._nos[i], construtor.pecas[i])
	postos.clear()
	itens.clear()


# ------------------------------------------------------------------ montagem
func _montar_posto(i: int) -> void:
	var d: Dictionary = construtor.pecas[i]
	var k := arma_do_rotulo(atirador.armas, String(d["rotulo"]))
	if k < 0:
		push_warning("Arma na parede com rótulo desconhecido: '%s'" % d["rotulo"])
		return
	var arma: Dictionary = atirador.armas[k]
	var preco: int = int(d["preco"]) if int(d["preco"]) > 0 else 1000
	# a etiqueta flutuante do Montador ("LutoGun 1000") some no jogo: o preço fica na placa
	for e in construtor._nos[i].find_children("*", "Label3D", true, false):
		e.visible = false
	var no := Node3D.new()
	no.name = "Posto_%s" % arma["id"]
	add_child(no)
	no.global_transform = construtor._nos[i].global_transform
	var vista := _modelo_arma(String(arma["id"]))
	# arma deitada na placa, cano para a direita
	var caixa := _caixa_de(vista)
	var esc := LARGURA_ARMA / maxf(caixa.size.z, 0.05)
	var suporte := Node3D.new()
	suporte.name = "Arma"
	no.add_child(suporte)
	suporte.position = Vector3(0, 1.3, 0.1)
	suporte.rotation.y = -PI * 0.5
	suporte.scale = Vector3.ONE * esc
	suporte.add_child(vista)
	vista.position = -caixa.get_center()
	if arma["id"] == Atirador.ID_MOUSE:
		vista.rotation.z = -0.92  # deixa os botões e a rodinha visíveis na placa
	var placa := Label3D.new()
	placa.name = "Preco"
	placa.text = "%s  ·  %d" % [arma["nome"], preco]
	placa.font = _fonte
	placa.font_size = 34
	placa.pixel_size = 0.0019
	placa.outline_size = 0
	placa.modulate = Color("#2B2233")
	placa.double_sided = false
	placa.position = Vector3(0, 0.985, 0.04)
	no.add_child(placa)
	postos.append({"i": i, "no": no, "arma": k, "preco": preco,
		"centro": no.global_transform * Vector3(0, 1.3, 0.1)})


func _modelo_arma(id: String) -> Node3D:
	if id == "escopta":
		return ModeloEscopta.criar()
	if id == "katana":
		return ModeloKatana.criar()
	if id == "grampeador":
		return ModeloGrampeador.criar()
	if id == Atirador.ID_CAFE:
		return ModeloCafeteira.criar_mostra()
	if id == Atirador.ID_CHICOTE:
		return ModeloChicote.criar()
	if id == Atirador.ID_LATENCIA:
		return ModeloLatencia.criar()
	if id == Atirador.ID_LASER:
		return ModeloFibraLaser.criar()
	if id == Atirador.ID_TECLADO:
		return ModeloTecladoMecanico.criar()
	if id == DroneEntrega.FICHA["id"]:
		return ModeloDroneEntrega.criar(true)
	if id == Atirador.ID_CARIMBO:
		return ModeloCarimbo.criar_mostra()
	if id == Atirador.ID_MOUSE:
		var mouse := Node3D.new()
		mouse.add_child(ModeloMouseBumerangue.criar())
		mouse.add_child(ModeloMouseBumerangue.cabo_na_mao())
		return mouse
	if id == "pingpong":
		var par := Node3D.new()
		par.add_child(ModeloPingPong.criar(ModeloPingPong.PING))
		var pong := ModeloPingPong.criar(ModeloPingPong.PONG)
		pong.position = Vector3(-0.06, -0.035, 0.1)  # uma atrás da outra na placa
		par.add_child(pong)
		return par
	if Atirador.MODELOS.has(id):
		var n := (Atirador.MODELOS[id] as PackedScene).instantiate() as Node3D
		for e in n.find_children("*", "Label3D", true, false):
			e.visible = false  # visores da LutoGun: só na mão
		var energia := n.get_node_or_null("Energia")
		if energia:
			energia.free()  # raios da BIATRIX: são desenhados em volta da câmera, só servem na mão
		return n
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.06, 0.1, 0.32)
	mi.mesh = m
	return mi


static func _caixa_de(raiz: Node3D) -> AABB:
	var total := AABB()
	var primeiro := true
	var lista: Array = [raiz] if raiz is MeshInstance3D else []
	lista.append_array(raiz.find_children("*", "MeshInstance3D", true, false))
	for mi: MeshInstance3D in lista:
		if mi.mesh == null:
			continue
		# transform relativo à raiz
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != raiz:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		var b := t * mi.mesh.get_aabb()
		total = b if primeiro else total.merge(b)
		primeiro = false
	return total


func _montar_item(i: int) -> void:
	var d: Dictionary = construtor.pecas[i]
	var tipo := String(d["id"])
	var no := Node3D.new()
	no.name = "Item_%s_%d" % [tipo, i]
	add_child(no)
	no.global_transform = construtor._nos[i].global_transform
	no.scale = construtor._esc(d)
	var mat := ShaderMaterial.new()
	mat.shader = Zumbi.shader()
	var modelo := Node3D.new()
	modelo.name = "Modelo"
	no.add_child(modelo)
	var it := {"i": i, "tipo": tipo, "no": no, "modelo": modelo, "mat": mat, "pronto": true, "t": 0.0,
		"tampa": null, "balas": null, "centro": no.global_position + Vector3(0, 0.2, 0)}
	if tipo == "caixa_municao":
		_mi(modelo, ModeloItens.malha("municao_corpo"), mat)
		var tampa := _mi(modelo, ModeloItens.malha("municao_tampa"), mat)
		tampa.position = ModeloItens.DOBRADICA
		tampa.rotation.x = TAMPA_ABERTA
		it["tampa"] = tampa
		it["balas"] = _mi(modelo, ModeloItens.malha("municao_balas"), mat)
	else:
		_mi(modelo, ModeloItens.malha("medico"), mat)
	itens.append(it)
	Zumbi.aplicar_luz(mat, no.global_position + Vector3(0, 0.6, 0))


func _mi(pai: Node3D, malha: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _montar_hud(hud: CanvasLayer) -> void:
	_aviso = Label.new()
	_aviso.name = "AvisoLoja"
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -360
	_aviso.offset_right = 360
	_aviso.offset_top = 60
	_aviso.offset_bottom = 100
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.add_theme_font_override("font", _fonte)
	_aviso.add_theme_font_size_override("font_size", 20)
	_aviso.add_theme_color_override("font_outline_color", Color("#211C2B"))
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.visible = false
	hud.add_child(_aviso)
	# recado curto no alto da tela (ex.: "A Caixa da Bitonet mudou de lugar!")
	_recado = _aviso.duplicate() as Label
	_recado.name = "RecadoLoja"
	_recado.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_recado.offset_left = -360
	_recado.offset_right = 360
	_recado.offset_top = 79
	_recado.offset_bottom = 109
	_recado.add_theme_color_override("font_color", Color("#C9A6F2"))
	hud.add_child(_recado)


## Mostra um recado por 3 s.
func avisar(texto: String) -> void:
	if not is_instance_valid(_recado):
		return
	_recado.text = texto
	_recado.visible = true
	_t_recado = 3.0


# ------------------------------------------------------------------ uso
## Usa o que está perto (o mesmo que apertar E). Devolve true se fez alguma coisa.
func usar(alvo: Dictionary) -> bool:
	if alvo.has("servico"):
		return utilitarios.usar(alvo)
	if alvo.has("bau"):
		return caixa.usar(alvo, _pagar)
	if alvo.has("arma"):
		return _usar_posto(alvo)
	return _usar_item(alvo)


func _usar_posto(p: Dictionary) -> bool:
	var k: int = p["arma"]
	if not atirador.possui[k]:
		if progressao.pontos < int(p["preco"]):
			return false
		progressao.dar_pontos(-int(p["preco"]))
		atirador.dar_arma(k)
		return true
	var preco := _preco_municao(p)
	if not atirador.precisa_municao(k) or progressao.pontos < preco:
		return false
	progressao.dar_pontos(-preco)
	atirador.encher_municao(k)
	return true


func _pagar(preco: int) -> bool:
	if progressao == null or progressao.pontos < preco:
		return false
	progressao.dar_pontos(-preco)
	return true


func _preco_municao(p: Dictionary) -> int:
	return int(ceil(int(p["preco"]) * 0.5 / 10.0)) * 10


func _usar_item(it: Dictionary) -> bool:
	if not it["pronto"]:
		return false
	if it["tipo"] == "caixa_municao":
		if not atirador.precisa_municao():
			return false
		atirador.encher_municao()
		it["pronto"] = false
		it["t"] = VOLTA_MUNICAO
		var tw := create_tween()
		tw.tween_property(it["tampa"], "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		(it["balas"] as Node3D).visible = false
	else:
		if horda == null or horda.vida_jogador >= horda.vida_max - 0.5:
			return false
		horda.curar(CURA)
		it["pronto"] = false
		it["t"] = VOLTA_MEDICO
		var tw := create_tween()
		tw.tween_property(it["modelo"], "scale", Vector3.ONE * 1.15, 0.08)
		tw.tween_property(it["modelo"], "scale", Vector3.ONE * 0.001, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void: (it["modelo"] as Node3D).visible = false)
	return true


func _voltar(it: Dictionary) -> void:
	it["pronto"] = true
	var modelo: Node3D = it["modelo"]
	if it["tipo"] == "caixa_municao":
		(it["balas"] as Node3D).visible = true
		create_tween().tween_property(it["tampa"], "rotation:x", TAMPA_ABERTA, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		modelo.visible = true
		modelo.scale = Vector3.ONE * 0.001
		create_tween().tween_property(modelo, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	_t += delta
	for it in itens:
		if not it["pronto"]:
			it["t"] -= delta
			if it["t"] <= 0.0:
				_voltar(it)
		# brilhinho quando dá para pegar
		var mat: ShaderMaterial = it["mat"]
		mat.set_shader_parameter("flash", (0.05 + 0.05 * sin(_t * 3.2)) if it["pronto"] else 0.0)
	_t_luz -= delta
	if _t_luz <= 0.0:
		_t_luz = 2.0
		for it in itens:
			Zumbi.aplicar_luz(it["mat"], (it["no"] as Node3D).global_position + Vector3(0, 0.6, 0))
	if _t_recado > 0.0:
		_t_recado -= delta
		if _t_recado <= 0.0 and is_instance_valid(_recado):
			_recado.visible = false
	_perto = {} if jogador.travado else _mais_perto()
	if jogador.travado or not _perto.is_empty():
		utilitarios.ocultar_dica()
	_atualizar_aviso()


func _mais_perto() -> Dictionary:
	var olho := jogador.camera.global_position
	var frente := -jogador.camera.global_basis.z
	var melhor := DIST_USAR
	var achado: Dictionary = {}
	var listas: Array = [postos, itens]
	if caixa:
		listas.append(caixa.alvos())
	for lista: Array in listas:
		for x: Dictionary in lista:
			var c: Vector3 = x["centro"]
			var dist := c.distance_to(olho)
			# item no chão: conta a distância "de pé" (o olho fica 1,6 m acima)
			if x.has("bau"):
				dist = Vector2(c.x - olho.x, c.z - olho.z).length() + maxf(absf(c.y - olho.y) - 1.6, 0.0) - 0.3
			elif not x.has("arma"):
				dist = Vector2(c.x - olho.x, c.z - olho.z).length() + maxf(absf(c.y - olho.y) - 1.6, 0.0)
			if dist < melhor and (c - olho).normalized().dot(frente) > -0.1:
				melhor = dist
				achado = x
	if achado.is_empty():
		return utilitarios.procurar(olho, frente)
	return achado


func texto_do_aviso(x: Dictionary) -> Array:
	## [texto, pode_usar]
	if x.is_empty():
		return ["", false]
	if x.has("servico"):
		return utilitarios.texto(x)
	if x.has("bau"):
		return caixa.texto(x, progressao.pontos if progressao else 0)
	if x.has("arma"):
		var arma: Dictionary = atirador.armas[x["arma"]]
		if not atirador.possui[x["arma"]]:
			var preco: int = x["preco"]
			if progressao.pontos >= preco:
				return ["E: comprar %s  (%d pts)%s" % [arma["nome"], preco, atirador.texto_da_troca(x["arma"])], true]
			return ["%s: precisa de %d pts" % [arma["nome"], preco], false]
		if arma["id"] == Atirador.ID_MOUSE or atirador.corpo_a_corpo(x["arma"]):
			return ["%s: já é sua" % arma["nome"], false]
		if not atirador.precisa_municao(x["arma"]):
			return ["%s: munição cheia" % arma["nome"], false]
		var pm := _preco_municao(x)
		if progressao.pontos >= pm:
			return ["E: munição da %s  (%d pts)" % [arma["nome"], pm], true]
		return ["Munição da %s: precisa de %d pts" % [arma["nome"], pm], false]
	if x["tipo"] == "caixa_municao":
		if not x["pronto"]:
			return ["Caixa vazia: volta em %d s" % ceili(x["t"]), false]
		if not atirador.precisa_municao():
			return ["Munição cheia", false]
		return ["E: pegar munição", true]
	if not x["pronto"]:
		return ["Kit usado: volta em %d s" % ceili(x["t"]), false]
	if horda == null or horda.vida_jogador >= horda.vida_max - 0.5:
		return ["Vida cheia", false]
	return ["E: usar kit médico  (+%d de vida)" % int(CURA), true]


func _atualizar_aviso() -> void:
	if not is_instance_valid(_aviso):
		return
	var porta: bool = progressao != null and not progressao._porta_perto.is_empty()
	var info := texto_do_aviso(_perto)
	_aviso.visible = not porta and info[0] != ""
	if _aviso.visible and _aviso.text != info[0]:
		_aviso.text = info[0]
		_aviso.add_theme_color_override("font_color", Color("#FFF0CF") if info[1] else Color("#E8A0A8"))


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_E:
		return
	if jogador.travado or _perto.is_empty() or (progressao != null and not progressao._porta_perto.is_empty()):
		return
	if usar(_perto):
		get_viewport().set_input_as_handled()
