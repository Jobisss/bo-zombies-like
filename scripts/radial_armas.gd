class_name RadialArmas
extends Control
## Menu radial de armas (ARSENAL), no estilo do concept do Jobiss (18/12):
## segura Q (ou Tab), o tempo fica bem lento (TEMPO_LENTO, sem parar), a roda aparece com até
## POR_PAGINA armas em 3D (o mesmo modelo da mão, fotografado uma vez numa SubViewport), o mouse
## aponta a fatia (vale dentro ou fora da roda: só o ângulo conta), o meio mostra nome, raridade,
## dano, cadência e munição; o scroll troca de página; soltar a tecla (ou clicar) equipa.

const TECLAS := [KEY_Q, KEY_TAB]
const TEMPO_LENTO := 0.12
const POR_PAGINA := 8
const RAIO := 250.0
const RAIO_MEIO := 104.0
const ZONA_MORTA := 26.0  # px de mouse antes de escolher alguma fatia
const TAM_ICONE := 192
const TINTA := Color("#2A1B2E")
const CREME := Color("#F6E7CC")
const VINHO := Color("#4C2139")
const VINHO_ESCURO := Color("#3A1A2C")
const ROSA := Color("#F27BAE")
const NOMES_RARIDADE := {"comum": "COMUM", "incomum": "INCOMUM", "rara": "RARA", "lendaria": "LENDÁRIA", "": "INICIAL"}
const CORES_RARIDADE := {"comum": Color("#E8E2D4"), "incomum": Color("#8FE3B9"), "rara": Color("#C9A6F2"),
	"lendaria": Color("#F7CF5A"), "": Color("#9ED9B0")}

var atirador: Atirador
var jogador: Jogador
var aberto := false
var escolha := -1  # índice em atirador.armas
var pagina := 0
var _lista: Array[int] = []
var _tecla := KEY_Q
var _mouse := Vector2.ZERO
var _abrir := 0.0
var _fonte := SystemFont.new()
var _fonte_fina := SystemFont.new()
var _icones: Dictionary = {}  # id -> SubViewport (foto feita uma vez)
var _maximos := {"dano": 1.0, "cadencia": 1.0, "municao": 1.0}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800
	_fonte_fina.font_names = _fonte.font_names
	_fonte_fina.font_weight = 600
	visible = false


