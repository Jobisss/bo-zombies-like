class_name CorteReal
extends RefCounted
## "Corte Real", o G da Fibra Laser: por alguns segundos o feixe não esquenta, atravessa criaturas e
## objetos e CORTA o que ele varre. Entre um quadro e outro a mira desenha um leque; tudo cujo meio
## ficou dentro do leque é cortado exatamente nesse plano: a criatura leva o golpe (e, se morrer, cai
## partida em duas ali), o objeto é fatiado (CorteObjetos) e as paredes ficam com o risco em brasa.
## Quem corta e soma o dano é só o atirador; o desenho vai para todos por _fx_laser.

const ALCANCE := 14.0
const VOLTA := 0.35  # quanto do golpe dão as passadas seguintes na mesma criatura
const ESPERA := 0.40  # s até a mesma criatura poder ser cortada de novo
const PARADO := 0.22  # s com o feixe parado em cima dela também corta
const GIRO_MIN := 0.012  # rad: menos que isso junta com o próximo quadro
const PASSO_RISCO := 0.045  # rad entre um raio e outro ao riscar a parede

var at: Atirador
var _dir := Vector3.ZERO  # direção do último corte
var _n := Vector3.UP
var _cortados := {}  # criatura -> [quando, vezes]
var _em_cima := {}  # criatura -> s com o feixe parado nela
var _t := 0.0


func _init(atirador: Atirador) -> void:
	at = atirador


func comecar() -> void:
	_dir = Vector3.ZERO
	_n = Vector3.UP
	_cortados.clear()
	_em_cima.clear()


## Um quadro do modo ligado. Devolve onde o feixe acaba.
func passo(dt: float, a: Dictionary) -> Vector3:
	_t += dt
	var cam := at.jogador.camera
	var olho := cam.global_position
	var dir := -cam.global_basis.z
	if _dir == Vector3.ZERO:
		_dir = dir
	var r := _parede(olho, dir, float(a["alcance"]))
	var fim: Vector3 = r.get("position", olho + dir * float(a["alcance"]))
	var giro := _dir.angle_to(dir)
	var laser := CorteLaser.de(at)
	if giro >= GIRO_MIN:
		if giro < 2.6:
			_n = _dir.cross(dir).normalized()
			_varrer(a, olho, _dir, dir)
			var vezes := clampi(ceili(giro / PASSO_RISCO), 1, 6)
			for i in vezes:
				var d := _dir.slerp(dir, float(i + 1) / vezes)
				var p := r if i == vezes - 1 else _parede(olho, d, float(a["alcance"]))
				if p.is_empty():
					laser.levantar(at)
				else:
					laser.riscar(at, p["position"], p["normal"], true)
		_dir = dir
	elif not r.is_empty():
		laser.riscar(at, fim, r["normal"], true)
	if not r.is_empty() and randf() < dt * 22.0:
		laser.faiscar(fim, r["normal"], 2, 1.3, 1)
	_parado_em_cima(dt, a, olho, dir)
	return fim


## A primeira coisa firme na frente (criatura, objeto e móvel não seguram o feixe).
func _parede(de: Vector3, dir: Vector3, alcance: float) -> Dictionary:
	var fora: Array[RID] = [at.jogador.get_rid()]
	var espaco := at.get_world_3d().direct_space_state
	for i in 8:
		var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + dir * alcance, 1, fora))
		if r.is_empty():
			return r
		var col: Object = r["collider"]
		if not col.has_meta("boneco") and not col.has_meta("interativo"):
			return r
		fora.append(r["rid"])
	return {}


func _livre(de: Vector3, ate: Vector3) -> bool:
	return _parede(de, de.direction_to(ate), maxf(de.distance_to(ate) - 0.1, 0.05)).is_empty()


# ------------------------------------------------------------------ a varrida
func _varrer(a: Dictionary, olho: Vector3, d0: Vector3, d1: Vector3) -> void:
	var alvos := {}
	for z in at.get_tree().get_nodes_in_group("bonecos"):
		if not _pode(z, olho):
			continue
		var p := _no_plano(z, olho)
		if p == Vector3.INF:
			continue
		var v := p - olho
		if d0.cross(v).dot(_n) < 0.0 or v.cross(d1).dot(_n) <= 0.0 or v.dot(d1) < 0.0:
			continue
		_golpear(a, alvos, z, p, olho, d0, d1)
	_bater(alvos, olho)
	for i in at.get_tree().get_nodes_in_group("interativos"):
		if i is Interativos and i.corte and i.corte.passar(olho, d0, d1, _n) > 0:
			at._avisar("_fx_laser", ["varre", null, olho, d0, d1])


