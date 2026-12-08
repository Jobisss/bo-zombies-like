extends RefCounted
## Dois lotes por lance: chapa dos degraus e estrutura de ferro pintado.
## O eixo -Z aponta para o topo, igual à escada de alvenaria.

const DIREITA := 1
const ESQUERDA := 2
const ALTURA_CORRIMAO := 0.96
const ESPESSURA_RAMPA := 0.08
const FACES := [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]
const ORDEM := [0, 2, 1, 0, 3, 2]


static func caixas_degraus(tam: Vector3, quantidade: int) -> Array[AABB]:
	var caixas: Array[AABB] = []
	var largura := tam.x * 0.5 - _largura_longarina(tam) * 0.62
	var piso := tam.z / quantidade
	var espelho := tam.y / quantidade
	var chapa := minf(0.052, espelho * 0.44)
	for i in quantidade:
		var frente := tam.z * 0.5 - i * piso
		var topo := -tam.y * 0.5 + (i + 1) * espelho
		caixas.append(AABB(Vector3(-largura, topo - chapa, frente - piso), Vector3(2.0 * largura, chapa, piso)))
	return caixas


static func degraus(caixas: Array[AABB]) -> ArrayMesh:
	var st := _superficie()
	for caixa in caixas:
		_caixa(st, caixa.position, caixa.end)
	return _fechar(st)


static func estrutura(tam: Vector3, quantidade: int, corrimaos: int) -> ArrayMesh:
	var st := _superficie()
	var largura := _largura_longarina(tam)
	var alma := minf(0.14, tam.y / quantidade * 0.62)
	var base := -tam.y * 0.5
	var fundo := tam.z * 0.5
	var tubo := minf(0.042, largura * 0.8)
	var passo := tam.z / quantidade
	var espelho := tam.y / quantidade
	for opcao in [DIREITA, ESQUERDA]:
		var x := _eixo_longarina(tam, opcao)
		_caixa(st, Vector3(x - largura * 0.5, base - alma * 0.7, -fundo),
			Vector3(x + largura * 0.5, base + alma * 0.3, fundo), tam.y)
		for i in quantidade:
			var traseira := fundo - (i + 1) * passo
			var topo := base + (i + 1) * espelho
			_caixa(st, Vector3(x - largura * 0.34, topo - espelho * 0.50, traseira + passo * 0.12),
				Vector3(x + largura * 0.34, topo - minf(0.036, espelho * 0.28), traseira + passo * 0.40))
		if not (corrimaos & opcao):
			continue
		for altura in [0.40, 0.66, ALTURA_CORRIMAO]:
			var perfil := tubo if altura == ALTURA_CORRIMAO else tubo * 0.55
			_caixa(st, Vector3(x - perfil * 0.5, base + altura - perfil, -fundo),
				Vector3(x + perfil * 0.5, base + altura, fundo), tam.y)
		var postes := clampi(ceili(tam.z / 1.7), 1, 18)
		for i in postes + 1:
			var z := lerpf(fundo - tubo * 0.5, -fundo + tubo * 0.5, float(i) / postes)
			var pe := base + (fundo - z) * tam.y / tam.z
			_caixa(st, Vector3(x - tubo * 0.5, pe, z - tubo * 0.5),
				Vector3(x + tubo * 0.5, pe + ALTURA_CORRIMAO, z + tubo * 0.5))
	return _fechar(st)


## O lance apoia o jogador em uma rampa fina. Os lados abertos continuam atravessáveis por baixo.
static func adicionar_colisao(corpo: StaticBody3D, tam: Vector3, corrimaos: int) -> void:
	var hx := tam.x * 0.5
	var rampa := _colisao_inclinada(corpo, tam, -hx, hx, -ESPESSURA_RAMPA, 0.0)
	rampa.name = "RampaAberta"
	var lateral := minf(0.065, _largura_longarina(tam)) * 0.5
	for opcao in [DIREITA, ESQUERDA]:
		if corrimaos & opcao:
			var x := _eixo_longarina(tam, opcao)
			var guarda := _colisao_inclinada(corpo, tam, x - lateral, x + lateral, 0.0, ALTURA_CORRIMAO)
			guarda.name = "GuardaDireita" if opcao == DIREITA else "GuardaEsquerda"


static func _colisao_inclinada(corpo: StaticBody3D, tam: Vector3, x0: float, x1: float,
		y0: float, y1: float) -> CollisionShape3D:
	var z := tam.z * 0.5
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([
		Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x0, y1, z), Vector3(x1, y1, z),
		Vector3(x0, y0 + tam.y, -z), Vector3(x1, y0 + tam.y, -z),
		Vector3(x0, y1 + tam.y, -z), Vector3(x1, y1 + tam.y, -z),
	])
	var forma := CollisionShape3D.new()
	forma.shape = shape
	corpo.add_child(forma)
	return forma


static func _largura_longarina(tam: Vector3) -> float:
	return minf(tam.x * 0.11, 0.076)


static func _eixo_longarina(tam: Vector3, lado: int) -> float:
	var centro := (tam.x - _largura_longarina(tam)) * 0.5 - minf(0.075, tam.x * 0.075)
	return centro if lado == DIREITA else -centro


static func _superficie() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


static func _fechar(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	st.index()
	return st.commit()


## Uma caixa simples, com desnível na ponta -Z para longarinas e corrimãos.
static func _caixa(st: SurfaceTool, a: Vector3, b: Vector3, subida: float = 0.0) -> void:
	var v := [
		Vector3(a.x, a.y + subida, a.z), Vector3(b.x, a.y + subida, a.z),
		Vector3(b.x, b.y + subida, a.z), Vector3(a.x, b.y + subida, a.z),
		Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z),
		Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z),
	]
	for f in FACES:
		for k in ORDEM:
			st.add_vertex(v[f[k]])