func _input(event: InputEvent) -> void:
	if atirador == null or jogador == null:
		return
	if event is InputEventKey and event.keycode in TECLAS and not event.echo:
		if event.pressed and not aberto and not Qte.ativo:
			_tecla = event.keycode
			abrir()
		elif not event.pressed and aberto and event.keycode == _tecla:
			fechar(true)
		get_viewport().set_input_as_handled()
	elif aberto and event is InputEventMouseMotion:
		_mouse += event.relative
		if _mouse.length() > RAIO:
			_mouse = _mouse.normalized() * RAIO
		_atualizar_escolha()
		get_viewport().set_input_as_handled()  # a câmera não gira com o menu aberto
	elif aberto and event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				fechar(true)
			MOUSE_BUTTON_WHEEL_UP:
				trocar_pagina(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				trocar_pagina(1)
		get_viewport().set_input_as_handled()


func paginas() -> int:
	return maxi(ceili(float(_lista.size()) / POR_PAGINA), 1)


## Armas da página atual (índices em atirador.armas).
func da_pagina() -> Array[int]:
	var l: Array[int] = []
	for k in range(pagina * POR_PAGINA, mini((pagina + 1) * POR_PAGINA, _lista.size())):
		l.append(_lista[k])
	return l


func abrir() -> void:
	if jogador.travado or atirador.bloqueado or atirador.maos_ocupadas:
		return
	_lista = atirador.donas()
	if _lista.size() < 2:
		return
	aberto = true
	visible = true
	_mouse = Vector2.ZERO
	escolha = atirador.indice
	pagina = maxi(_lista.find(escolha), 0) / POR_PAGINA
	_abrir = 0.0
	_calcular_maximos()
	for i in da_pagina():
		_icone(String(atirador.armas[i]["id"]))
	Engine.time_scale = TEMPO_LENTO
	queue_redraw()


## troca: true = equipa a fatia escolhida.
func fechar(troca: bool) -> void:
	if not aberto:
		return
	aberto = false
	visible = false
	# volta sempre ao normal: guardar o tempo de antes prendia o jogo na câmera lenta quando o
	# menu abria no meio do impacto de um tiro ou da entrada de um chefe
	if not Qte.ativo:
		Engine.time_scale = 1.0
	if troca and escolha >= 0 and escolha != atirador.indice:
		atirador.trocar_para(escolha)


func trocar_pagina(d: int) -> void:
	var n := paginas()
	if n < 2:
		return
	pagina = (pagina + d + n) % n
	for i in da_pagina():
		_icone(String(atirador.armas[i]["id"]))
	escolha = -1
	_atualizar_escolha()
	if escolha < 0:
		escolha = da_pagina()[0]
	queue_redraw()


## Fatia na direção do mouse: a 1ª arma da página fica em cima, as outras seguem no sentido do
## relógio. Só o ângulo conta (fora da roda também vale).
func fatia_do(dir: Vector2) -> int:
	var l := da_pagina()
	if l.is_empty() or dir.length() < ZONA_MORTA:
		return -1
	var passo := TAU / float(l.size())
	var ang := fposmod(atan2(dir.x, -dir.y) + passo * 0.5, TAU)
	return l[int(ang / passo) % l.size()]


func _atualizar_escolha() -> void:
	var f := fatia_do(_mouse)
	if f >= 0:
		escolha = f
	queue_redraw()


func _process(delta: float) -> void:
	if not aberto:
		return
	if jogador.travado or Qte.ativo:
		fechar(false)
		return
	Engine.time_scale = TEMPO_LENTO  # o fim do impacto de um tiro não acelera o menu aberto
	# o tempo está lento: a animação usa o tempo de verdade
	_abrir = minf(_abrir + delta / maxf(Engine.time_scale, 0.01) * 6.0, 1.0)
	queue_redraw()


# ------------------------------------------------------------------ fotos das armas em 3D
## Cada arma é fotografada uma vez numa SubViewport própria (mundo separado, fundo transparente,
## câmera ortográfica de lado, cano para a direita); a foto fica guardada para as próximas vezes.
func _icone(id: String) -> Texture2D:
	if _icones.has(id):
		return (_icones[id] as SubViewport).get_texture()
	var vp := SubViewport.new()
	vp.name = "Icone_" + id
	vp.size = Vector2i(TAM_ICONE, TAM_ICONE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var raiz := Node3D.new()
	vp.add_child(raiz)
	var modelo := RadialArmas.modelo_da_arma(id)
	raiz.add_child(modelo)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35, 50, 0)
	luz.light_energy = 1.1
	raiz.add_child(luz)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.75
	amb.environment = env
	raiz.add_child(amb)
	# enquadra pela caixa das malhas
	var caixa := AABB()
	var primeira := true
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.get_aabb() if m.is_inside_tree() else _transf_ate(m, modelo) * m.get_aabb()
		caixa = b if primeira else caixa.merge(b)
		primeira = false
	if primeira:
		caixa = AABB(Vector3(-0.1, -0.1, -0.2), Vector3(0.2, 0.2, 0.4))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(caixa.size.z, caixa.size.y) * 1.12 + 0.02
	var centro := caixa.get_center()
	raiz.add_child(cam)
	cam.position = centro + Vector3(4.0, 0.9, 0.0)
	cam.look_at_from_position(cam.position, centro, Vector3.UP)
	cam.near = 0.05
	cam.far = 20.0
	add_child(vp)
	_icones[id] = vp
	return vp.get_texture()


static func _transf_ate(no: Node3D, raiz: Node3D) -> Transform3D:
	var t := Transform3D()
	var n: Node = no
	while n != null and n != raiz:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## O mesmo modelo que o Atirador põe na mão, sem mãos nem efeitos. Arma nova com uma classe
## Modelo<Nome> (ex.: ModeloMouseBumerangue) que tenha criar() também entra sozinha.
static func modelo_da_arma(id: String) -> Node3D:
	var raiz := Node3D.new()
	if Atirador.MODELOS.has(id):
		raiz.add_child((Atirador.MODELOS[id] as PackedScene).instantiate())
		return raiz
	match id:
		"escopta":
			raiz.add_child(ModeloEscopta.criar())
			return raiz
		"pingpong":
			var a := ModeloPingPong.criar(ModeloPingPong.PING)
			var b := ModeloPingPong.criar(ModeloPingPong.PONG)
			b.position = Vector3(-0.09, -0.02, 0.05)
			raiz.add_child(a)
			raiz.add_child(b)
			return raiz
		"grampeador":
			raiz.add_child(ModeloGrampeador.criar())
			return raiz
		"katana":
			var k := ModeloKatana.criar()
			raiz.add_child(k)
			return raiz
	# procura uma classe Modelo<Nome> com criar()
	var nome := "Modelo" + id.to_pascal_case()
	for c in ProjectSettings.get_global_class_list():
		if String(c["class"]) == nome:
			var scr: Script = load(String(c["path"]))
			for f in ["criar", "criar_chaleira"]:
				if scr and scr.has_method(f):
					var n = scr.call(f)
					if n is Node3D:
						raiz.add_child(n)
						return raiz
	var cx := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.1, 0.32)
	cx.mesh = bm
	raiz.add_child(cx)
	return raiz


