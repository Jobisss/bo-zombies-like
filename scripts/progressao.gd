class_name Progressao
extends Node
## Progressão por áreas, no modo de teste (estilo "portas pagas" do modo zumbi):
##   - o jogador começa na área "Início" (onde está o Início do jogador) com PONTOS_INICIAIS;
##   - acerto em monstro dá PONTOS_ACERTO, abate dá PONTOS_ABATE;
##   - cada "Porta paga" do mapa fecha uma área: o rótulo dela é o nome da área e o preço é o custo.
##     Perto dela aparece "E: abrir <área> (<preço>)". Com pontos suficientes, a porta afunda no chão
##     e a área fica liberada. Várias portas com o mesmo rótulo abrem juntas (área com 2 entradas);
##   - cada "Ponto de nascimento" tem o rótulo da área dele. Só nascem monstros nos pontos das áreas
##     liberadas (pontos_ativos()). Rótulo vazio ou "Início" = área inicial.
## Enquanto não há zumbis de verdade, cada ponto ativo ganha um boneco de treino (levanta sozinho),
## para dar para juntar pontos e testar a progressão.
## Tecla P (só no teste): +1000 pontos, para testar sem precisar atirar.

signal pontos_mudaram(total: int)
signal area_liberada(nome: String)
## Qualquer porta paga que abriu (comprada, da história ou a 2ª porta de uma área já liberada):
## a Horda refaz a malha de navegação, senão as criaturas não sabem que dá para passar por ela.
signal porta_aberta(p: Dictionary)

const INICIO := "Início"
const PONTOS_INICIAIS := 500
const PONTOS_ACERTO := 10
const PONTOS_ABATE := 60
const PONTOS_ABATE_CABECA := 100
const DIST_USAR := 2.4  # m da porta para aparecer o aviso
const TEMPO_ABRIR := 0.8
const MARCADORES := ["ponto_nascimento", "spawn_jogador", "marcador_zona"]
const HudPontos := preload("res://scripts/hud_pontos.gd")

var construtor: Construtor
var jogador: Jogador
var pontos := PONTOS_INICIAIS
var liberadas: Dictionary = {INICIO: true}
var atirador: Atirador
## [{i, no, area, preco, aberta}]
var portas: Array = []
## [{i, pos, area, boneco}]
var nascimentos: Array = []
## Bonecos de treino que fazem papel de monstro (um por ponto ativo).
var com_bonecos := true
## Zonas do mapa ("Marcador de zona": o rótulo é o nome da área). [{nome, r: Rect2}]
## Com zonas, só nascem criaturas na zona onde o jogador está e nas vizinhas já abertas
## (como no modo zumbi: correu para longe, a horda vem atrás). Sem zonas, vale toda área liberada.
var zonas: Array = []
## [{a, b, porta}]: as zonas a e b se ligam pela porta paga "porta".
var ligacoes: Array = []
var zona_jogador := INICIO

var _aviso: Label
var _placar: HudPontos
var _porta_perto: Dictionary = {}
var _refazer: Dictionary = {}
var _fonte := SystemFont.new()


static func nome_area(rotulo: String) -> String:
	var r := rotulo.strip_edges()
	return INICIO if r == "" or r.to_lower() in ["inicio", "início", "zona"] else r


## Esconde os marcadores do Montador (início, pontos de nascimento, zonas) ANTES de juntar as malhas:
## escondidos, eles não entram nos lotes e não aparecem no jogo.
static func esconder_marcadores(c: Construtor) -> void:
	for i in c.pecas.size():
		if String(c.pecas[i]["id"]) in MARCADORES:
			c._nos[i].visible = false


