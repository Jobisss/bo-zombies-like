extends RefCounted
## Detalhes dos cômodos do térreo (29/12): murais, quadros e cartazes na parede, tapetes e pintura no piso,
## letreiros do Galpão, instrumentos do Estúdio, armário aéreo da Copa e a máquina de lanche.
## Cada peça é UMA malha com um atlas só (dados/texturas_pecas/comodos.png, ou comodos_chao.png para o que tem
## recorte), feitos por ferramentas/textura_comodos.py: tudo junto custa 1 desenho por atlas em cada lote.
## Só a máquina de lanche tem colisão. Frente = +Z; parede em z = 0; o piso das zonas fica em y = 0,05.

const CAT := "Cômodos"
const ATLAS := 1024.0
const PISO := 0.05
const R_ESCURO := Rect2(928, 96, 32, 32)
const R_MADEIRA := Rect2(960, 96, 64, 32)
const R_LANCHE := Rect2(0, 304, 160, 304)
const R_LANCHE_LADO := Rect2(916, 496, 48, 160)
const R_ARMARIO := Rect2(160, 496, 256, 96)
const R_PASSADEIRA := Rect2(640, 256, 96, 192)
const R_PONTA := Rect2(640, 448, 96, 24)

# quadros com moldura: nome, pedaço de comodos.png, tamanho (largura, altura, fundo), altura do meio
const QUADROS := {
	"mural_cidade": ["Mural: conectando todo mundo", Rect2(0, 0, 448, 160), Vector3(4.2, 1.5, 0.05), 1.95],
	"mural_estrada": ["Mural: até logo", Rect2(464, 496, 448, 160), Vector3(4.2, 1.5, 0.05), 1.95],
	"topologia": ["Painel: topologia da rede", Rect2(448, 0, 320, 160), Vector3(3.0, 1.5, 0.06), 1.8],
	"cardapio": ["Lousa: cardápio", Rect2(768, 0, 160, 128), Vector3(1.4, 1.12, 0.05), 2.2],
	"disco_ouro": ["Disco de ouro", Rect2(928, 0, 96, 96), Vector3(0.6, 0.6, 0.04), 1.9],
	"dias_sem_cair": ["Placa: dias sem cair a rede", Rect2(768, 128, 160, 64), Vector3(1.4, 0.56, 0.04), 2.1],
	"kanban": ["Quadro de tarefas", Rect2(768, 196, 256, 136), Vector3(2.2, 1.17, 0.05), 1.9],
	"extintor": ["Extintor na caixa", Rect2(160, 304, 80, 120), Vector3(0.46, 0.69, 0.18), 1.55],
	"disjuntores": ["Quadro de força", Rect2(240, 304, 120, 160), Vector3(0.8, 1.07, 0.14), 1.6],
	"relogio": ["Relógio de parede", Rect2(360, 304, 96, 96), Vector3(0.52, 0.52, 0.06), 2.45],
	"paisagem": ["Quadro: serra", Rect2(464, 336, 160, 112), Vector3(1.2, 0.84, 0.05), 1.85],
	"abstrato": ["Quadro: formas", Rect2(624, 336, 160, 112), Vector3(1.2, 0.84, 0.05), 1.85],
	"mapa_predio": ["Mapa do prédio", Rect2(784, 336, 232, 152), Vector3(1.8, 1.18, 0.05), 1.85],
}
const CARTAZES := ["fibra", "funcionario", "caneca", "show", "modem", "capacete", "roteador", "volte"]
# deitado no piso: nome, pedaço de comodos_chao.png, largura e comprimento em metros
const NO_PISO := {
	"tapete_vinil": ["Tapete redondo: disco de vinil", Rect2(0, 0, 384, 384), 4.4, 4.4],
	"tapete_geometrico": ["Tapete geométrico", Rect2(384, 0, 384, 256), 5.4, 3.6],
	"medalhao": ["Medalhão de granito", Rect2(768, 0, 256, 256), 3.4, 3.4],
	"tapete_ladrilho": ["Tapete de ladrilho hidráulico", Rect2(384, 256, 256, 256), 4.2, 4.2],
	"vaga": ["Cantos de vaga pintados", Rect2(0, 384, 192, 192), 2.4, 2.4],
	"grelha": ["Canaleta de cabos com grelha (2 m)", Rect2(192, 384, 192, 64), 2.0, 0.6],
	"zebra_moldura": ["Moldura zebrada", Rect2(192, 448, 192, 128), 4.4, 2.9],
	"doca": ["DOCA 1 pintado no chão", Rect2(384, 704, 256, 96), 3.0, 1.1],
	"pneu": ["Marca de pneu", Rect2(640, 704, 256, 128), 4.0, 1.7],
	"mancha": ["Mancha no concreto", Rect2(896, 704, 128, 128), 1.8, 1.8],
	"guia": ["Guia verde com setas (2 m)", Rect2(0, 832, 256, 64), 2.0, 0.5],
}
# recortado na parede: nome, pedaço de comodos_chao.png, largura, altura, altura do meio
const NA_PAREDE := {
	"letreiro_galpao": ["Letreiro pintado: GALPÃO 01", Rect2(0, 576, 512, 128), 4.8, 1.2, 4.2],
	"letreiro_connect": ["Letreiro pintado: BR CONNECT", Rect2(512, 576, 512, 128), 6.4, 1.6, 4.4],
	"letreiro_bitonet": ["Letreiro pintado: BITONET", Rect2(0, 704, 384, 128), 4.8, 1.6, 4.4],
	"violao": ["Violão na parede", Rect2(768, 256, 96, 256), 0.42, 1.12, 1.9],
	"guitarra": ["Guitarra na parede", Rect2(864, 256, 96, 256), 0.42, 1.12, 1.9],
}


