class_name PecasExtras
## Peças do Montador pedidas em 2026-12-11: telão de NOC, marcenaria (máquinas, móveis
## inacabados, madeira) e veículos (caminhonete com carroceria de madeira, hatch popular).
## Frente = +Z, chão em y = 0, origem no centro da peça (igual ao resto do catálogo).

# madeiras
const PINUS := Color("#E2C391")
const COMPENSADO := Color("#D9B98A")
const MDF := Color("#C8A27A")
const ESCURA := Color("#8A5A3A")
const OSB := Color("#CDA868")
# máquinas e metal
const VERDE_MAQ := Color("#5E8C6A")
const VERDE_MAQ_ESC := Color("#476D52")
const METAL := Color("#B8BEC6")
const METAL_ESC := Color("#5C6168")
const CROMO := Color("#DDE1E6")
const PRETO := Color("#2B2D31")
const PNEU := Color("#26272B")
const AMARELO := Color("#F2C14E")
const VERMELHO := Color("#D8574F")
const LARANJA := Color("#F08A3C")
const CREME := Color("#F1E6C8")
const SERRAGEM := Color("#E8D2A6")
const VIDRO_CARRO := Color("#3B4F63")


static func montar(pecas: Dictionary) -> void:
	_telao(pecas)
	_marcenaria(pecas)
	_veiculos(pecas)


static func _p(tam: Vector3, pos: Vector3, cor: Color, extra: Dictionary = {}) -> Dictionary:
	return Catalogo._p(tam, pos, cor, extra)


## Cilindro deitado ao longo de X (rodas, eixos). dia = diâmetro, larg = comprimento em X.
static func _cil_x(dia: float, larg: float, pos: Vector3, cor: Color, extra: Dictionary = {}) -> Dictionary:
	var e := {"forma": "cilindro", "giro": Vector3(0, 0, 90), "radiais": 12}
	e.merge(extra, true)
	return _p(Vector3(dia, larg, dia), pos, cor, e)


## Cilindro deitado ao longo de Z (faróis, manivelas).
static func _cil_z(dia: float, comp: float, pos: Vector3, cor: Color, extra: Dictionary = {}) -> Dictionary:
	var e := {"forma": "cilindro", "giro": Vector3(90, 0, 0), "radiais": 10}
	e.merge(extra, true)
	return _p(Vector3(dia, comp, dia), pos, cor, e)


## Barra reta de a até b (pernas abertas, colunas inclinadas). esp = espessura (x, z).
static func _barra(a: Vector3, b: Vector3, esp: Vector2, cor: Color, extra: Dictionary = {}) -> Dictionary:
	var d := b - a
	var q := Quaternion(Vector3.UP, d.normalized())
	var g := Basis(q).get_euler()
	var e := {"giro": Vector3(rad_to_deg(g.x), rad_to_deg(g.y), rad_to_deg(g.z))}
	e.merge(extra, true)
	return _p(Vector3(esp.x, d.length(), esp.y), (a + b) * 0.5, cor, e)


## Silhueta vista de lado (pontos z, y absolutos) puxada na largura, centrada em x.
static func _perfil(pts: Array, largura: float, x: float, cor: Color, chanfro: float = 0.0, extra: Dictionary = {}) -> Dictionary:
	var menor := Vector2(INF, INF)
	var maior := Vector2(-INF, -INF)
	for q in pts:
		menor = menor.min(q)
		maior = maior.max(q)
	var centro := (menor + maior) * 0.5
	var rel: Array = []
	for q in pts:
		rel.append((q as Vector2) - centro)
	var e := {"forma": "perfil", "pts": rel, "chanfro": chanfro}
	e.merge(extra, true)
	return _p(Vector3(largura, maior.y - menor.y, maior.x - menor.x), Vector3(x, centro.y, centro.x), cor, e)


## Recorte do arco da roda na borda de baixo (vai de trás para a frente, z crescente).
static func _arco(zc: float, yc: float, r: float, y_base: float, n: int = 9) -> Array:
	var a0 := asin(clampf((y_base - yc) / r, -1.0, 1.0))
	var pts: Array = []
	for i in n + 1:
		var a := lerpf(PI - a0, a0, float(i) / n)
		pts.append(Vector2(zc + cos(a) * r, yc + sin(a) * r))
	return pts


## Leve variação de tom para tábuas não ficarem todas iguais.
static func _tom(c: Color, i: int) -> Color:
	var v: float = [0.0, -0.06, 0.04, -0.03, 0.07, -0.08, 0.02][i % 7]
	return c.lightened(v) if v > 0.0 else c.darkened(-v)


# ------------------------------------------------------------------ Telão de NOC
static func _telao(pecas: Dictionary) -> void:
	var y := 1.7
	pecas["telao_noc"] = {
		"nome": "Telão de NOC (parede)", "cat": "Escritório", "solido": false,
		"parede": {"fundo": -0.06, "ancora": y},
		"luz_tela": Vector3(0, y, 0.12),
		"luz_tela_k": {"alcance": 3.0, "energia": 1.5, "tam": 2.4},
		"partes": [
			_p(Vector3(3.34, 1.94, 0.08), Vector3(0, y, -0.02), PRETO, {"forma": "chanfrado"}),
			_p(Vector3(3.2, 1.8, 0.001), Vector3(0, y, 0.021), Color.WHITE, {"forma": "quadro", "face": "noc"}),
			# barrinha de LED de status embaixo
			_p(Vector3(0.6, 0.03, 0.02), Vector3(0, y - 0.985, 0.01), Color("#3A3D42")),
			_p(Vector3(0.05, 0.015, 0.005), Vector3(-0.2, y - 0.985, 0.022), Color("#7CE38B"), {"emissivo": true}),
		],
	}
	# video wall 3 × 3: uma imagem só (16:9) com a moldura fina entre as telas
	var w := 3.6
	var h := 2.025
	var yv := 1.65
	var partes: Array = [
		_p(Vector3(w + 0.1, h + 0.1, 0.1), Vector3(0, yv, -0.01), PRETO, {"forma": "chanfrado"}),
		_p(Vector3(w, h, 0.001), Vector3(0, yv, 0.041), Color.WHITE, {"forma": "quadro", "face": "noc"}),
	]
	for i in range(1, 3):
		partes.append(_p(Vector3(0.02, h, 0.004), Vector3(-w * 0.5 + i * w / 3.0, yv, 0.043), PRETO))
		partes.append(_p(Vector3(w, 0.02, 0.004), Vector3(0, yv - h * 0.5 + i * h / 3.0, 0.043), PRETO))
	pecas["video_wall_noc"] = {
		"nome": "Video wall de NOC 3×3 (parede)", "cat": "Escritório", "solido": false,
		"parede": {"fundo": -0.06, "ancora": yv},
		"luz_tela": Vector3(0, yv, 0.14),
		"luz_tela_k": {"alcance": 3.6, "energia": 1.8, "tam": 3.2},
		"partes": partes,
	}


