class_name Segredos
extends Node
## Secundárias do térreo expandido (etapa 5 do plano):
## B  fita do Estúdio + log do NOC (as duas, em qualquer ordem) destravam a portinhola de manutenção
##    atrás do descanso do NOC: a porta abre, +1500 pontos e munição cheia.
## E1 primeira vez perto do Baú do gato no Pátio: anúncio e adesivo de patinha no HUD.
## E2 depois que o Ping é resgatado, o teclado do Salão (posto K) mostra um coração na tela.

const ID_PORTINHOLA := "armario_manutencao_noc"
const PONTOS_B := 1500
const RAIO_GATO := 3.2
const POS_GATO_PADRAO := Vector3(10.5, 0, 42.6)
const POS_TECLADO := Vector3(29.2, 0.74, 27.6)

var construtor: Construtor
var jogador: Jogador
var atirador: Atirador
var progressao: Progressao
var horda: Horda
var missao: Missao
var cenas: Cenas

var ativa := false
var portinhola_aberta := false
var achou_gato := false
var coracao := false

var _i_portinhola := -1
var _pos_gato := POS_GATO_PADRAO
var _monitor: Node3D
var _tela_coracao: MeshInstance3D
var _patinha: Control


func ligar(c: Construtor, j: Jogador, at: Atirador, prog: Progressao, h: Horda, m: Missao, cn: Cenas, hud: CanvasLayer) -> void:
	construtor = c
	jogador = j
	atirador = at
	progressao = prog
	horda = h
	missao = m
	cenas = cn
	if missao == null or not missao.ativa or cenas == null:
		return
	ativa = true
	var melhor_gato := INF
	var melhor_mon := INF
	for i in c.pecas.size():
		var d: Dictionary = c.pecas[i]
		var id := String(d["id"])
		var p := Vector3(float(d["x"]), float(d.get("y", 0.0)), float(d["z"]))
		if id == ID_PORTINHOLA:
			_i_portinhola = i
		elif id == "bau_gato" and p.z > 32.0 and p.x < 64.0:
			# o do Pátio (o do Estúdio é a Caixa da Bitonet de sempre)
			var dg := p.distance_to(POS_GATO_PADRAO)
			if dg < melhor_gato:
				melhor_gato = dg
				_pos_gato = p
		elif id == "monitor_refinado" and p.distance_to(POS_TECLADO) < melhor_mon:
			melhor_mon = p.distance_to(POS_TECLADO)
			_monitor = c._nos[i]
	if melhor_mon > 1.0:
		_monitor = null
	cenas.cena_acabou.connect(_ao_acabar_cena)
	_patinha = _criar_patinha()
	_patinha.visible = false
	hud.add_child(_patinha)


func desligar() -> void:
	if portinhola_aberta and _i_portinhola >= 0 and _i_portinhola < construtor._nos.size():
		construtor._refazer_no(_i_portinhola)
	if is_instance_valid(_tela_coracao):
		_tela_coracao.queue_free()
	if is_instance_valid(_patinha):
		_patinha.queue_free()
	if cenas and cenas.cena_acabou.is_connected(_ao_acabar_cena):
		cenas.cena_acabou.disconnect(_ao_acabar_cena)
	ativa = false


func _ao_acabar_cena(_id: String) -> void:
	if not portinhola_aberta and cenas.marcas.has("fita_b") and cenas.marcas.has("log_noc"):
		abrir_portinhola()


func _process(_delta: float) -> void:
	if not ativa or not is_instance_valid(jogador):
		return
	if not achou_gato:
		var pj := jogador.global_position
		if Vector2(pj.x - _pos_gato.x, pj.z - _pos_gato.z).length() < RAIO_GATO:
			achar_gato()
	if not coracao and is_instance_valid(missao.ping):
		mostrar_coracao()


