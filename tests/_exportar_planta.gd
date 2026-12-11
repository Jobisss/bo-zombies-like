extends SceneTree
## Exporta o mapa para a planta HTML (não é teste): cada peça com as caixas de colisão
## em coordenadas do mundo (cantos no chão XZ + faixa de altura).
## godot --headless --path . -s tests/_exportar_planta.gd -- <mapa> <saida.json>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.carregar(a[0])
	await process_frame
	await process_frame
	var c = main.construtor
	var saida := []
	for i in c.pecas.size():
		var p: Dictionary = c.pecas[i]
		var no: Node3D = c._nos[i] if i < c._nos.size() else null
		var caixas := []
		if no:
			for f in no.find_children("*", "CollisionShape3D", true, false):
				var cs := f as CollisionShape3D
				var t := cs.global_transform
				var aabb: AABB
				if cs.shape is BoxShape3D:
					var s: Vector3 = (cs.shape as BoxShape3D).size
					aabb = AABB(-s / 2, s)
				elif cs.shape is ConvexPolygonShape3D:
					var pts: PackedVector3Array = (cs.shape as ConvexPolygonShape3D).points
					aabb = AABB(pts[0], Vector3.ZERO)
					for q in pts: aabb = aabb.expand(q)
				elif cs.shape is CylinderShape3D:
					var cy := cs.shape as CylinderShape3D
					aabb = AABB(Vector3(-cy.radius, -cy.height / 2, -cy.radius), Vector3(cy.radius * 2, cy.height, cy.radius * 2))
				else:
					continue
				var cantos := []
				var ys := []
				for k in 8:
					var w: Vector3 = t * aabb.get_endpoint(k)
					ys.append(w.y)
				for k in [0, 1, 5, 4]:  # base: (0,0,0),(0,0,1),(1,0,1),(1,0,0)
					pass
				var b := [aabb.position, aabb.position + Vector3(aabb.size.x, 0, 0), aabb.position + Vector3(aabb.size.x, 0, aabb.size.z), aabb.position + Vector3(0, 0, aabb.size.z)]
				for q in b:
					var w: Vector3 = t * q
					cantos.append([snappedf(w.x, 0.01), snappedf(w.z, 0.01)])
				caixas.append({"c": cantos, "y0": snappedf(ys.min(), 0.01), "y1": snappedf(ys.max(), 0.01)})
		var info := {"id": p["id"], "x": snappedf(p["x"], 0.01), "y": snappedf(p["y"], 0.01), "z": snappedf(p["z"], 0.01), "giro": p.get("giro", 0.0), "rotulo": p.get("rotulo", ""), "preco": p.get("preco", 0), "cx": caixas}
		var d: Dictionary = Catalogo.pecas().get(p["id"], {})
		info["cat"] = d.get("cat", "")
		info["nome"] = d.get("nome", p["id"])
		if no:
			var ab := AABB()
			var tem := false
			for mi in no.find_children("*", "MeshInstance3D", true, false):
				var g := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
				ab = g if not tem else ab.merge(g)
				tem = true
			if tem:
				info["ab"] = [snappedf(ab.position.x, 0.01), snappedf(ab.position.y, 0.01), snappedf(ab.position.z, 0.01), snappedf(ab.end.x, 0.01), snappedf(ab.end.y, 0.01), snappedf(ab.end.z, 0.01)]
		for k in ["ab_tipo", "ab_w", "ab_h", "ab_off", "sx", "sy", "sz"]:
			if p.has(k): info[k] = p[k]
		saida.append(info)
	var f := FileAccess.open(a[1], FileAccess.WRITE)
	f.store_string(JSON.stringify(saida))
	print("PECAS ", saida.size())
	quit()
