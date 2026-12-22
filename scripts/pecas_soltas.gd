class_name PecasSoltas
extends Node3D
## Pedaços que se soltam das criaturas (desmembramento): braço, perna ou cabeça voam na direção
## do golpe, quicam no chão, ficam um pouco e afundam. Sem física de verdade (barato na GT 710):
## cada peça é uma malha com velocidade, gravidade e um raio curto contra parede/chão.
## Pool fixo de LIMITE peças: a mais velha é reaproveitada.

const LIMITE := 16
const GRAVIDADE := 14.0
const VIDA := 6.0
const AFUNDAR := 1.0
const MASCARA_MAPA := 1

var _pecas: Array[Dictionary] = []
var _i := 0


func _ready() -> void:
	for k in LIMITE:
		var mi := MeshInstance3D.new()
		mi.name = "Peca%d" % k
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = Zumbi.shader()
		mi.material_override = mat
		add_child(mi)
		var corte := MeshInstance3D.new()
		corte.name = "Corte"
		corte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corte.hide()
		mi.add_child(corte)
		_pecas.append({"no": mi, "mat": mat, "vel": Vector3.ZERO, "giro": Vector3.ZERO, "t": -1.0, "parada": false})


## Solta a peça "malha" na posição/rotação "onde", jogada na direção "dir". "luz" é o material da
## criatura (copia a luz do lugar). Devolve o nó (os testes olham).
func soltar(malha: Mesh, onde: Transform3D, dir: Vector3, luz: ShaderMaterial, forca: float = 1.0) -> MeshInstance3D:
	var p := _pecas[_i]
	_i = (_i + 1) % LIMITE
	var mi: MeshInstance3D = p["no"]
	mi.mesh = malha
	mi.global_transform = onde
	(mi.get_node("Corte") as MeshInstance3D).hide()
	mi.visible = true
	var mat: ShaderMaterial = p["mat"]
	if luz:
		for k in ["luz_amb", "luz_cor", "luz_dir", "pele", "usa_pele"]:
			mat.set_shader_parameter(k, luz.get_shader_parameter(k))
	var plano := Vector3(dir.x, 0, dir.z)
	plano = plano.normalized() if plano.length() > 0.01 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	p["vel"] = plano * randf_range(2.2, 3.4) * forca + Vector3(0, randf_range(2.6, 3.8), 0) \
		+ Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
	p["giro"] = Vector3(randf_range(-9, 9), randf_range(-6, 6), randf_range(-9, 9))
	p["t"] = 0.0
	p["parada"] = false
	return mi


func ativas() -> int:
	var n := 0
	for p in _pecas:
		if p["t"] >= 0.0:
			n += 1
	return n


func _process(delta: float) -> void:
	var espaco := get_world_3d().direct_space_state
	for p in _pecas:
		if p["t"] < 0.0:
			continue
		var mi: MeshInstance3D = p["no"]
		p["t"] += delta
		var t: float = p["t"]
		if t > VIDA + AFUNDAR:
			p["t"] = -1.0
			mi.visible = false
			continue
		if t > VIDA:
			mi.global_position.y -= delta * 0.35  # afunda no chão
			continue
		if p["parada"]:
			continue
		var vel: Vector3 = p["vel"]
		vel.y -= GRAVIDADE * delta
		var de := mi.global_position
		var ate := de + vel * delta
		var q := PhysicsRayQueryParameters3D.create(de, ate + vel.normalized() * 0.08, MASCARA_MAPA)
		var r := espaco.intersect_ray(q)
		if not r.is_empty():
			var n: Vector3 = r["normal"]
			ate = r["position"] + n * 0.08
			vel = vel.bounce(n) * 0.35
			p["giro"] = (p["giro"] as Vector3) * 0.5
			if n.y > 0.6 and vel.length() < 1.2:
				p["parada"] = true
		mi.global_position = ate
		var g: Vector3 = p["giro"]
		if g.length() > 0.01:
			mi.global_basis = Basis(g.normalized(), g.length() * delta) * mi.global_basis
		p["vel"] = vel