func ligar(c: Construtor, j: Jogador, at: Atirador, hud: CanvasLayer) -> void:
	construtor = c
	jogador = j
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 700
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		var no := c._nos[i]
		match String(d["id"]):
			"porta_paga":
				portas.append({"i": i, "no": no, "area": nome_area(d["rotulo"]),
					"preco": int(d["preco"]) if int(d["preco"]) > 0 else 750, "aberta": false})
				# a etiqueta flutuante do Montador ("Zona 750") some no jogo: o aviso aparece perto
				for e in no.find_children("*", "Label3D", true, false):
					e.visible = false
			"ponto_nascimento":
				nascimentos.append({"i": i, "pos": no.global_position, "giro": no.global_rotation.y,
					"area": nome_area(d["rotulo"]), "boneco": null})
				no.visible = false  # marcador do Montador: no jogo não aparece
			"spawn_jogador", "marcador_zona":
				no.visible = false
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		if String(d["id"]) == "marcador_zona":
			zonas.append({"nome": nome_area(d["rotulo"]), "r": c._pegada(d, Catalogo.aabb("marcador_zona", c._esc(d)))})
	_ligar_zonas()
	if not zonas.is_empty():
		var z0 := zona_em(j.global_position)
		zona_jogador = z0 if z0 != "" else INICIO
		if not nascimentos.is_empty():  # no estande as zonas são só placas de distância
			jogador.dentro_do_mapa = dentro_do_mapa
	atirador = at
	if atirador:
		atirador.acertou.connect(_ao_acertar)
	_montar_hud(hud)
	_atualizar_bonecos()
	pontos_mudaram.emit(pontos)


func desligar() -> void:
	if is_instance_valid(jogador):
		jogador.dentro_do_mapa = Callable()
	for n in nascimentos:
		if is_instance_valid(n["boneco"]):
			n["boneco"].queue_free()
	if is_instance_valid(_aviso):
		_aviso.queue_free()
	if is_instance_valid(_placar):
		_placar.queue_free()
	if construtor:
		for i in _refazer:
			if int(i) < construtor._nos.size():
				construtor._refazer_no(int(i))
		# marcadores escondidos voltam a aparecer no Montador
		for i in construtor.pecas.size():
			if construtor.pecas[i]["id"] in MARCADORES:
				construtor._nos[i].visible = true
				construtor._aplicar_vis(construtor._nos[i], construtor.pecas[i])
	_refazer.clear()
	portas.clear()
	nascimentos.clear()


## Pontos de nascimento das áreas liberadas (onde os monstros podem nascer agora).
## Com zonas: só os da zona do jogador e das vizinhas ligadas por porta já aberta.
func pontos_ativos() -> Array:
	var perto := zonas_perto()
	return nascimentos.filter(func(n: Dictionary) -> bool:
		return liberadas.has(n["area"]) and (perto.is_empty() or perto.has(n["area"])))


## Zona onde o ponto está ("" se fora de todas).
func zona_em(p: Vector3) -> String:
	for z in zonas:
		if (z["r"] as Rect2).has_point(Vector2(p.x, p.z)):
			return z["nome"]
	return ""


## As zonas cobrem todo o mapa jogável; FOLGA_MAPA perdoa quem está rente à parede de fora.
const FOLGA_MAPA := 0.5
func dentro_do_mapa(p: Vector3) -> bool:
	for z in zonas:
		if (z["r"] as Rect2).grow(FOLGA_MAPA).has_point(Vector2(p.x, p.z)):
			return true
	return false


## Zona do jogador e vizinhas abertas (vazio = mapa sem zonas).
func zonas_perto() -> Dictionary:
	if zonas.is_empty():
		return {}
	var perto := {zona_jogador: true}
	for l in ligacoes:
		if not l["porta"]["aberta"]:
			continue
		if l["a"] == zona_jogador:
			perto[l["b"]] = true
		elif l["b"] == zona_jogador:
			perto[l["a"]] = true
	return perto


## Cada porta paga liga a zona da frente com a de trás.
func _ligar_zonas() -> void:
	ligacoes.clear()
	if zonas.is_empty():
		return
	for p in portas:
		var no: Node3D = p["no"]
		var n := no.global_basis.z.normalized()
		var c := no.global_position
		var a := zona_em(c + n * 1.2)
		var b := zona_em(c - n * 1.2)
		if a != "" and b != "" and a != b:
			ligacoes.append({"a": a, "b": b, "porta": p})


func areas() -> Array:
	var lista: Array = [INICIO]
	for p in portas:
		if not lista.has(p["area"]):
			lista.append(p["area"])
	return lista


func dar_pontos(qtd: int) -> void:
	pontos = maxi(pontos + qtd, 0)
	pontos_mudaram.emit(pontos)


func _ao_acertar(tipo: String, _dano: int) -> void:
	# cada arma pode render mais pontos ("pontos" no armas.json; a Pistola RD dá o dobro)
	var mult := float(atirador.arma().get("pontos", 1.0)) if is_instance_valid(atirador) else 1.0
	if tipo == "morte":
		var cabeca: bool = is_instance_valid(atirador) and atirador.ultimo_cabeca
		var ouro: bool = is_instance_valid(atirador) and atirador.arma()["id"] == "pistola" and Turbo.no_maximo(atirador.arma())
		dar_pontos(Turbo.PONTOS_OURO if ouro else roundi((PONTOS_ABATE_CABECA if cabeca else PONTOS_ABATE) * mult))
	else:
		dar_pontos(roundi(PONTOS_ACERTO * mult))