static func pecas(p: Callable) -> Dictionary:
	var d := {}
	for k: String in QUADROS:
		var q: Array = QUADROS[k]
		d["quadro_" + k] = _na_parede(q[0], q[3], [_parte(p, k, q[2], float(q[3]))])
	for k in CARTAZES.size():
		d["cartaz_" + String(CARTAZES[k])] = _na_parede("Cartaz: " + String(CARTAZES[k]), 1.9,
			[_parte(p, "cartaz_%d" % k, Vector3(0.74, 1.05, 0.02), 1.9)])
	for k: String in NA_PAREDE:
		var q: Array = NA_PAREDE[k]
		d[k] = _na_parede(q[0], q[4], [_parte(p, k, Vector3(q[2], q[3], 0.02), float(q[4]), true)])
	for k: String in NO_PISO:
		var q: Array = NO_PISO[k]
		d["piso_" + k] = {"nome": q[0], "cat": CAT, "solido": false,
			"partes": [_parte(p, k, Vector3(q[2], 0.004, q[3]), 0.002, true)]}
	d["passadeira"] = {"nome": "Passadeira com franja (1,4 × 1 m, estique)", "cat": CAT, "solido": false,
		"partes": [_parte(p, "passadeira", Vector3(1.4, 0.004, 1.0), 0.002, true)]}
	d["armario_aereo_copa"] = _na_parede("Armário aéreo da Copa (2,4 m)", 1.95, [_parte(p, "armario_aereo", Vector3(2.4, 0.8, 0.36), 1.95)])
	d["maquina_lanche"] = {"nome": "Máquina de lanche (vitrine acesa)", "cat": CAT, "solido": true,
		"partes": [_parte(p, "lanche", Vector3(1.05, 1.98, 0.8), 0.99)]}
	return d


static func _na_parede(nome: String, ancora: float, partes: Array) -> Dictionary:
	return {"nome": nome, "cat": CAT, "solido": false, "parede": {"fundo": 0.0, "ancora": ancora}, "partes": partes}


static func _parte(p: Callable, conjunto: String, tam: Vector3, y: float, recorte := false) -> Dictionary:
	var e := {"forma": "comodos", "conjunto": conjunto, "atlas": "comodos_chao" if recorte else "comodos"}
	if recorte:
		e.merge({"recorte": true, "detalhe": true, "vazado": true})
	elif conjunto != "lanche":
		e["detalhe"] = true
	return p.call(tam, Vector3(0, y, 0), Color.WHITE, e)