# ------------------------------------------------------------------ informações
func _calcular_maximos() -> void:
	for a in atirador.armas:
		_maximos["dano"] = maxf(_maximos["dano"], _dano(a))
		_maximos["cadencia"] = maxf(_maximos["cadencia"], float(a.get("rpm", 60)))
		_maximos["municao"] = maxf(_maximos["municao"], float(a.get("pente", 1)) + float(a.get("reserva", 0)))


static func _dano(a: Dictionary) -> float:
	return float(a.get("dano", 0)) * float(maxi(int(a.get("bagos", 1)), 1))


func _raridade(a: Dictionary) -> String:
	var r := String(a.get("raridade", ""))
	if r == "":
		r = String(CaixaBitonet.RARIDADE_PADRAO.get(String(a["id"]), ""))
	return r


# ------------------------------------------------------------------ desenho
func _draw() -> void:
	if not aberto or _lista.is_empty():
		return
	var c := size * 0.5 + Vector2(0, 24)
	var k := ease(_abrir, 0.4)
	var esc := 0.75 + 0.25 * k
	var r := RAIO * esc
	var rm := RAIO_MEIO * esc
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.05, 0.14, 0.45 * k))
	_titulo(c, r)
	var l := da_pagina()
	var n := l.size()
	var passo := TAU / float(n)
	# roda: borda creme e fundo vinho
	draw_circle(c, r + 12.0, Color(CREME, k))
	draw_circle(c, r + 3.0, Color(VINHO_ESCURO, k))
	for j in n:
		var i: int = l[j]
		var a0 := -PI * 0.5 - passo * 0.5 + passo * j
		var sel := i == escolha
		var pts := _fatia(c, a0, passo, rm + 6.0, r - 4.0)
		draw_colored_polygon(pts, Color(ROSA if sel else VINHO, k))
		# arma em 3D no meio da fatia
		var am := a0 + passo * 0.5
		var p := c + Vector2(cos(am), sin(am)) * (rm + r) * 0.5
		var tex := _icone(String(atirador.armas[i]["id"]))
		var lado := minf((r - rm) * 0.92, 2.0 * sin(passo * 0.5) * (rm + r) * 0.5 * 0.95) * (1.08 if sel else 1.0)
		if tex:
			draw_texture_rect(tex, Rect2(p - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false, Color(1, 1, 1, k))
	# linhas creme entre as fatias
	for j in n:
		var a0 := -PI * 0.5 - passo * 0.5 + passo * j
		var d := Vector2(cos(a0), sin(a0))
		draw_line(c + d * (rm + 2.0), c + d * (r + 4.0), Color(CREME, k), 7.0, true)
	# setinha na borda da fatia escolhida
	var js := l.find(escolha)
	if js >= 0:
		var am := -PI * 0.5 + passo * js
		var d := Vector2(cos(am), sin(am))
		var t := Vector2(-d.y, d.x)
		var base := c + d * (r + 30.0)
		var ponta := c + d * (r - 2.0)
		draw_colored_polygon(PackedVector2Array([ponta, base + t * 20.0, base - t * 20.0]), Color(ROSA, k))
		draw_polyline(PackedVector2Array([ponta, base + t * 20.0, base - t * 20.0, ponta]), Color(CREME, k), 4.0, true)
	# miolo com as informações
	draw_circle(c, rm + 6.0, Color(CREME, k))
	draw_circle(c, rm, Color(VINHO_ESCURO, k))
	if escolha >= 0:
		_info(c, rm, atirador.armas[escolha], k)
	var tecla := "Q" if _tecla == KEY_Q else "Tab"
	_texto_centro(c + Vector2(0, r + 62.0), "Solte %s para equipar" % tecla, 22, CREME, k)


func _fatia(c: Vector2, a0: float, passo: float, r0: float, r1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var segs := maxi(int(48.0 / (TAU / passo)), 4)
	for s in segs + 1:
		var a := a0 + passo * float(s) / segs
		pts.append(c + Vector2(cos(a), sin(a)) * r1)
	for s in range(segs, -1, -1):
		var a := a0 + passo * float(s) / segs
		pts.append(c + Vector2(cos(a), sin(a)) * r0)
	return pts


func _titulo(c: Vector2, r: float) -> void:
	var y := c.y - r - 92.0
	_texto_centro(Vector2(c.x, y), "ARSENAL", 40, CREME, 1.0, TINTA, 10)
	var np := paginas()
	if np < 2:
		return
	# pílulas de página (a atual fica creme) e o mouse com a rodinha no meio
	var yp := y + 44.0
	var ant := 1 if np == 2 else ((pagina - 1 + np) % np) + 1
	var prox := 2 if np == 2 else ((pagina + 1) % np) + 1
	_pilula(Vector2(c.x - 150, yp), "%d/%d  ↑ role para cima" % [ant, np], np == 2 and pagina == 0)
	_pilula(Vector2(c.x + 150, yp), "%d/%d  ↓ role para baixo" % [prox, np], np == 2 and pagina == 1)
	if np > 2:
		_texto_centro(Vector2(c.x, yp + 30), "página %d/%d" % [pagina + 1, np], 14, CREME)
	var m := Vector2(c.x, yp)
	draw_rect(Rect2(m - Vector2(11, 16), Vector2(22, 32)), CREME, false, 3.0)
	draw_line(m + Vector2(0, -10), m + Vector2(0, -3), ROSA, 4.0)


func _pilula(centro: Vector2, texto: String, atual: bool) -> void:
	var tam := 17
	var w := _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 30.0
	var rect := Rect2(centro - Vector2(w * 0.5, 17), Vector2(w, 34))
	var sb := StyleBoxFlat.new()
	sb.bg_color = CREME if atual else VINHO_ESCURO
	sb.border_color = TINTA if atual else CREME
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(17)
	draw_style_box(sb, rect)
	draw_string(_fonte, Vector2(rect.position.x + 15, centro.y + 6), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, TINTA if atual else CREME)


func _info(c: Vector2, rm: float, a: Dictionary, k: float) -> void:
	var nome := String(a["nome"])
	var tam := 24
	while tam > 14 and _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > rm * 1.42:
		tam -= 1
	_texto_centro(c + Vector2(0, -rm * 0.52), nome, tam, CREME, k)
	# raridade
	var rar := _raridade(a)
	var rt := String(NOMES_RARIDADE.get(rar, rar.to_upper()))
	if String(a["id"]) == Atirador.ID_DRONE and atirador.drone and atirador.drone.fase != DroneEntrega.Fase.PRONTO:
		rt = "RECARREGA %d s" % ceili(atirador.drone.restante) if atirador.drone.fase == DroneEntrega.Fase.RECARGA else "EM VOO"
	var w := _fonte.get_string_size(rt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 22.0
	var pr := Rect2(c + Vector2(-w * 0.5, -rm * 0.40), Vector2(w, 22))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(CORES_RARIDADE.get(rar, CREME), k)
	sb.set_corner_radius_all(11)
	draw_style_box(sb, pr)
	_texto_centro(pr.get_center() + Vector2(0, 0), rt, 14, TINTA, k, Color(0, 0, 0, 0), 0)
	# barras
	var municao := "∞" if a.get("infinita", false) else ("—" if String(a.get("modo", "")) == "corpo" else str(int(a.get("pente", 0))))
	var linhas := [
		["Dano", _dano(a) / _maximos["dano"], str(int(_dano(a)))],
		["Cadência", float(a.get("rpm", 60)) / _maximos["cadencia"], str(int(a.get("rpm", 0)))],
		["Pente", (float(a.get("pente", 1)) + float(a.get("reserva", 0))) / _maximos["municao"], municao],
	]
	var y := c.y + 8.0
	var x0 := c.x - rm * 0.72
	var larg := rm * 1.44
	for ln in linhas:
		draw_string(_fonte_fina, Vector2(x0, y), String(ln[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(CREME, k))
		draw_string(_fonte_fina, Vector2(x0, y), String(ln[2]), HORIZONTAL_ALIGNMENT_RIGHT, larg, 13, Color(CREME, k))
		var barra := Rect2(Vector2(x0, y + 4), Vector2(larg, 9))
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(VINHO, k)
		fundo.border_color = Color(CREME, k * 0.8)
		fundo.set_border_width_all(1)
		fundo.set_corner_radius_all(5)
		draw_style_box(fundo, barra)
		var cheio := StyleBoxFlat.new()
		cheio.bg_color = Color(ROSA, k)
		cheio.set_corner_radius_all(5)
		var f := clampf(float(ln[1]), 0.06, 1.0)
		draw_style_box(cheio, Rect2(barra.position, Vector2(larg * f, barra.size.y)))
		y += 30.0


func _texto_centro(p: Vector2, texto: String, tam: int, cor: Color, k: float = 1.0, contorno := TINTA, borda := 6) -> void:
	var w := _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := p + Vector2(-w * 0.5, tam * 0.35)
	if borda > 0:
		draw_string_outline(_fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, borda, Color(contorno, k))
	draw_string(_fonte, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(cor, k))