## Painel do NOC: mapa da rede com enlaces, quadros de status, gráfico e letreiro.
static func textura_noc() -> Image:
	var W := 512
	var H := 288
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGB8)
	var fundo := Color("#0E1A2B")
	var painel := Color("#14263C")
	var linha := Color("#1E3A57")
	var ciano := Color("#5FD3F3")
	var verde := Color("#53D88A")
	var ambar := Color("#F2B84B")
	var verm := Color("#F0566A")
	var texto := Color("#8FB3D1")
	img.fill(fundo)
	# cabeçalho
	img.fill_rect(Rect2i(0, 0, W, 18), Color("#10304C"))
	img.fill_rect(Rect2i(8, 6, 60, 6), ciano)
	img.fill_rect(Rect2i(74, 7, 90, 4), texto)
	img.fill_rect(Rect2i(W - 70, 6, 60, 6), texto)
	img.fill_rect(Rect2i(W - 84, 5, 8, 8), verde)
	# mapa da rede (esquerda)
	var mapa := Rect2i(6, 24, 300, 190)
	img.fill_rect(mapa, painel)
	for gx in range(mapa.position.x, mapa.end.x, 20):
		img.fill_rect(Rect2i(gx, mapa.position.y, 1, mapa.size.y), linha)
	for gy in range(mapa.position.y, mapa.end.y, 20):
		img.fill_rect(Rect2i(mapa.position.x, gy, mapa.size.x, 1), linha)
	# "continente" estilizado
	var terra := Color("#1C3D5C")
	for b in [[150, 110, 70], [110, 80, 40], [190, 150, 45], [140, 170, 35], [210, 90, 30]]:
		_disco(img, Vector2i(b[0], b[1]), b[2], terra)
	var nos := [Vector2i(60, 60), Vector2i(120, 80), Vector2i(170, 120), Vector2i(230, 70),
		Vector2i(250, 160), Vector2i(150, 180), Vector2i(90, 150), Vector2i(200, 200), Vector2i(270, 110)]
	var enlaces := [[0, 1], [1, 2], [2, 3], [3, 8], [2, 4], [4, 7], [2, 5], [5, 6], [6, 1], [8, 4], [5, 7]]
	for k in enlaces.size():
		var e: Array = enlaces[k]
		var c := verm if k == 4 else (ambar if k == 9 else ciano)
		_linha(img, nos[e[0]], nos[e[1]], c)
	for i in nos.size():
		var c := verm if i == 4 else (ambar if i == 8 else verde)
		_disco(img, nos[i], 6, c.darkened(0.5))
		_disco(img, nos[i], 4, c)
	# quadros de status (direita)
	var cores_status := [verde, verde, ambar, verde, verm, verde, verde, verde, ambar, verde, verde, verde]
	for i in 12:
		var r := Rect2i(314 + (i % 3) * 64, 24 + (i / 3) * 48, 60, 44)
		img.fill_rect(r, painel)
		img.fill_rect(Rect2i(r.position, Vector2i(r.size.x, 4)), cores_status[i])
		img.fill_rect(Rect2i(r.position + Vector2i(6, 12), Vector2i(30, 4)), texto)
		img.fill_rect(Rect2i(r.position + Vector2i(6, 22), Vector2i(20 + (i * 7) % 26, 10)), cores_status[i])
		img.fill_rect(Rect2i(r.position + Vector2i(6, 36), Vector2i(44, 2)), linha)
	# gráfico de tráfego (embaixo)
	var gr := Rect2i(6, 220, 400, 52)
	img.fill_rect(gr, painel)
	var ant1 := Vector2i(gr.position.x, gr.end.y - 10)
	var ant2 := Vector2i(gr.position.x, gr.end.y - 22)
	for x in range(0, gr.size.x, 8):
		var p1 := Vector2i(gr.position.x + x, gr.end.y - 8 - int(14.0 + 12.0 * sin(x * 0.07) + 6.0 * sin(x * 0.23)))
		var p2 := Vector2i(gr.position.x + x, gr.end.y - 8 - int(26.0 + 8.0 * sin(x * 0.05 + 1.0)))
		_linha(img, ant1, p1, verde)
		_linha(img, ant2, p2, ciano)
		ant1 = p1
		ant2 = p2
	# alertas
	var al := Rect2i(412, 220, 94, 52)
	img.fill_rect(al, painel)
	for i in 4:
		var c := verm if i == 0 else (ambar if i == 1 else verde)
		img.fill_rect(Rect2i(al.position.x + 6, al.position.y + 6 + i * 11, 6, 6), c)
		img.fill_rect(Rect2i(al.position.x + 16, al.position.y + 7 + i * 11, 40 + (i * 13) % 30, 4), texto)
	# letreiro
	img.fill_rect(Rect2i(0, 278, W, 10), Color("#10304C"))
	for i in 9:
		img.fill_rect(Rect2i(8 + i * 56, 281, 36 + (i * 11) % 14, 4), verm if i == 3 else texto)
	return img


static func _disco(img: Image, c: Vector2i, r: int, cor: Color) -> void:
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if x * x + y * y <= r * r:
				var p := c + Vector2i(x, y)
				if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
					img.set_pixelv(p, cor)


static func _linha(img: Image, a: Vector2i, b: Vector2i, cor: Color) -> void:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in n + 1:
		var t := float(i) / maxf(n, 1)
		var p := Vector2i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)))
		for o in [Vector2i.ZERO, Vector2i(0, 1)]:
			var q: Vector2i = p + o
			if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
				img.set_pixelv(q, cor)


# ------------------------------------------------------------------ Marcenaria
static func _marcenaria(pecas: Dictionary) -> void:
	var cat := "Marcenaria"
	pecas["bancada_marceneiro"] = {"nome": "Bancada de marceneiro", "cat": cat, "solido": true, "partes": _bancada()}
	pecas["serra_bancada"] = {"nome": "Serra circular de bancada", "cat": cat, "solido": true, "partes": _serra_bancada()}
	pecas["furadeira_coluna"] = {"nome": "Furadeira de coluna", "cat": cat, "solido": true, "partes": _furadeira()}
	pecas["serra_fita"] = {"nome": "Serra de fita", "cat": cat, "solido": true, "partes": _serra_fita()}
	pecas["compressor_ar"] = {"nome": "Compressor de ar", "cat": cat, "solido": true, "partes": _compressor()}
	pecas["pilha_tabuas"] = {"nome": "Pilha de tábuas", "cat": cat, "solido": true, "partes": _pilha_tabuas()}
	pecas["compensado_encostado"] = {"nome": "Chapas de compensado encostadas", "cat": cat, "solido": false, "partes": _compensados()}
	pecas["cavaletes_tabua"] = {"nome": "Cavaletes com tábua", "cat": cat, "solido": true, "partes": _cavaletes()}
	pecas["armario_inacabado"] = {"nome": "Armário inacabado (sem porta)", "cat": cat, "solido": true, "partes": _armario_inacabado()}
	pecas["mesa_inacabada"] = {"nome": "Mesa inacabada (falta um pé)", "cat": cat, "solido": true, "partes": _mesa_inacabada()}
	pecas["cadeira_inacabada"] = {"nome": "Cadeira inacabada", "cat": cat, "solido": false, "partes": _cadeira_inacabada()}
	pecas["estante_inacabada"] = {"nome": "Estante inacabada", "cat": cat, "solido": true, "partes": _estante_inacabada()}
	pecas["caixote_madeira"] = {"nome": "Caixote de madeira", "cat": cat, "solido": true, "partes": _caixote()}
	pecas["palete"] = {"nome": "Palete", "cat": cat, "solido": true, "partes": _palete(0.0)}
	var pilha: Array = []
	for i in 4:
		pilha.append_array(_palete(i * 0.144, i))
	pecas["paletes_pilha"] = {"nome": "Pilha de paletes", "cat": cat, "solido": true, "partes": pilha}
	pecas["painel_ferramentas"] = {"nome": "Painel de ferramentas (parede)", "cat": cat, "solido": false,
		"parede": {"fundo": -0.02, "ancora": 1.45}, "partes": _painel_ferramentas()}
	pecas["barril_serragem"] = {"nome": "Barril de serragem com vassoura", "cat": cat, "solido": true,
		"colisoes": [AABB(Vector3(-0.26, 0, -0.26), Vector3(0.52, 0.78, 0.52))], "partes": _barril_serragem()}
	pecas["estante_latas"] = {"nome": "Estante de metal com latas", "cat": cat, "solido": true, "partes": _estante_latas()}
	# galpão: treliça de madeira e luminária pendente (grudam no teto, como as luminárias)
	pecas["trelica_galpao"] = {"nome": "Treliça de madeira do galpão (22 m, teto)", "cat": cat, "solido": false,
		"no_teto": true, "partes": _trelica(22.0, 0.9)}
	pecas["luz_galpao"] = {
		"nome": "Luminária de galpão pendente (cabo 3 m)", "cat": "Iluminação", "solido": false, "no_teto": true,
		"variantes": [{"nome": "Verde", "cor": VERDE_MAQ_ESC}, {"nome": "Preta", "cor": PRETO}, {"nome": "Laranja", "cor": LARANJA}],
		"partes": [
			_p(Vector3(0.012, 3.0, 0.012), Vector3(0, 1.3, 0), PRETO, {"forma": "cilindro", "radiais": 4}),
			_p(Vector3(0.08, 0.06, 0.08), Vector3(0, -0.2, 0), METAL_ESC, {"forma": "cilindro"}),
			_p(Vector3(0.5, 0.2, 0.5), Vector3(0, -0.33, 0), VERDE_MAQ_ESC, {"forma": "cilindro", "raio_topo": 0.25, "radiais": 12, "var": true}),
			_p(Vector3(0.16, 0.12, 0.16), Vector3(0, -0.45, 0), Color("#FFF1D0"), {"forma": "esfera", "emissivo": true}),
		],
		"luzes": [{"pos": Vector3(0, -0.55, 0), "tipo": "omni", "alcance": 9.0, "energia": 1.9, "cor": Color("#FFE2B8")}],
	}