## Malha medida pelo centro da parte (o y vem da posição dela).
static func malha(conjunto: String, tam: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if QUADROS.has(conjunto):
		_quadro(st, tam, QUADROS[conjunto][1], R_ESCURO)
	elif conjunto.begins_with("cartaz_"):
		_quadro(st, tam, Rect2(int(conjunto.get_slice("_", 1)) * 96, 164, 96, 136), R_ESCURO)
	elif NA_PAREDE.has(conjunto):
		_plano(st, Vector3(-tam.x, -tam.y, tam.z) * 0.5, Vector3(tam.x, 0, 0), Vector3(0, tam.y, 0), NA_PAREDE[conjunto][1])
	elif NO_PISO.has(conjunto):
		_deitado(st, tam, NO_PISO[conjunto][1])
	else:
		match conjunto:
			"passadeira":
				_passadeira(st, tam)
			"armario_aereo":
				_quadro(st, tam, R_ARMARIO, R_MADEIRA)
			"lanche":
				_caixa(st, tam, R_LANCHE, R_LANCHE_LADO, R_ESCURO)
	st.index()
	return st.commit()


static func _v(st: SurfaceTool, p: Vector3, n: Vector3, r: Rect2, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_uv((r.position + Vector2(1, 1) + uv * (r.size - Vector2(2, 2))) / ATLAS)
	st.add_vertex(p)


## Retângulo com o desenho inteiro, cortado em pedaços (a luz assada é por vértice).
static func _plano(st: SurfaceTool, o: Vector3, ex: Vector3, ey: Vector3, r: Rect2, passo := 0.8) -> void:
	var nx := maxi(1, ceili(ex.length() / passo))
	var ny := maxi(1, ceili(ey.length() / passo))
	var n := ex.cross(ey).normalized()
	for i in nx:
		for j in ny:
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
				var u := Vector2((i + c.x) / nx, (j + c.y) / ny)
				_v(st, o + ex * u.x + ey * u.y, n, r, Vector2(u.x, 1.0 - u.y))


## Deitado no piso; o alto do desenho aponta para -Z.
static func _deitado(st: SurfaceTool, tam: Vector3, r: Rect2) -> void:
	_plano(st, Vector3(-tam.x * 0.5, PISO + 0.007, tam.z * 0.5), Vector3(tam.x, 0, 0), Vector3(0, 0, -tam.z), r)


## Passadeira ao comprido em Z: o desenho repete sem esticar, com franja nas duas pontas.
static func _passadeira(st: SurfaceTool, tam: Vector3) -> void:
	var y := PISO + 0.009
	var f := 0.3 * tam.x / 1.4
	var meio := maxf(0.1, tam.z - 2.0 * f)
	var n := maxi(1, roundi(meio / (2.0 * tam.x)))
	var l := meio / n
	var x := tam.x * 0.5
	for k in n:
		_plano(st, Vector3(-x, y, meio * 0.5 - k * l), Vector3(tam.x, 0, 0), Vector3(0, 0, -l), R_PASSADEIRA)
	_plano(st, Vector3(-x, y, meio * 0.5 + f), Vector3(tam.x, 0, 0), Vector3(0, 0, -f), R_PONTA)
	_plano(st, Vector3(x, y, -meio * 0.5 - f), Vector3(-tam.x, 0, 0), Vector3(0, 0, f), R_PONTA)


## Caixa encostada na parede: a parede fica em z = 0 e o desenho na frente.
static func _quadro(st: SurfaceTool, tam: Vector3, frente: Rect2, lados: Rect2) -> void:
	var x := tam.x * 0.5
	var y := tam.y * 0.5
	var z := tam.z
	_plano(st, Vector3(-x, -y, z), Vector3(tam.x, 0, 0), Vector3(0, tam.y, 0), frente)
	_plano(st, Vector3(x, -y, z), Vector3(0, 0, -z), Vector3(0, tam.y, 0), lados)
	_plano(st, Vector3(-x, -y, 0), Vector3(0, 0, z), Vector3(0, tam.y, 0), lados)
	_plano(st, Vector3(-x, y, z), Vector3(tam.x, 0, 0), Vector3(0, 0, -z), lados)
	_plano(st, Vector3(-x, -y, 0), Vector3(tam.x, 0, 0), Vector3(0, 0, z), lados)


static func _caixa(st: SurfaceTool, tam: Vector3, frente: Rect2, lado: Rect2, topo: Rect2) -> void:
	var a := tam * 0.5
	_plano(st, Vector3(-a.x, -a.y, a.z), Vector3(tam.x, 0, 0), Vector3(0, tam.y, 0), frente)
	_plano(st, Vector3(a.x, -a.y, -a.z), Vector3(-tam.x, 0, 0), Vector3(0, tam.y, 0), topo)
	_plano(st, Vector3(a.x, -a.y, a.z), Vector3(0, 0, -tam.z), Vector3(0, tam.y, 0), lado)
	_plano(st, Vector3(-a.x, -a.y, -a.z), Vector3(0, 0, tam.z), Vector3(0, tam.y, 0), lado)
	_plano(st, Vector3(-a.x, a.y, a.z), Vector3(tam.x, 0, 0), Vector3(0, 0, -tam.z), topo)
