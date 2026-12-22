class_name MalhaSuave
extends RefCounted
## Monta uma malha só, com cor por vértice, a partir de peças em anéis (tubos, cúpulas, botões).
## A normal é suave dentro da peça e quebra entre uma peça e outra: redondo sem precisar de
## muitos triângulos. Usada no Mouse Bumerangue e na mão dele.

var _pontos := PackedVector3Array()
var _normais := PackedVector3Array()
var _cores := PackedColorArray()
var _indices := PackedInt32Array()


## aneis: anéis com o mesmo número de pontos. cores: por anel, uma Color ou um PackedColorArray
## (uma por ponto). fora: para que lado a peça olha, quando ela não é fechada (ex.: um botão).
func peca(aneis: Array[PackedVector3Array], cores: Array, tampa_inicio := false,
		tampa_fim := false, fora := Vector3.ZERO) -> void:
	var lados := aneis[0].size()
	var pontos := PackedVector3Array()
	var tris := PackedInt32Array()
	for anel in aneis:
		pontos.append_array(anel)
	for s in aneis.size() - 1:
		for i in lados:
			var a := s * lados + i
			var b := s * lados + (i + 1) % lados
			tris.append_array([a, b, b + lados, a, b + lados, a + lados])
	var meio := Vector3.ZERO
	for p in pontos:
		meio += p
	meio /= pontos.size()
	var normais := PackedVector3Array()
	normais.resize(pontos.size())
	var saldo := 0.0
	for t in range(0, tris.size(), 3):
		var a := pontos[tris[t]]
		var n := (pontos[tris[t + 1]] - a).cross(pontos[tris[t + 2]] - a)
		saldo += n.dot(fora if fora != Vector3.ZERO else a - meio)
		for k in 3:
			normais[tris[t + k]] += n
	var sinal := 1.0 if saldo > 0.0 else -1.0
	var base := _pontos.size()
	for i in pontos.size():
		var cor: Variant = cores[i / lados]
		_vertice(pontos[i], (normais[i] * sinal).normalized(), cor if cor is Color else cor[i % lados])
	for t in range(0, tris.size(), 3):
		if (pontos[tris[t + 1]] - pontos[tris[t]]).cross(pontos[tris[t + 2]] - pontos[tris[t]]).length_squared() < 1e-16:
			continue
		_triangulo(base + tris[t], base + tris[t + 1], base + tris[t + 2], sinal)
	if tampa_inicio:
		_tampa(aneis[0], cores[0], aneis[0][0] - aneis[1][0])
	if tampa_fim:
		_tampa(aneis[-1], cores[-1], aneis[-1][0] - aneis[-2][0])


## Tubo ao longo de uma linha de pontos (cabo).
func tubo(linha: PackedVector3Array, raio: float, lados: int, cor: Color, fechado := false) -> void:
	var aneis: Array[PackedVector3Array] = []
	var cores: Array = []
	var n := linha.size()
	var lado := Vector3.ZERO
	for i in n:
		var antes := linha[(i - 1 + n) % n] if fechado else linha[maxi(i - 1, 0)]
		var depois := linha[(i + 1) % n] if fechado else linha[mini(i + 1, n - 1)]
		var dir := (depois - antes).normalized()
		if lado == Vector3.ZERO:
			lado = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
		# leva o lado do anel anterior: o tubo não torce nas curvas
		lado = (lado - dir * lado.dot(dir)).normalized()
		aneis.append(circulo(linha[i], lado * raio, dir.cross(lado) * raio, lados))
		cores.append(cor)
	if fechado:
		aneis.append(aneis[0])
		cores.append(cor)
	peca(aneis, cores, not fechado, not fechado)


static func circulo(centro: Vector3, eixo_a: Vector3, eixo_b: Vector3, lados: int) -> PackedVector3Array:
	var anel := PackedVector3Array()
	for i in lados:
		var ang := TAU * i / lados
		anel.append(centro + eixo_a * cos(ang) + eixo_b * sin(ang))
	return anel


func fechar() -> ArrayMesh:
	var dados: Array = []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = _pontos
	dados[Mesh.ARRAY_NORMAL] = _normais
	dados[Mesh.ARRAY_COLOR] = _cores
	dados[Mesh.ARRAY_INDEX] = _indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	return malha


func _tampa(anel: PackedVector3Array, cor: Variant, rumo: Vector3) -> void:
	var n := (anel[anel.size() / 3] - anel[0]).cross(anel[anel.size() * 2 / 3] - anel[0]).normalized()
	var sinal := 1.0 if n.dot(rumo) > 0.0 else -1.0
	var base := _pontos.size()
	for i in anel.size():
		_vertice(anel[i], n * sinal, cor if cor is Color else cor[i])
	for i in range(1, anel.size() - 1):
		_triangulo(base, base + i, base + i + 1, sinal)


func _vertice(p: Vector3, n: Vector3, cor: Color) -> void:
	_pontos.append(p)
	_normais.append(n)
	_cores.append(cor)


## No Godot a frente do triângulo é desenhada no sentido horário.
func _triangulo(a: int, b: int, c: int, sinal: float) -> void:
	_indices.append_array([a, c, b] if sinal > 0.0 else [a, b, c])