## Treliça plana (banzo de cima e de baixo, montantes e diagonais), de comprimento "vao" ao longo de X.
## O banzo de cima encosta no teto (topo em y = 2,8, como as luminárias).
static func _trelica(vao: float, alto: float) -> Array:
	var p: Array = []
	var c := ESCURA
	var y1 := 2.8 - 0.06
	var y0 := y1 - alto
	p.append(_p(Vector3(vao, 0.12, 0.14), Vector3(0, y1, 0), c))
	p.append(_p(Vector3(vao, 0.12, 0.14), Vector3(0, y0, 0), c))
	var n := int(round(vao / 2.0))
	var passo := vao / n
	for i in n + 1:
		var x := -vao / 2.0 + i * passo
		p.append(_p(Vector3(0.1, alto, 0.1), Vector3(x, (y0 + y1) / 2.0, 0), c.lightened(0.08)))
		if i < n:
			var a := Vector3(x, y0, 0) if i % 2 == 0 else Vector3(x, y1, 0)
			var b := Vector3(x + passo, y1, 0) if i % 2 == 0 else Vector3(x + passo, y0, 0)
			p.append(_barra(a, b, Vector2(0.08, 0.08), c.lightened(0.04)))
	return p


static func _bancada() -> Array:
	var p: Array = []
	p.append(_p(Vector3(2.0, 0.08, 0.75), Vector3(0, 0.84, 0), PINUS, {"forma": "chanfrado"}))
	for x in [-0.9, 0.9]:
		for z in [-0.3, 0.3]:
			p.append(_p(Vector3(0.09, 0.8, 0.09), Vector3(x, 0.4, z), ESCURA))
		p.append(_p(Vector3(0.05, 0.07, 0.6), Vector3(x, 0.15, 0), ESCURA))
	for z in [-0.3, 0.3]:
		p.append(_p(Vector3(1.71, 0.07, 0.05), Vector3(0, 0.15, z), ESCURA))
	p.append(_p(Vector3(1.8, 0.025, 0.62), Vector3(0, 0.2, 0), COMPENSADO))
	p.append(_p(Vector3(2.0, 0.12, 0.03), Vector3(0, 0.74, 0.36), _tom(PINUS, 1)))
	# sobras de madeira na prateleira de baixo
	p.append(_p(Vector3(0.5, 0.04, 0.12), Vector3(-0.4, 0.233, 0.05), _tom(PINUS, 2)))
	p.append(_p(Vector3(0.35, 0.04, 0.1), Vector3(-0.35, 0.273, 0.07), _tom(MDF, 3)))
	p.append(_p(Vector3(0.3, 0.3, 0.25), Vector3(0.5, 0.363, 0.0), Color("#C79A62")))  # caixa de papelão
	# morsa na frente esquerda
	p.append(_p(Vector3(0.22, 0.1, 0.14), Vector3(-0.7, 0.75, 0.43), METAL_ESC))
	p.append(_p(Vector3(0.28, 0.13, 0.04), Vector3(-0.7, 0.82, 0.52), PINUS.darkened(0.08)))
	p.append(_cil_z(0.03, 0.22, Vector3(-0.7, 0.78, 0.6), METAL))
	p.append(_cil_x(0.022, 0.3, Vector3(-0.7, 0.78, 0.7), METAL))
	for x in [-0.85, -0.55]:
		p.append(_p(Vector3(0.035, 0.035, 0.035), Vector3(x, 0.78, 0.7), PRETO, {"forma": "esfera"}))
	# ferramentas em cima (tampo em y = 0.88)
	p.append(_p(Vector3(0.03, 0.025, 0.3), Vector3(0.55, 0.893, 0.08), Color("#C8925A")))  # martelo
	p.append(_p(Vector3(0.13, 0.04, 0.04), Vector3(0.55, 0.9, 0.24), METAL_ESC))
	p.append(_p(Vector3(0.5, 0.004, 0.12), Vector3(0.1, 0.882, -0.18), METAL))  # serrote
	p.append(_p(Vector3(0.13, 0.025, 0.11), Vector3(0.41, 0.893, -0.18), VERMELHO))
	p.append(_p(Vector3(0.07, 0.05, 0.24), Vector3(-0.3, 0.905, -0.05), Color("#4F6E8E"), {"forma": "chanfrado"}))  # plaina
	p.append(_p(Vector3(0.03, 0.06, 0.06), Vector3(-0.3, 0.955, -0.14), ESCURA))
	p.append(_p(Vector3(0.035, 0.035, 0.035), Vector3(-0.3, 0.945, 0.04), ESCURA, {"forma": "esfera"}))
	p.append(_p(Vector3(0.3, 0.004, 0.04), Vector3(-0.05, 0.882, 0.22), METAL))  # esquadro
	p.append(_p(Vector3(0.05, 0.02, 0.22), Vector3(-0.18, 0.89, 0.12), ESCURA))
	p.append(_p(Vector3(0.012, 0.012, 0.18), Vector3(0.25, 0.886, 0.25), AMARELO))  # lápis
	p.append(_p(Vector3(0.6, 0.03, 0.14), Vector3(-0.05, 0.895, -0.02), _tom(PINUS, 4)))  # tábua marcada
	p.append(_p(Vector3(0.002, 0.001, 0.12), Vector3(0.05, 0.911, -0.02), PRETO))
	# grampo sargento na borda direita
	p.append(_p(Vector3(0.03, 0.3, 0.015), Vector3(0.82, 0.83, 0.38), METAL))
	p.append(_p(Vector3(0.03, 0.025, 0.11), Vector3(0.82, 0.965, 0.33), METAL_ESC))
	p.append(_p(Vector3(0.03, 0.025, 0.11), Vector3(0.82, 0.705, 0.33), METAL_ESC))
	p.append(_p(Vector3(0.035, 0.09, 0.035), Vector3(0.82, 0.65, 0.33), VERMELHO))
	return p


static func _serra_bancada() -> Array:
	var p: Array = []
	p.append(_p(Vector3(0.55, 0.78, 0.55), Vector3(0, 0.39, 0), VERDE_MAQ, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.62, 0.05, 0.62), Vector3(0, 0.025, 0), VERDE_MAQ_ESC))
	p.append(_p(Vector3(0.9, 0.04, 0.75), Vector3(0, 0.86, 0), METAL, {"forma": "chanfrado"}))
	p.append(_cil_x(0.26, 0.006, Vector3(0, 0.86, 0.05), CROMO, {"radiais": 16}))  # disco
	p.append(_p(Vector3(0.09, 0.004, 0.36), Vector3(0, 0.881, 0.03), AMARELO))  # placa de garganta
	p.append(_p(Vector3(0.008, 0.13, 0.12), Vector3(0, 0.94, -0.12), METAL_ESC))  # cutelo
	p.append(_p(Vector3(0.9, 0.05, 0.05), Vector3(0, 0.83, 0.4), METAL_ESC))  # trilho da guia
	p.append(_p(Vector3(0.05, 0.07, 0.78), Vector3(0.26, 0.915, 0.0), METAL_ESC))  # guia paralela
	p.append(_p(Vector3(0.1, 0.09, 0.06), Vector3(0.26, 0.86, 0.43), METAL_ESC))
	p.append(_cil_z(0.17, 0.03, Vector3(0, 0.55, 0.29), METAL, {"radiais": 14}))  # manivela
	p.append(_cil_z(0.03, 0.08, Vector3(0.06, 0.55, 0.33), PRETO))
	p.append(_p(Vector3(0.12, 0.08, 0.05), Vector3(-0.18, 0.74, 0.3), AMARELO))  # chave liga
	p.append(_cil_z(0.04, 0.02, Vector3(-0.18, 0.74, 0.33), VERMELHO))
	p.append(_cil_z(0.1, 0.12, Vector3(0, 0.25, -0.32), PRETO))  # saída de pó
	p.append(_p(Vector3(0.15, 0.025, 0.55), Vector3(0.15, 0.893, -0.08), _tom(PINUS, 2)))  # tábua sendo cortada
	return p