## Tenta abrir a porta (paga com os pontos). Devolve true se abriu.
func comprar(p: Dictionary) -> bool:
	if p["aberta"] or p.get("missao", false) or pontos < int(p["preco"]):
		return false
	dar_pontos(-int(p["preco"]))
	if liberadas.has(p["area"]):
		_abrir(p)  # a área já foi liberada por outra porta (ex.: portão da história): abre só esta
	else:
		liberar(p["area"])
	return true


## Libera a área: abre todas as portas dela e acorda os pontos de nascimento dela.
func liberar(area: String) -> void:
	if liberadas.has(area):
		return
	liberadas[area] = true
	for p in portas:
		if p["area"] == area and not p["aberta"] and not p.get("missao", false):
			_abrir(p)
	_atualizar_bonecos()
	area_liberada.emit(area)


## Portão da história: abre só esta porta e libera a área dela (sem abrir as outras portas da área).
func abrir_pela_missao(p: Dictionary) -> void:
	if p["aberta"]:
		return
	_abrir(p)
	if not liberadas.has(p["area"]):
		liberadas[p["area"]] = true
		_atualizar_bonecos()
		area_liberada.emit(p["area"])


## Porta que liga as zonas a e b (em qualquer ordem), ou {}.
func porta_entre(a: String, b: String) -> Dictionary:
	for l in ligacoes:
		if (l["a"] == a and l["b"] == b) or (l["a"] == b and l["b"] == a):
			return l["porta"]
	return {}


func _abrir(p: Dictionary) -> void:
	p["aberta"] = true
	var no: Node3D = p["no"]
	_refazer[p["i"]] = true
	construtor.soltar_malhas(no)  # sai do lote para poder afundar
	for f in no.find_children("*", "CollisionShape3D", true, false):
		(f as CollisionShape3D).set_deferred("disabled", true)
	var tw := no.create_tween()
	tw.tween_property(no, "position:y", no.position.y - 3.3, TEMPO_ABRIR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: no.visible = false)
	_acender_luzes_porta(no.global_position)
	_enrolar_portoes(no.global_position)
	porta_aberta.emit(p)


## Luz da porta (lampada_porta_salao): âmbar enquanto trancada, ciano quando abre.
const COR_LUZ_ABERTA := Color("#5FE3F0")
func _acender_luzes_porta(centro: Vector3) -> void:
	for i in construtor.pecas.size():
		var id := String(construtor.pecas[i]["id"])
		if not Catalogo.pecas()[id].get("luz_porta", false):
			continue
		var luz: Node3D = construtor._nos[i]
		if Vector2(luz.global_position.x - centro.x, luz.global_position.z - centro.z).length() > 3.2:
			continue
		construtor.soltar_malhas(luz)
		_refazer[i] = true
		for mi in luz.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).has_meta("tela"):
				(mi as MeshInstance3D).material_override = Catalogo.material(COR_LUZ_ABERTA, true)


