extends SceneTree
## Plantas de vaso (ModelosPlantas). godot --headless --path . -s tests/teste_plantas.gd

const IDS := ["samambaia", "samambaia_refinada", "costela_adao", "espada_sao_jorge", "lirio_paz"]
const MAX_TRIS := 1400  # por planta (GT 710)
const RAIO := 0.62  # a folha mais comprida não pode ir muito além da samambaia antiga
var _falhas := 0


func _confere(ok: bool, texto: String) -> void:
	print("ok    " if ok else "FALHOU ", texto)
	_falhas += 0 if ok else 1


func _initialize() -> void:
	Catalogo.luz_assada = true
	var base := Catalogo.aabb("samambaia_refinada")
	_confere(base.is_equal_approx(AABB(Vector3(-0.45, 0, -0.45), Vector3(0.9, 1.03, 0.9))), "caixa da samambaia igual à antiga: %s" % base)
	var paletas := {}
	for id in IDS:
		_confere(Catalogo.aabb(id).is_equal_approx(base), "%s ocupa o mesmo espaço" % id)
		_confere(Interativos.TIPOS.has(id), "%s balança com tiro e empurrão" % id)
		var no := Catalogo.criar_no(id, 0, true, Vector3.ONE, Color("#EDABC2"))
		var tris := 0
		var caixa := AABB()
		var raio := 0.0
		var normais_ok := true
		for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			tris += mi.mesh.get_faces().size() / 3
			# a folhagem balança no shader: tem material próprio, igual para todas as espécies
			var mat := mi.material_override
			paletas[Catalogo.material_paleta(mat) if mat.has_meta("paleta_cor") else mat] = true
			caixa = caixa.merge(mi.transform * mi.mesh.get_aabb())
			var arr := mi.mesh.surface_get_arrays(0)
			for n: Vector3 in arr[Mesh.ARRAY_NORMAL]:
				normais_ok = normais_ok and absf(n.length() - 1.0) < 0.02
			for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
				raio = maxf(raio, Vector2(v.x, v.z).length())
		_confere(tris <= MAX_TRIS, "%s: %d triângulos" % [id, tris])
		_confere(normais_ok, "%s: normais inteiras" % id)
		_confere(raio <= RAIO and caixa.position.y > -0.01 and caixa.end.y < 1.45, "%s: raio %.2f m, de %.2f a %.2f m" % [id, raio, caixa.position.y, caixa.end.y])
		_confere((no.get_child(0) as MeshInstance3D).material_override.get_meta("paleta_cor") == Color("#EDABC2"), "%s: o vaso pega a cor da peça" % id)
		no.free()
	_confere(paletas.size() == 2, "todas dividem um material para os vasos e um para as folhas (%d)" % paletas.size())
	print("FALHAS: ", _falhas)
	quit(_falhas)