# ------------------------------------------------------------------ B: portinhola
## A porta da portinhola gira na dobradiça; entrega pontos e munição.
func abrir_portinhola() -> void:
	if portinhola_aberta:
		return
	portinhola_aberta = true
	if _i_portinhola >= 0:
		var no: Node3D = construtor._nos[_i_portinhola]
		construtor.soltar_malhas(no)
		var dobradica: Vector3 = Catalogo.pecas()[ID_PORTINHOLA].get("dobradica", Vector3.ZERO)
		for filho in no.find_children("*", "MeshInstance3D", true, false):
			var mi := filho as MeshInstance3D
			if not mi.has_meta("porta_abre"):
				continue
			var t0 := mi.transform
			var piv := Transform3D(Basis(), dobradica)
			var tw := mi.create_tween()
			tw.tween_method(func(a: float) -> void:
				mi.transform = piv * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * piv.affine_inverse() * t0,
				0.0, deg_to_rad(-110.0), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if progressao:
		progressao.dar_pontos(PONTOS_B)
	if atirador:
		atirador.encher_municao()
	if cenas and cenas.sons:
		cenas.sons.tocar("chave")
	horda._anunciar("Portinhola aberta! +%d e munição" % PONTOS_B)


# ------------------------------------------------------------------ E1: o gato
func achar_gato() -> void:
	if achou_gato:
		return
	achou_gato = true
	if cenas:
		cenas.marcas["achou_gato"] = true
	if cenas and cenas.sons:
		cenas.sons.tocar("miau")
	horda._anunciar("Achou o esconderijo do gato!")
	if is_instance_valid(_patinha):
		_patinha.visible = true
		_patinha.scale = Vector2(0.2, 0.2)
		_patinha.pivot_offset = _patinha.size * 0.5
		var tw := _patinha.create_tween()
		tw.tween_property(_patinha, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Adesivo de patinha lilás (desenho em código, sem textura).
func _criar_patinha() -> Control:
	var c := Control.new()
	c.name = "AdesivoPatinha"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	c.size = Vector2(64, 64)
	c.position = Vector2(-96, 150)
	c.offset_left = -96
	c.offset_right = -32
	c.offset_top = 150
	c.offset_bottom = 214
	c.rotation = deg_to_rad(-8)
	c.draw.connect(func() -> void:
		var tinta := Color("#211C2B")
		var creme := Color("#FFF0CF")
		var lilas := Color("#B49BE0")
		var meio := Vector2(32, 32)
		c.draw_circle(meio, 31, tinta)
		c.draw_circle(meio, 28, creme)
		c.draw_circle(meio + Vector2(0, 7), 11, tinta)
		c.draw_circle(meio + Vector2(0, 7), 9, lilas)
		for k in 4:
			var ang := deg_to_rad(-135.0 + k * 30.0)
			var p := meio + Vector2(cos(ang), sin(ang)) * 17.0 + Vector2(0, 5)
			c.draw_circle(p, 5.5, tinta)
			c.draw_circle(p, 4.0, lilas))
	return c


# ------------------------------------------------------------------ E2: coração no teclado
func mostrar_coracao() -> void:
	if coracao:
		return
	coracao = true
	if cenas:
		cenas.marcas["ping_salvo"] = true
	if not is_instance_valid(_monitor):
		return
	var q := QuadMesh.new()
	q.size = Vector2(0.568, 0.308)
	_tela_coracao = MeshInstance3D.new()
	_tela_coracao.name = "TelaCoracao"
	_tela_coracao.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = ImageTexture.create_from_image(_imagem_coracao())
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_tela_coracao.material_override = m
	_tela_coracao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tela_coracao.position = Vector3(0, 0.386, 0.0235)
	_monitor.add_child(_tela_coracao)


## Tela 28x15 com fundo escuro e um coração de pixels rosa no meio.
static func _imagem_coracao() -> Image:
	var linhas := [
		".XX...XX.",
		"XXXX.XXXX",
		"XXXXXXXXX",
		"XXXXXXXXX",
		".XXXXXXX.",
		"..XXXXX..",
		"...XXX...",
		"....X....",
	]
	var img := Image.create(28, 15, false, Image.FORMAT_RGB8)
	img.fill(Color("#2B2440"))
	var ox := 9
	var oy := 3
	for y in linhas.size():
		var l: String = linhas[y]
		for x in l.length():
			if l[x] == "X":
				img.set_pixel(ox + x, oy + y, Color("#FF7BAC"))
	img.set_pixel(ox + 1, oy + 1, Color("#FFD1E2"))
	return img