static func _furadeira() -> Array:
	var p: Array = []
	p.append(_p(Vector3(0.34, 0.05, 0.48), Vector3(0, 0.025, -0.02), VERDE_MAQ, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.016, 0.012, 0.3), Vector3(-0.08, 0.055, 0.0), METAL_ESC))
	p.append(_p(Vector3(0.016, 0.012, 0.3), Vector3(0.08, 0.055, 0.0), METAL_ESC))
	p.append(_p(Vector3(0.075, 1.5, 0.075), Vector3(0, 0.8, -0.17), METAL, {"forma": "cilindro", "radiais": 10}))
	p.append(_p(Vector3(0.11, 0.09, 0.11), Vector3(0, 0.72, -0.17), VERDE_MAQ))
	p.append(_p(Vector3(0.06, 0.04, 0.16), Vector3(0, 0.72, -0.06), VERDE_MAQ))
	p.append(_p(Vector3(0.3, 0.03, 0.3), Vector3(0, 0.755, 0.06), METAL, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.22, 0.3, 0.44), Vector3(0, 1.38, -0.06), VERDE_MAQ, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.24, 0.09, 0.52), Vector3(0, 1.575, -0.1), VERDE_MAQ_ESC, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.17, 0.24, 0.17), Vector3(0, 1.42, -0.37), VERDE_MAQ_ESC, {"forma": "cilindro", "radiais": 12}))
	p.append(_p(Vector3(0.06, 0.13, 0.06), Vector3(0, 1.18, 0.1), METAL, {"forma": "cilindro"}))
	p.append(_p(Vector3(0.055, 0.07, 0.055), Vector3(0, 1.085, 0.1), METAL_ESC, {"forma": "cilindro", "raio_topo": 1.0}))
	p.append(_p(Vector3(0.012, 0.13, 0.012), Vector3(0, 0.985, 0.1), PRETO, {"forma": "cilindro"}))
	# alavancas de descer a broca
	var cubo := Vector3(0.13, 1.32, 0.04)
	p.append(_cil_x(0.06, 0.05, cubo, METAL_ESC))
	for i in 3:
		var a := deg_to_rad(90.0 + i * 120.0)
		var ponta := cubo + Vector3(0.03, cos(a) * 0.2, sin(a) * 0.2)
		p.append(_barra(cubo, ponta, Vector2(0.015, 0.015), METAL))
		p.append(_p(Vector3(0.04, 0.04, 0.04), ponta, PRETO, {"forma": "esfera"}))
	p.append(_p(Vector3(0.06, 0.07, 0.03), Vector3(-0.07, 1.45, 0.17), AMARELO))
	p.append(_p(Vector3(0.03, 0.02, 0.01), Vector3(-0.07, 1.46, 0.187), VERMELHO))
	return p


static func _serra_fita() -> Array:
	var p: Array = []
	p.append(_p(Vector3(0.45, 0.7, 0.4), Vector3(0, 0.35, 0), VERDE_MAQ_ESC, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.56, 0.34, 0.28), Vector3(0, 0.87, -0.02), VERDE_MAQ, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.46, 0.03, 0.46), Vector3(0.03, 1.055, 0.08), METAL, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.14, 0.62, 0.2), Vector3(-0.21, 1.37, -0.03), VERDE_MAQ))
	p.append(_p(Vector3(0.56, 0.34, 0.28), Vector3(0, 1.82, -0.02), VERDE_MAQ, {"forma": "chanfrado"}))
	p.append(_cil_z(0.42, 0.02, Vector3(0, 1.82, 0.125), VERDE_MAQ_ESC, {"radiais": 16}))  # tampa redonda da roda
	p.append(_cil_z(0.42, 0.02, Vector3(0, 0.87, 0.125), VERDE_MAQ_ESC, {"radiais": 16}))
	p.append(_p(Vector3(0.012, 0.5, 0.004), Vector3(0.12, 1.32, 0.1), CROMO))  # lâmina
	p.append(_p(Vector3(0.04, 0.2, 0.05), Vector3(0.12, 1.56, 0.1), METAL_ESC))  # guarda
	p.append(_p(Vector3(0.11, 0.08, 0.05), Vector3(-0.15, 0.62, 0.21), AMARELO))
	p.append(_cil_z(0.04, 0.02, Vector3(-0.15, 0.62, 0.24), VERMELHO))
	p.append(_cil_z(0.06, 0.04, Vector3(0.0, 2.0, 0.0), METAL_ESC))  # tensor
	return p


static func _compressor() -> Array:
	var p: Array = []
	p.append(_cil_x(0.34, 0.75, Vector3(0, 0.3, 0), VERMELHO, {"radiais": 14}))
	for x in [-0.37, 0.37]:
		p.append(_cil_x(0.3, 0.03, Vector3(x * 1.03, 0.3, 0), VERMELHO.darkened(0.15), {"radiais": 14}))
	for z in [-0.13, 0.13]:
		p.append(_cil_x(0.16, 0.05, Vector3(0.3, 0.08, z), PNEU, {"radiais": 10}))
	p.append(_p(Vector3(0.04, 0.12, 0.04), Vector3(-0.3, 0.07, 0), METAL_ESC))
	p.append(_p(Vector3(0.28, 0.2, 0.2), Vector3(-0.08, 0.57, 0), PRETO, {"forma": "chanfrado"}))
	p.append(_cil_x(0.16, 0.12, Vector3(0.12, 0.56, 0), METAL_ESC, {"radiais": 10}))
	p.append(_cil_z(0.07, 0.02, Vector3(0.25, 0.48, 0.07), Color.WHITE))  # manômetro
	p.append(_p(Vector3(0.02, 0.2, 0.02), Vector3(-0.34, 0.6, 0), METAL))
	p.append(_p(Vector3(0.02, 0.02, 0.28), Vector3(-0.34, 0.7, 0), METAL))
	# mangueira enrolada no chão
	for i in 3:
		p.append(_p(Vector3(0.3 - i * 0.02, 0.025, 0.3 - i * 0.02), Vector3(0.0, 0.0125 + i * 0.025, 0.38),
			AMARELO, {"forma": "cilindro", "radiais": 12}))
	return p


static func _pilha_tabuas() -> Array:
	var p: Array = []
	var y := 0.0
	for camada in 3:
		for x in [-1.0, 0.0, 1.0]:
			p.append(_p(Vector3(0.04, 0.04, 1.1), Vector3(x, y + 0.02, 0), ESCURA))
		y += 0.04
		for i in 5:
			p.append(_p(Vector3(2.4, 0.035, 0.19), Vector3(0, y + 0.0175, -0.42 + i * 0.21), _tom(PINUS, i + camada * 2), {"forma": "chanfrado"}))
		y += 0.035
	p.append(_p(Vector3(2.2, 0.035, 0.19), Vector3(0.1, y + 0.0175, -0.1), _tom(PINUS, 5), {"forma": "chanfrado", "giro": Vector3(0, 4, 0)}))
	p.append(_p(Vector3(1.4, 0.035, 0.14), Vector3(-0.3, y + 0.0525, 0.15), _tom(ESCURA, 2), {"forma": "chanfrado", "giro": Vector3(0, -6, 0)}))
	return p


static func _compensados() -> Array:
	var p: Array = []
	var cores := [OSB, COMPENSADO, MDF]
	var ang := 12.0
	for i in 3:
		var base_z := 0.06 + i * 0.03
		var c := Vector3(0, 1.1 * cos(deg_to_rad(ang)), base_z - 1.1 * sin(deg_to_rad(ang)))
		p.append(_p(Vector3(1.22, 2.2, 0.018), c + Vector3(0.04 * (i - 1), 0, 0), cores[i], {"giro": Vector3(-ang, 0, 0)}))
	return p