## Portão de enrolar (peça com "enrolar"): a cortina sobe para dentro do rolo quando a porta abre.
func _enrolar_portoes(centro: Vector3) -> void:
	for i in construtor.pecas.size():
		var id := String(construtor.pecas[i]["id"])
		var def: Dictionary = Catalogo.pecas()[id]
		if def.get("porta_dupla", false):
			_correr_folhas(i, centro)
			continue
		if not def.get("enrolar", false):
			continue
		var portao: Node3D = construtor._nos[i]
		if Vector2(portao.global_position.x - centro.x, portao.global_position.z - centro.z).length() > 3.2:
			continue
		construtor.soltar_malhas(portao)
		_refazer[i] = true
		var som := SonsCenas.de(self)
		if som:
			som.tocar("portao_enrolar")
		for filho in portao.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if not mi.has_meta("cortina"):
				continue
			var topo := 3.0  # a cortina enrola até a caixa do rolo (3 m)
			var y0 := mi.position.y
			var tw := mi.create_tween()
			tw.tween_method(func(t: float) -> void:
				# t = 0 fechado, 1 aberto: encolhe para cima mantendo o topo em 3 m
				var s := maxf(1.0 - t, 0.03)
				mi.scale.y = s
				mi.position.y = topo - (topo - y0) * s,
				0.0, 1.0, TEMPO_ABRIR * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Porta dupla (casa de máquinas da Arena): as folhas verdes correm para dentro dos blocos dos lados.
func _correr_folhas(i: int, centro: Vector3) -> void:
	var casa: Node3D = construtor._nos[i]
	if Vector2(casa.global_position.x - centro.x, casa.global_position.z - centro.z).length() > 3.2:
		return
	construtor.soltar_malhas(casa)
	_refazer[i] = true
	for filho in casa.find_children("*", "MeshInstance3D", true, false):
		var mi := filho as MeshInstance3D
		var lado := -1.0 if mi.has_meta("folha_esq") else (1.0 if mi.has_meta("folha_dir") else 0.0)
		if lado == 0.0:
			continue
		var tw := mi.create_tween()
		tw.tween_property(mi, "position:x", mi.position.x + lado * 1.95, TEMPO_ABRIR * 1.6) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _atualizar_bonecos() -> void:
	if not com_bonecos:
		return
	for n in nascimentos:
		var ativo: bool = liberadas.has(n["area"])
		if ativo and not is_instance_valid(n["boneco"]):
			var b := Boneco.new(false, true)
			b.name = "Monstro_%d" % n["i"]
			add_child(b)
			b.global_position = n["pos"]
			b.rotation.y = n["giro"]
			n["boneco"] = b


# ------------------------------------------------------------------ HUD e tecla E
func _montar_hud(hud: CanvasLayer) -> void:
	_placar = HudPontos.new()
	_placar.name = "Pontos"
	hud.add_child(_placar)
	_placar.iniciar(pontos)
	pontos_mudaram.connect(_placar.atualizar)
	_aviso = Label.new()
	_aviso.name = "AvisoPorta"
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -360
	_aviso.offset_right = 360
	_aviso.offset_top = 60
	_aviso.offset_bottom = 100
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo(_aviso, 20, Color("#FFF0CF"))
	_aviso.visible = false
	hud.add_child(_aviso)


func _estilo(l: Label, tam: int, cor: Color) -> void:
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _fonte)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("#211C2B"))
	l.add_theme_constant_override("outline_size", 8)


func _process(_delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	if not zonas.is_empty():
		var z := zona_em(jogador.global_position)
		if z != "":
			zona_jogador = z
	_porta_perto = {}
	var melhor := DIST_USAR
	var olho := jogador.camera.global_position
	var frente := -jogador.camera.global_basis.z
	for p in portas:
		if p["aberta"]:
			continue
		var no: Node3D = p["no"]
		var caixa := Catalogo.aabb("porta_paga", construtor._esc(construtor.pecas[p["i"]]))
		var centro := no.global_transform * caixa.get_center()
		# distância até o plano da porta (ela é larga): ponto mais perto dentro da caixa
		var local := no.global_transform.affine_inverse() * olho
		var perto := no.global_transform * Vector3(clampf(local.x, caixa.position.x, caixa.end.x),
			clampf(local.y, caixa.position.y, caixa.end.y), clampf(local.z, caixa.position.z, caixa.end.z))
		var dist := perto.distance_to(olho)
		if dist < melhor and (centro - olho).normalized().dot(frente) > -0.2 \
				and (jogador.alcanca(perto, no) or jogador.alcanca(centro, no)):
			melhor = dist
			_porta_perto = p
	if is_instance_valid(_aviso):
		_aviso.visible = not _porta_perto.is_empty()
		if _aviso.visible:
			var preco: int = _porta_perto["preco"]
			if _porta_perto.get("missao", false):
				_aviso.text = "%s: %s" % [_porta_perto["area"], _porta_perto.get("dica", "trancado")]
				_aviso.add_theme_color_override("font_color", Color("#E8A0A8"))
				return
			_aviso.text = ("E: abrir %s  (%d pts)" if pontos >= preco else "%s: precisa de %d pts") % [_porta_perto["area"], preco]
			_aviso.add_theme_color_override("font_color", Color("#FFF0CF") if pontos >= preco else Color("#E8A0A8"))


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_E and not _porta_perto.is_empty():
		if comprar(_porta_perto):
			get_viewport().set_input_as_handled()
	elif event.keycode == KEY_P:
		dar_pontos(1000)