## O feixe parado em cima de uma criatura também abre caminho por ela.
func _parado_em_cima(dt: float, a: Dictionary, olho: Vector3, dir: Vector3) -> void:
	var alvos := {}
	for z in at.get_tree().get_nodes_in_group("bonecos"):
		if not _pode(z, olho):
			continue
		var pe: Vector3 = z.global_position
		var c: Vector3 = z.centro()
		var pts := Geometry3D.get_closest_points_between_segments(olho, olho + dir * ALCANCE, pe + Vector3.UP * 0.15, c + Vector3.UP * (c.y - pe.y) * 0.7)
		if pts[0].distance_to(pts[1]) > 0.27:
			_em_cima.erase(z)
			continue
		_em_cima[z] = float(_em_cima.get(z, 0.0)) + dt
		if _em_cima[z] < PARADO:
			continue
		_em_cima.erase(z)
		# sem varrida, o corte sai quase deitado
		var n := _n if absf(_n.dot(dir)) < 0.1 and _t - float((_cortados.get(z, [-9.0]) as Array)[0]) > 0.6 else dir.cross(Vector3.UP).cross(dir).normalized()
		var antes := _n
		_n = n
		_golpear(a, alvos, z, pts[1], olho, dir, dir.rotated(n, 0.02))
		_n = antes
	_bater(alvos, olho)


## Corta "z" ao meio, deitado, de onde o jogador está (também é por onde os testes passam).
func _cortar_agora(z: Node3D) -> void:
	var olho := at.jogador.camera.global_position
	var c: Vector3 = z.centro()
	var d := olho.direction_to(c)
	_n = d.cross(Vector3.UP).cross(d).normalized()
	var alvos := {}
	_golpear(at.arma(), alvos, z, c, olho, d, d.rotated(_n, 0.02))
	_bater(alvos, olho)


func _pode(z: Variant, olho: Vector3) -> bool:
	if not EspeciaisArmas._vale(z) or (z is Zumbi and z.na_equipe()):
		return false
	if (z.centro() as Vector3).distance_to(olho) > ALCANCE:
		return false
	return not _cortados.has(z) or _t - float(_cortados[z][0]) >= ESPERA


## Onde o plano da varrida cruza o corpo (INF se passa por fora).
func _no_plano(z: Node3D, olho: Vector3) -> Vector3:
	var pe: Vector3 = z.global_position + Vector3.UP * 0.12
	var topo: Vector3 = z.centro() + Vector3.UP * (z.centro().y - z.global_position.y) * 0.72
	var a := (pe - olho).dot(_n)
	var b := (topo - olho).dot(_n)
	if a * b <= 0.0 and absf(a - b) > 0.25:
		return pe.lerp(topo, a / (a - b))
	# corte em pé (o plano corre ao longo do corpo) ou raspando na ponta
	var c: Vector3 = z.centro() + Vector3.UP * 0.15
	var d := (c - olho).dot(_n)
	if absf(_n.y) < 0.5 and absf(d) < 0.27:
		return c - _n * d
	return Vector3.INF


func _golpear(a: Dictionary, alvos: Dictionary, z: Node3D, p: Vector3, olho: Vector3, d0: Vector3, d1: Vector3) -> void:
	if not _livre(olho, p):
		return
	var vezes: int = _cortados[z][1] if _cortados.has(z) else 0
	_cortados[z] = [_t, vezes + 1]
	var rumo := (d1 - d0).normalized()
	if not (z is Zumbi and is_instance_valid(z.protetor)):  # a bolha do Curto segura o corte
		at._mostrar_a_todos("_fx_laser", ["corta", z, p, _n, rumo])
	var dano: float = at.especiais._dano(a, z) * (VOLTA if vezes > 0 else 1.0)
	var regiao := Atirador.regiao_de(z, z, p) if z is Zumbi else "tronco"
	var dir := olho.direction_to(p)
	if regiao.begins_with("perna") and absf(_n.y) > 0.4:
		# corte baixo leva as duas pernas
		Atirador._somar_alvo(alvos, z, "perna_e", dano * 0.5, p, dir)
		Atirador._somar_alvo(alvos, z, "perna_d", dano * 0.5, p, dir)
	else:
		Atirador._somar_alvo(alvos, z, regiao, dano, p, dir)


func _bater(alvos: Dictionary, olho: Vector3) -> void:
	if alvos.is_empty():
		return
	at._tocar("laser_corta", randf_range(0.92, 1.12), -3.0)
	at._trauma = minf(at._trauma + 0.06 * alvos.size(), 0.4)
	at.especiais._sangrar(alvos)
	at.especiais._bater(alvos, olho, 2.0, "fibra_laser")