static func _cavalete(x: float) -> Array:
	var p: Array = []
	p.append(_p(Vector3(0.09, 0.09, 0.8), Vector3(x, 0.715, 0), PINUS.darkened(0.05)))
	for z in [-0.3, 0.3]:
		for lado in [-1.0, 1.0]:
			p.append(_barra(Vector3(x + lado * 0.2, 0, z), Vector3(x + lado * 0.03, 0.68, z * 0.85), Vector2(0.05, 0.07), PINUS))
		p.append(_p(Vector3(0.3, 0.12, 0.02), Vector3(x, 0.32, z), _tom(COMPENSADO, 2)))
	return p


static func _cavaletes() -> Array:
	var p: Array = []
	p.append_array(_cavalete(-0.65))
	p.append_array(_cavalete(0.65))
	p.append(_p(Vector3(2.2, 0.04, 0.3), Vector3(0.05, 0.78, 0.0), _tom(PINUS, 4), {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.9, 0.025, 0.2), Vector3(-0.3, 0.8125, 0.18), _tom(MDF, 1), {"giro": Vector3(0, 8, 0)}))
	p.append(_p(Vector3(0.002, 0.001, 0.3), Vector3(0.5, 0.8, 0.0), PRETO))  # risco de lápis
	p.append(_p(Vector3(0.18, 0.006, 0.025), Vector3(0.7, 0.803, 0.06), AMARELO))  # trena
	p.append(_p(Vector3(0.07, 0.07, 0.035), Vector3(0.6, 0.835, 0.06), AMARELO.darkened(0.1)))
	return p


static func _armario_inacabado() -> Array:
	var p: Array = []
	for x in [-0.441, 0.441]:
		p.append(_p(Vector3(0.018, 1.9, 0.5), Vector3(x, 0.95, 0), MDF))
	p.append(_p(Vector3(0.9, 0.018, 0.5), Vector3(0, 1.891, 0), MDF))
	p.append(_p(Vector3(0.864, 0.018, 0.48), Vector3(0, 0.1, 0), MDF))
	p.append(_p(Vector3(0.864, 0.09, 0.018), Vector3(0, 0.045, 0.22), _tom(MDF, 1)))
	p.append(_p(Vector3(0.864, 1.78, 0.006), Vector3(0, 0.99, -0.245), COMPENSADO))
	p.append(_p(Vector3(0.864, 0.018, 0.46), Vector3(0, 1.0, 0.01), _tom(MDF, 2)))
	# furos de pino de prateleira ainda vazios
	for y in [1.3, 1.5]:
		for x in [-0.43, 0.43]:
			p.append(_p(Vector3(0.006, 0.012, 0.012), Vector3(x, y, 0.18), PRETO))
	# porta solta encostada do lado
	var ang := 9.0
	p.append(_p(Vector3(0.44, 1.8, 0.018), Vector3(0.75 - 0.9 * sin(deg_to_rad(ang)), 0.9 * cos(deg_to_rad(ang)), 0.15),
		_tom(MDF, 3), {"giro": Vector3(0, 0, ang)}))
	# dobradiças e parafusos no chão
	p.append(_p(Vector3(0.06, 0.012, 0.035), Vector3(0.3, 0.115, 0.1), METAL))
	p.append(_p(Vector3(0.06, 0.012, 0.035), Vector3(0.22, 0.115, 0.05), METAL))
	p.append(_p(Vector3(0.1, 0.05, 0.07), Vector3(-0.25, 0.134, 0.1), Color("#C79A62")))
	return p


static func _mesa_inacabada() -> Array:
	var p: Array = []
	p.append(_p(Vector3(1.4, 0.035, 0.8), Vector3(0, 0.7625, 0), PINUS, {"forma": "chanfrado"}))
	for z in [-0.36, 0.36]:
		p.append(_p(Vector3(1.22, 0.1, 0.022), Vector3(0, 0.695, z), _tom(PINUS, 1)))
	for x in [-0.62, 0.62]:
		p.append(_p(Vector3(0.022, 0.1, 0.7), Vector3(x, 0.695, 0), _tom(PINUS, 1)))
	for c in [Vector2(-0.62, -0.36), Vector2(-0.62, 0.36), Vector2(0.62, 0.36)]:
		p.append(_p(Vector3(0.06, 0.745, 0.06), Vector3(c.x, 0.3725, c.y), _tom(PINUS, 3)))
	# o quarto pé ainda no chão; o canto fica num calço de retalhos
	p.append(_p(Vector3(0.06, 0.06, 0.745), Vector3(0.35, 0.03, 0.62), _tom(PINUS, 3), {"giro": Vector3(0, 20, 0)}))
	var y := 0.0
	var alturas := [0.25, 0.22, 0.23]
	for i in 3:
		var a: float = alturas[i]
		p.append(_p(Vector3(0.14, a, 0.12), Vector3(0.6 + (i - 1) * 0.008, y + a * 0.5, -0.34), _tom(ESCURA, i)))
		y += a
	# grampo no avental
	p.append(_p(Vector3(0.025, 0.22, 0.012), Vector3(-0.3, 0.7, 0.41), METAL))
	p.append(_p(Vector3(0.025, 0.02, 0.08), Vector3(-0.3, 0.8, 0.385), METAL_ESC))
	p.append(_p(Vector3(0.03, 0.08, 0.03), Vector3(-0.3, 0.56, 0.41), VERMELHO))
	return p


static func _cadeira_inacabada() -> Array:
	var p: Array = []
	p.append(_p(Vector3(0.42, 0.03, 0.42), Vector3(0, 0.45, 0), PINUS, {"forma": "chanfrado"}))
	for x in [-0.19, 0.19]:
		p.append(_p(Vector3(0.04, 0.435, 0.04), Vector3(x, 0.2175, 0.19), _tom(PINUS, 2)))
		p.append(_p(Vector3(0.04, 0.92, 0.04), Vector3(x, 0.46, -0.19), _tom(PINUS, 2)))
	p.append(_p(Vector3(0.34, 0.02, 0.02), Vector3(0, 0.15, -0.19), _tom(PINUS, 1)))
	p.append(_p(Vector3(0.02, 0.02, 0.34), Vector3(-0.19, 0.15, 0), _tom(PINUS, 1)))
	p.append(_p(Vector3(0.34, 0.06, 0.02), Vector3(0, 0.62, -0.19), _tom(PINUS, 4)))  # só uma ripa do encosto
	p.append(_p(Vector3(0.38, 0.02, 0.07), Vector3(0.02, 0.475, 0.04), _tom(PINUS, 4), {"giro": Vector3(0, 12, 0)}))
	return p


static func _estante_inacabada() -> Array:
	var p: Array = []
	for x in [-0.49, 0.49]:
		p.append(_p(Vector3(0.02, 1.8, 0.32), Vector3(x, 0.9, 0), PINUS))
	p.append(_p(Vector3(1.0, 0.02, 0.32), Vector3(0, 1.79, 0), PINUS))
	p.append(_p(Vector3(0.96, 0.02, 0.32), Vector3(0, 0.06, 0), _tom(PINUS, 1)))
	p.append(_p(Vector3(0.96, 0.02, 0.32), Vector3(0, 0.65, 0), _tom(PINUS, 2)))
	p.append(_p(Vector3(0.96, 0.05, 0.02), Vector3(0, 0.025, 0.15), _tom(PINUS, 3)))
	# prateleiras que faltam, empilhadas na frente
	p.append(_p(Vector3(0.96, 0.02, 0.3), Vector3(0, 0.01, 0.42), _tom(PINUS, 4)))
	p.append(_p(Vector3(0.96, 0.02, 0.3), Vector3(0.03, 0.03, 0.43), _tom(PINUS, 5), {"giro": Vector3(0, 4, 0)}))
	p.append(_p(Vector3(0.08, 0.04, 0.05), Vector3(-0.3, 0.06, 0.45), Color("#C79A62")))  # caixinha de parafusos
	# marcas de lápis onde vão as prateleiras
	for y in [1.0, 1.35]:
		p.append(_p(Vector3(0.002, 0.003, 0.28), Vector3(-0.479, y, 0), Color("#6A5A48")))
		p.append(_p(Vector3(0.002, 0.003, 0.28), Vector3(0.479, y, 0), Color("#6A5A48")))
	return p


static func _caixote() -> Array:
	var p: Array = []
	var c := Color("#D9B27C")
	p.append(_p(Vector3(0.56, 0.015, 0.36), Vector3(0, 0.0075, 0), c.darkened(0.1)))
	for x in [-0.28, 0.28]:
		for z in [-0.18, 0.18]:
			p.append(_p(Vector3(0.04, 0.4, 0.04), Vector3(x, 0.2, z), ESCURA.lightened(0.15)))
	for i in 3:
		var y := 0.065 + i * 0.135
		for z in [-0.19, 0.19]:
			p.append(_p(Vector3(0.6, 0.09, 0.02), Vector3(0, y, z), _tom(c, i + (1 if z > 0 else 0))))
		for x in [-0.29, 0.29]:
			p.append(_p(Vector3(0.02, 0.09, 0.36), Vector3(x, y, 0), _tom(c, i + 2)))
	return p


static func _palete(y0: float, semente: int = 0) -> Array:
	var p: Array = []
	var c := Color("#C9A26D")
	for i in 3:
		p.append(_p(Vector3(0.1, 0.022, 1.0), Vector3(-0.55 + i * 0.55, y0 + 0.011, 0), _tom(c, i + semente)))
	for x in [-0.55, 0.0, 0.55]:
		for z in [-0.45, 0.0, 0.45]:
			p.append(_p(Vector3(0.1, 0.078, 0.1), Vector3(x, y0 + 0.061, z), _tom(c.darkened(0.12), semente)))
	for z in [-0.45, 0.0, 0.45]:
		p.append(_p(Vector3(1.2, 0.022, 0.1), Vector3(0, y0 + 0.111, z), _tom(c, semente + 2)))
	for i in 7:
		p.append(_p(Vector3(0.1, 0.022, 1.0), Vector3(-0.55 + i * 0.1833, y0 + 0.133, 0), _tom(c, i + semente * 3)))
	return p


static func _painel_ferramentas() -> Array:
	var p: Array = []
	var y := 1.45
	p.append(_p(Vector3(1.4, 0.9, 0.02), Vector3(0, y, -0.01), Color("#D8C3A0"), {"tex": "perfurado", "tex_escala": 3.0}))
	p.append(_p(Vector3(1.44, 0.04, 0.03), Vector3(0, y + 0.47, -0.005), ESCURA))
	p.append(_p(Vector3(1.44, 0.04, 0.03), Vector3(0, y - 0.47, -0.005), ESCURA))
	var z := 0.02
	# martelo
	p.append(_p(Vector3(0.03, 0.28, 0.025), Vector3(-0.55, y + 0.02, z), Color("#C8925A")))
	p.append(_p(Vector3(0.13, 0.04, 0.04), Vector3(-0.55, y + 0.17, z + 0.01), METAL_ESC))
	# serrote
	p.append(_p(Vector3(0.45, 0.12, 0.004), Vector3(-0.15, y + 0.28, z), METAL))
	p.append(_p(Vector3(0.12, 0.11, 0.025), Vector3(0.13, y + 0.28, z), VERMELHO))
	# chaves de fenda
	var cores := [VERMELHO, AMARELO, Color("#4F8EC9"), VERDE_MAQ]
	for i in 4:
		var x := -0.38 + i * 0.07
		p.append(_p(Vector3(0.028, 0.1, 0.028), Vector3(x, y + 0.02, z + 0.01), cores[i], {"forma": "cilindro"}))
		p.append(_p(Vector3(0.008, 0.12 + i * 0.02, 0.008), Vector3(x, y - 0.09 - i * 0.01, z + 0.01), METAL, {"forma": "cilindro"}))
	# formões
	for i in 4:
		var x := -0.05 + i * 0.06
		p.append(_p(Vector3(0.028, 0.1, 0.028), Vector3(x, y - 0.02, z + 0.01), ESCURA.lightened(0.2), {"forma": "cilindro"}))
		p.append(_p(Vector3(0.012 + i * 0.006, 0.12, 0.005), Vector3(x, y - 0.13, z + 0.01), METAL))
	# grampos sargento
	for i in 3:
		var x := 0.35 + i * 0.1
		p.append(_p(Vector3(0.025, 0.36, 0.012), Vector3(x, y + 0.08, z), METAL))
		p.append(_p(Vector3(0.025, 0.025, 0.09), Vector3(x, y + 0.25, z + 0.04), METAL_ESC))
		p.append(_p(Vector3(0.025, 0.025, 0.09), Vector3(x, y - 0.03, z + 0.04), METAL_ESC))
		p.append(_p(Vector3(0.03, 0.08, 0.03), Vector3(x, y - 0.12, z + 0.04), VERMELHO))
	# trena, alicate e esquadro
	p.append(_p(Vector3(0.08, 0.08, 0.04), Vector3(0.2, y + 0.12, z + 0.01), AMARELO, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.02, 0.16, 0.012), Vector3(-0.62, y - 0.22, z), Color("#4F8EC9"), {"giro": Vector3(0, 0, 8)}))
	p.append(_p(Vector3(0.02, 0.16, 0.012), Vector3(-0.58, y - 0.22, z), Color("#4F8EC9"), {"giro": Vector3(0, 0, -8)}))
	p.append(_p(Vector3(0.3, 0.035, 0.004), Vector3(0.0, y - 0.32, z), METAL))
	p.append(_p(Vector3(0.035, 0.18, 0.02), Vector3(-0.14, y - 0.25, z), ESCURA))
	# prateleirinha com latas
	p.append(_p(Vector3(1.3, 0.02, 0.14), Vector3(0, y - 0.43, 0.07), ESCURA))
	var latas := [Color("#C9D3DC"), Color("#E9A23B"), Color("#B85C44"), Color("#C9D3DC"), Color("#7AA6C9")]
	for i in latas.size():
		var x := -0.5 + i * 0.2
		p.append(_p(Vector3(0.09, 0.11, 0.09), Vector3(x, y - 0.365, 0.07), latas[i], {"forma": "cilindro", "radiais": 10}))
	return p


static func _barril_serragem() -> Array:
	var p: Array = []
	var azul := Color("#4E7FB0")
	p.append(_p(Vector3(0.5, 0.76, 0.5), Vector3(0, 0.38, 0), azul, {"forma": "cilindro", "radiais": 14}))
	for y in [0.12, 0.64]:
		p.append(_p(Vector3(0.52, 0.04, 0.52), Vector3(0, y, 0), azul.darkened(0.15), {"forma": "cilindro", "radiais": 14}))
	p.append(_p(Vector3(0.46, 0.02, 0.46), Vector3(0, 0.745, 0), SERRAGEM, {"forma": "cilindro", "radiais": 14}))
	p.append(_p(Vector3(0.3, 0.1, 0.3), Vector3(0.05, 0.77, -0.03), SERRAGEM, {"forma": "esfera"}))
	# montinho no chão e vassoura encostada
	p.append(_p(Vector3(0.5, 0.1, 0.4), Vector3(0.42, 0.0, 0.25), SERRAGEM, {"forma": "esfera"}))
	p.append(_barra(Vector3(0.36, 0.08, 0.32), Vector3(0.24, 1.3, -0.12), Vector2(0.025, 0.025), Color("#C8925A")))
	p.append(_p(Vector3(0.3, 0.06, 0.06), Vector3(0.36, 0.05, 0.32), VERMELHO))
	p.append(_p(Vector3(0.28, 0.05, 0.05), Vector3(0.36, 0.0, 0.32), Color("#3A3D42")))
	return p


static func _estante_latas() -> Array:
	var p: Array = []
	var cinza := Color("#9AA1A8")
	for x in [-0.48, 0.48]:
		for z in [-0.18, 0.18]:
			p.append(_p(Vector3(0.035, 1.8, 0.035), Vector3(x, 0.9, z), cinza))
	var niveis := [0.1, 0.55, 1.0, 1.45]
	for y in niveis:
		p.append(_p(Vector3(1.0, 0.025, 0.4), Vector3(0, y, 0), cinza.lightened(0.1)))
	var latas := [Color("#E9A23B"), Color("#C9D3DC"), Color("#B85C44"), Color("#7AA6C9"), Color("#E5E2D6"), Color("#8DBF8A")]
	var k := 0
	for n in niveis.size():
		var y: float = niveis[n]
		for i in 4:
			var x := -0.36 + i * 0.24
			if (n + i) % 3 == 0:
				p.append(_p(Vector3(0.2, 0.18, 0.26), Vector3(x, y + 0.1025, 0), Color("#C79A62")))  # caixa de papelão
			else:
				var c: Color = latas[k % latas.size()]
				k += 1
				p.append(_p(Vector3(0.17, 0.19, 0.17), Vector3(x, y + 0.1075, 0.02), c, {"forma": "cilindro", "radiais": 10}))
				p.append(_p(Vector3(0.1, 0.07, 0.003), Vector3(x, y + 0.11, 0.105), CREME))
	return p


# ------------------------------------------------------------------ Veículos
static func _veiculos(pecas: Dictionary) -> void:
	var cores_carro: Array = [
		{"nome": "Branco", "cor": Color("#EEF0EE")},
		{"nome": "Vermelho", "cor": Color("#D9605A")},
		{"nome": "Prata", "cor": Color("#B9C0C7")},
		{"nome": "Azul", "cor": Color("#6E9CCB")},
		{"nome": "Verde-água", "cor": Color("#8FD0BE")},
		{"nome": "Amarelo", "cor": Color("#F2D16B")},
	]
	var hatch_col := [AABB(Vector3(-0.78, 0.12, -1.9), Vector3(1.56, 0.74, 3.8)),
		AABB(Vector3(-0.72, 0.86, -1.78), Vector3(1.44, 0.58, 2.24))]
	pecas["carro_hatch"] = {
		"nome": "Hatch popular (estilo Uno)", "cat": "Veículos", "solido": true,
		"variantes": cores_carro, "colisoes": hatch_col, "partes": _hatch(false),
	}
	pecas["carro_hatch_escada"] = {
		"nome": "Hatch popular com escada no teto", "cat": "Veículos", "solido": true,
		"variantes": cores_carro, "colisoes": hatch_col, "partes": _hatch(true),
	}
	pecas["carro_servico"] = {
		"nome": "Hatch da equipe de rua (escada no teto, faróis acesos)", "cat": "Veículos", "solido": true,
		"variantes": cores_carro, "colisoes": hatch_col, "partes": _hatch(true),
	}
	pecas["caminhonete_madeira"] = {
		"nome": "Caminhonete com carroceria de madeira", "cat": "Veículos", "solido": true,
		"variantes": [
			{"nome": "Azul", "cor": Color("#7FA7C9")},
			{"nome": "Vermelho desbotado", "cor": Color("#D9796E")},
			{"nome": "Verde", "cor": Color("#8DBF8A")},
			{"nome": "Bege", "cor": Color("#E8D6A8")},
			{"nome": "Branco", "cor": Color("#EEF0EE")},
		],
		"colisoes": [AABB(Vector3(-0.93, 0.2, -0.42), Vector3(1.86, 0.96, 3.04)),
			AABB(Vector3(-0.88, 1.16, -0.42), Vector3(1.76, 0.64, 1.36)),
			AABB(Vector3(-1.0, 0.3, -2.64), Vector3(2.0, 1.15, 2.24))],
		"partes": _caminhonete(),
	}


static func _roda(p: Array, x: float, z: float, dia: float, larg: float, calota: Color) -> void:
	var lado := signf(x)
	p.append(_cil_x(dia, larg, Vector3(x, dia * 0.5, z), PNEU, {"radiais": 14}))
	p.append(_cil_x(dia * 0.6, 0.02, Vector3(x + lado * (larg * 0.5 + 0.005), dia * 0.5, z), calota, {"radiais": 12}))
	p.append(_cil_x(dia * 0.18, 0.03, Vector3(x + lado * (larg * 0.5 + 0.015), dia * 0.5, z), METAL_ESC, {"radiais": 8}))


static func _hatch(com_escada: bool) -> Array:
	var p: Array = []
	var cor := Color("#EEF0EE")
	var v := {"var": true}
	var r := 0.28
	var zf := 1.18
	var zt := -1.2
	var yb := 0.22
	# lataria de baixo (até a linha da janela), com os arcos das rodas
	var pts: Array = [Vector2(-1.86, 0.36), Vector2(-1.8, yb)]
	pts.append_array(_arco(zt, r, 0.34, yb))
	pts.append_array(_arco(zf, r, 0.34, yb))
	pts.append_array([Vector2(1.8, yb), Vector2(1.87, 0.34), Vector2(1.88, 0.66), Vector2(1.8, 0.77),
		Vector2(0.98, 0.85), Vector2(-1.82, 0.87), Vector2(-1.87, 0.7)])
	p.append(_perfil(pts, 1.55, 0, cor, 0.035, v))
	# vidros
	p.append(_perfil([Vector2(0.97, 0.84), Vector2(0.44, 1.37), Vector2(-1.5, 1.39), Vector2(-1.79, 0.86)], 1.42, 0, VIDRO_CARRO))
	# teto e colunas
	p.append(_p(Vector3(1.46, 0.05, 1.98), Vector3(0, 1.4, -0.53), cor, {"forma": "chanfrado", "var": true}))
	for x in [-0.713, 0.713]:
		p.append(_barra(Vector3(x, 0.84, 0.98), Vector3(x, 1.39, 0.43), Vector2(0.03, 0.06), cor, v))
		p.append(_p(Vector3(0.03, 0.54, 0.1), Vector3(x, 1.12, -0.3), cor, v))
		p.append(_perfil([Vector2(-1.8, 0.85), Vector2(-1.51, 1.39), Vector2(-1.28, 1.39), Vector2(-1.5, 0.85)], 0.03, x, cor, 0.0, v))
		# frisos de porta, maçaneta e retrovisor
		p.append(_p(Vector3(0.006, 0.6, 0.012), Vector3(x * 1.088, 0.57, 0.93), Color("#55595F")))
		p.append(_p(Vector3(0.006, 0.6, 0.012), Vector3(x * 1.088, 0.57, -0.42), Color("#55595F")))
		p.append(_p(Vector3(0.012, 0.025, 0.1), Vector3(x * 1.09, 0.76, -0.3), METAL_ESC))
		p.append(_p(Vector3(0.12, 0.08, 0.06), Vector3(x * 1.17, 0.95, 0.86), PRETO, {"forma": "chanfrado"}))
		# borrachão lateral
		p.append(_p(Vector3(0.012, 0.05, 1.3), Vector3(x * 1.09, 0.45, 0.0), Color("#3A3D42")))
	# frente
	p.append(_p(Vector3(1.56, 0.15, 0.12), Vector3(0, 0.32, 1.87), Color("#3A3D42"), {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.7, 0.1, 0.02), Vector3(0, 0.63, 1.885), PRETO))
	for i in 3:
		p.append(_p(Vector3(0.68, 0.012, 0.01), Vector3(0, 0.6 + i * 0.03, 1.896), METAL_ESC))
	for x in [-0.53, 0.53]:
		p.append(_p(Vector3(0.36, 0.18, 0.04), Vector3(x, 0.64, 1.88), Color.WHITE, {"forma": "patio", "conjunto": "farol", "atlas": "patio", "detalhe": true}))
		p.append(_p(Vector3(0.07, 0.07, 0.03), Vector3(x * 1.33, 0.57, 1.865), Color("#F2A64B")))
	p.append(_p(Vector3(0.34, 0.11, 0.01), Vector3(0, 0.33, 1.935), Color("#E6E8EA")))
	# traseira
	p.append(_p(Vector3(1.56, 0.15, 0.12), Vector3(0, 0.34, -1.87), Color("#3A3D42"), {"forma": "chanfrado"}))
	for x in [-0.6, 0.6]:
		p.append(_p(Vector3(0.28, 0.24, 0.04), Vector3(x, 0.64, -1.88), Color.WHITE, {"forma": "patio", "conjunto": "lanterna", "atlas": "patio", "detalhe": true}))
	p.append(_p(Vector3(0.34, 0.11, 0.01), Vector3(0, 0.62, -1.89), Color("#E6E8EA")))
	p.append(_p(Vector3(0.9, 0.012, 0.01), Vector3(0, 0.885, -1.8), Color("#55595F")))  # borda da tampa
	# rodas
	for x in [-0.66, 0.66]:
		for z in [zf, zt]:
			_roda(p, x, z, r * 2.0, 0.17, Color("#D4D8DC"))
	if com_escada:
		for z in [0.15, -1.2]:
			p.append(_p(Vector3(1.38, 0.03, 0.045), Vector3(0, 1.48, z), PRETO))
			for x in [-0.66, 0.66]:
				p.append(_p(Vector3(0.05, 0.06, 0.07), Vector3(x, 1.445, z), PRETO))
		var alu := METAL
		var zc := -0.45
		var comp := 3.2
		for x in [-0.21, 0.21]:
			p.append(_p(Vector3(0.035, 0.07, comp), Vector3(x, 1.53, zc), alu))
			for s in [-1.0, 1.0]:
				p.append(_p(Vector3(0.045, 0.08, 0.06), Vector3(x, 1.53, zc + s * (comp * 0.5 + 0.02)), PRETO))
		var n := 11
		for i in n:
			var z := zc - comp * 0.5 + 0.15 + i * (comp - 0.3) / (n - 1)
			p.append(_cil_x(0.028, 0.42, Vector3(0, 1.53, z), alu, {"radiais": 6}))
		for z in [0.15, -1.2]:
			p.append(_p(Vector3(0.5, 0.012, 0.04), Vector3(0, 1.572, z), LARANJA))
			for x in [-0.25, 0.25]:
				p.append(_p(Vector3(0.012, 0.09, 0.04), Vector3(x, 1.53, z), LARANJA))
	return p


static func _caminhonete() -> Array:
	var p: Array = []
	var cor := Color("#7FA7C9")
	var v := {"var": true}
	var r := 0.38
	var zf := 1.75
	var zt := -1.6
	var yb := 0.45
	# cabine + capô
	var pts: Array = [Vector2(-0.4, yb)]
	pts.append_array(_arco(zf, r, 0.47, yb))
	pts.append_array([Vector2(2.52, yb), Vector2(2.6, 0.58), Vector2(2.6, 0.98), Vector2(2.5, 1.1),
		Vector2(1.3, 1.16), Vector2(-0.4, 1.16)])
	p.append(_perfil(pts, 1.86, 0, cor, 0.04, v))
	p.append(_perfil([Vector2(1.3, 1.15), Vector2(0.94, 1.76), Vector2(-0.3, 1.78), Vector2(-0.38, 1.15)], 1.74, 0, VIDRO_CARRO))
	p.append(_p(Vector3(1.8, 0.06, 1.32), Vector3(0, 1.79, 0.3), cor, {"forma": "chanfrado", "var": true}))
	for x in [-0.875, 0.875]:
		p.append(_barra(Vector3(x, 1.15, 1.3), Vector3(x, 1.78, 0.93), Vector2(0.04, 0.07), cor, v))
		p.append(_p(Vector3(0.04, 0.63, 0.18), Vector3(x, 1.47, -0.3), cor, v))
		p.append(_p(Vector3(0.006, 0.68, 0.012), Vector3(x * 1.065, 0.82, 1.24), Color("#55595F")))
		p.append(_p(Vector3(0.006, 0.68, 0.012), Vector3(x * 1.065, 0.82, -0.2), Color("#55595F")))
		p.append(_p(Vector3(0.012, 0.03, 0.12), Vector3(x * 1.07, 1.05, -0.05), CROMO))
		# retrovisor no braço
		p.append(_p(Vector3(0.16, 0.02, 0.02), Vector3(x * 1.08, 1.3, 1.15), CROMO))
		p.append(_p(Vector3(0.04, 0.18, 0.12), Vector3(x * 1.18, 1.32, 1.15), CROMO, {"forma": "chanfrado"}))
		# estribo
		p.append(_p(Vector3(0.14, 0.04, 1.5), Vector3(x * 1.03, 0.42, 0.45), METAL_ESC))
	# frente cromada
	p.append(_p(Vector3(1.42, 0.42, 0.02), Vector3(0, 0.8, 2.605), CROMO))
	p.append(_p(Vector3(1.3, 0.32, 0.02), Vector3(0, 0.8, 2.615), Color("#3A3D42")))
	for i in 5:
		p.append(_p(Vector3(1.28, 0.015, 0.01), Vector3(0, 0.68 + i * 0.06, 2.627), METAL))
	for x in [-0.58, 0.58]:
		p.append(_cil_z(0.22, 0.03, Vector3(x, 0.8, 2.625), CROMO, {"radiais": 12}))
		p.append(_p(Vector3(0.24, 0.24, 0.03), Vector3(x, 0.8, 2.645), Color.WHITE, {"forma": "patio", "conjunto": "farol_redondo", "atlas": "patio", "detalhe": true}))
	p.append(_p(Vector3(1.96, 0.16, 0.14), Vector3(0, 0.5, 2.63), CROMO, {"forma": "chanfrado"}))
	p.append(_p(Vector3(0.34, 0.11, 0.01), Vector3(0, 0.5, 2.705), Color("#E6E8EA")))
	# chassi e paralamas traseiros
	p.append(_p(Vector3(1.2, 0.2, 2.3), Vector3(0, 0.62, -1.5), PRETO))
	var fora: Array = []
	var dentro: Array = []
	for i in 11:
		var a := PI * float(i) / 10.0
		fora.append(Vector2(zt + cos(a) * 0.5, r + sin(a) * 0.5))
		dentro.append(Vector2(zt + cos(PI - a) * 0.44, r + sin(PI - a) * 0.44))
	var arco_pts: Array = fora.duplicate()
	arco_pts.append_array(dentro)
	for x in [-0.8, 0.8]:
		p.append(_perfil(arco_pts, 0.32, x, PRETO))
	# carroceria de madeira
	var zc := -1.53
	var comp := 2.22
	p.append(_p(Vector3(2.0, 0.05, comp), Vector3(0, 0.925, zc), PINUS.darkened(0.05)))
	for i in 9:
		p.append(_p(Vector3(0.012, 0.004, comp), Vector3(-0.9 + i * 0.225, 0.951, zc), ESCURA))
	for z in [-0.9, -2.3]:
		p.append(_p(Vector3(2.0, 0.08, 0.1), Vector3(0, 0.86, z), ESCURA))
	for x in [-0.98, 0.98]:
		for z in [-0.45, zc, -2.6]:
			p.append(_p(Vector3(0.07, 0.52, 0.07), Vector3(x, 1.2, z), ESCURA))
		for i in 3:
			p.append(_p(Vector3(0.04, 0.09, comp), Vector3(x * 1.008, 1.03 + i * 0.17, zc), _tom(PINUS, i + 1)))
	for z in [-0.44, -2.62]:
		for i in 3:
			p.append(_p(Vector3(2.0, 0.09, 0.04), Vector3(0, 1.03 + i * 0.17, z), _tom(PINUS, i + 3)))
	# grade de proteção do vidro traseiro
	p.append(_p(Vector3(1.9, 0.05, 0.05), Vector3(0, 1.72, -0.44), ESCURA))
	for x in [-0.6, 0.0, 0.6]:
		p.append(_p(Vector3(0.05, 0.3, 0.05), Vector3(x, 1.57, -0.44), ESCURA))
	# traseira
	for x in [-0.6, 0.6]:
		p.append(_p(Vector3(0.025, 0.02, 0.025), Vector3(x, 1.37, -2.65), METAL_ESC))  # trinco
	p.append(_p(Vector3(1.9, 0.12, 0.12), Vector3(0, 0.64, -2.66), METAL_ESC, {"forma": "chanfrado"}))
	for x in [-0.82, 0.82]:
		p.append(_p(Vector3(0.2, 0.15, 0.05), Vector3(x, 0.8, -2.66), Color.WHITE, {"forma": "patio", "conjunto": "lanterna", "atlas": "patio", "detalhe": true}))
	p.append(_p(Vector3(0.34, 0.11, 0.01), Vector3(0, 0.8, -2.645), Color("#E6E8EA")))
	# rodas
	for x in [-0.8, 0.8]:
		for z in [zf, zt]:
			_roda(p, x, z, r * 2.0, 0.25, CROMO)
	return p
