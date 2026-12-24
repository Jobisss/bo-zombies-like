extends Node3D
## Peças fixas do escritório. A Loja continua dona da tecla E e do aviso de proximidade.
const PECAS := {
	"impressora_salao": ["ordem", 0.78],
	"geladeira_copa": ["bebida", 1.2],
	"frigobar_copa": ["bebida", 0.55],
	"caixa_som_estudio": ["som", 0.48],
}
const META := 5
const PREMIO := 250
const PRAZO := 25.0
const CURA := 25
const RAIO := 4.5
const RECARGA := {"bebida": 60.0, "som": 35.0, "ordem": 75.0}
const NOMES := {"bebida": "Bebida", "som": "Som", "ordem": "Impressora"}
const DICAS := {"ordem": "HORA EXTRA", "bebida": "+ VIDA", "som": "PULSO"}

var alvos: Array[Dictionary] = []
var _loja: Node3D
var _jogador: Jogador
var _horda: Horda
var _atirador: Atirador
var _placar: Label
var _tempo := 0.0
var _abates := 0
var _resultado := 0.0
var _dica: Label3D
var _fase := 0.0


func ligar(loja: Node3D, hud: CanvasLayer) -> void:
	_loja = loja
	_jogador = loja.jogador
	_horda = loja.horda
	_atirador = loja.atirador
	var c: Construtor = loja.construtor
	var tem_ordem := false
	for i in c.pecas.size():
		var id: String = c.pecas[i]["id"]
		if not PECAS.has(id):
			continue
		var no: Node3D = c._nos[i]
		var centro := no.to_global(Vector3.UP * float(PECAS[id][1]) * float(c.pecas[i].get("sy", 1.0)))
		var topo := Catalogo.aabb(id, c._esc(c.pecas[i])).end.y
		alvos.append({"servico": PECAS[id][0], "no": no, "centro": centro, "topo": topo, "t": 0.0})
		tem_ordem = tem_ordem or id == "impressora_salao"
	set_process(not alvos.is_empty())
	if not alvos.is_empty():
		# Uma placa só, com teste de profundidade. A indicação de perto fica com a Loja.
		_dica = Label3D.new()
		_dica.font = loja._fonte
		_dica.font_size = 36
		_dica.outline_size = 12
		_dica.pixel_size = 0.0042
		_dica.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_dica.modulate = Color("#FFE58A")
		_dica.outline_modulate = Color("#211C2B")
		_dica.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dica.hide()
		add_child(_dica)
	if not tem_ordem:
		return
	_placar = Label.new()
	_placar.name = "HoraExtra"
	_placar.position = Vector2(28, 32)
	_placar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placar.add_theme_font_override("font", loja._fonte)
	_placar.add_theme_font_size_override("font_size", 18)
	_placar.add_theme_color_override("font_outline_color", Color("#211C2B"))
	_placar.add_theme_constant_override("outline_size", 7)
	_placar.hide()
	hud.add_child(_placar)
	_atirador.acertou.connect(_acertou)
	_horda.caiu.connect(_cancelar)


func desligar() -> void:
	set_process(false)
	if is_instance_valid(_placar):
		_placar.queue_free()


func ocultar_dica() -> void:
	if _dica:
		_dica.hide()


func procurar(olho: Vector3, frente: Vector3) -> Dictionary:
	var melhor := 0.62
	var alvo := {}
	var sugestao := {}
	var foco := 0.88
	for item in alvos:
		var d: Vector3 = item.centro - olho
		var dist2 := d.length_squared()
		if dist2 > 5.5 * 5.5:
			continue
		var mira := frente.dot(d.normalized())
		if dist2 > 2.25 * 2.25:
			if mira > foco and item.t <= 0.0:
				sugestao = item
				foco = mira
			continue
		if mira <= melhor:
			continue
		# Mira no próprio móvel. Não oferece uma caixa de som do outro lado da parede.
		var q := PhysicsRayQueryParameters3D.create(olho, item.centro, 1 | Interativos.CAMADA_PORTA, [_jogador.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and item.no.is_ancestor_of(hit.collider):
			melhor = mira
			alvo = item
	if alvo.is_empty() and not sugestao.is_empty():
		_dica.visible = true
		_dica.text = DICAS[sugestao.servico]
		_dica.global_position = sugestao.no.global_position + Vector3.UP * (sugestao.topo + 0.19 + 0.045 * sin(_fase))
	else:
		ocultar_dica()
	return alvo


func texto(item: Dictionary) -> Array:
	var tipo: String = item.servico
	if item.t > 0.0:
		return ["%s disponível em %d s" % [NOMES[tipo], ceili(item.t)], false]
	match tipo:
		"bebida":
			if _horda.vida_jogador >= _horda.vida_max:
				return ["Bebida gelada  •  Vida cheia", false]
			return ["E: beber  (+%d de vida)" % CURA, true]
		"som":
			return ["E: pulso sonoro  •  Atordoa em %s m" % str(RAIO).replace(".", ","), true]
		_:
			if _tempo > 0.0:
				return ["Ordem em andamento", false]
			return ["E: hora extra  •  %d abates em %d s por %d pts" % [META, PRAZO, PREMIO], true]


func usar(item: Dictionary) -> bool:
	if _jogador.travado or _horda.pausada or not texto(item)[1]:
		return false
	var tipo: String = item.servico
	var centro: Vector3 = item.centro
	match tipo:
		"bebida":
			var ganho := _horda.curar(CURA)
			if ganho <= 0.0:
				return false
			_atirador._tocar("cafe_encher", 1.4, -5.0)
			_loja.avisar("Bebida gelada  +%d de vida" % ceili(ganho))
			_atirador._poeira(centro + item.no.global_basis.z * 0.42, Vector3.UP, Color("#8FEADF"), 10)
		"som":
			var n := _pulso(item)
			if n == 0:
				_loja.avisar("Nenhuma criatura ao alcance")
				return false
			_atirador._tocar("carimbo_tum", 0.63, -2.0)
			_loja.avisar("Pulso sonoro  •  %d atingidos" % n if n > 1 else "Pulso sonoro  •  1 atingido")
			_anel(centro)
		"ordem":
			_abates = 0
			_tempo = PRAZO
			_resultado = 0.0
			_atirador._tocar("recarga_entra", 1.3, -5.0)
			_atirador._poeira(centro + item.no.global_basis.z * 0.55, Vector3.UP, Color("#FFF0CF"), 8)
			_atualizar_placar()
	item.t = RECARGA[tipo]
	var vivos: Node = get_tree().get_first_node_in_group("reacoes")
	if vivos:
		vivos.usar(item.no)  # a geladeira abre, a impressora cospe papel, a caixa de som pula
	return true


func _pulso(item: Dictionary) -> int:
	var n := 0
	var origem: Vector3 = item.centro
	var ignorar: Array[RID] = [_jogador.get_rid()]
	for filho in item.no.get_children():
		if filho is StaticBody3D:
			ignorar.append(filho.get_rid())
	for z in _horda.vivos:
		if not is_instance_valid(z) or z.centro().distance_squared_to(origem) > RAIO * RAIO:
			continue
		var q := PhysicsRayQueryParameters3D.create(origem, z.centro(), 1 | Interativos.CAMADA_PORTA, ignorar)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty() and z.pulso_sonoro(origem):
			n += 1
	return n


func _anel(centro: Vector3) -> void:
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.975
	toro.outer_radius = 1.0
	toro.rings = 40
	toro.ring_segments = 4
	aro.mesh = toro
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color("#AAFFF2")
	aro.material_override = mat
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aro)
	aro.global_position = centro
	aro.scale = Vector3.ONE * 0.32
	var tw := aro.create_tween()
	tw.tween_property(aro, "scale", Vector3.ONE * RAIO, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.28).set_delay(0.1)
	tw.tween_callback(aro.queue_free)


func _acertou(tipo: String, _dano: int) -> void:
	if _tempo <= 0.0 or tipo != "morte" or _horda.pausada:
		return
	_abates += 1
	if _abates >= META:
		_tempo = 0.0
		_loja.progressao.dar_pontos(PREMIO)
		_atirador._tocar("latencia_sim", 1.15, -4.0)
		_resultado = 2.5
	_atualizar_placar()


func _cancelar() -> void:
	_tempo = 0.0
	_resultado = 0.0
	_placar.hide()


func _atualizar_placar() -> void:
	_placar.show()
	if _tempo <= 0.0:
		_placar.text = "HORA EXTRA  +%d pts" % PREMIO if _abates >= META else "HORA EXTRA  •  Tempo esgotado"
		_placar.modulate = Color("#B4E88F") if _abates >= META else Color("#FF9EA7")
	elif _abates == 0:
		_placar.text = "HORA EXTRA  •  %d s a partir do primeiro abate" % PRAZO
		_placar.modulate = Color("#FFE58A")
	else:
		_placar.text = "HORA EXTRA  •  %d/%d  •  %d s" % [_abates, META, ceili(_tempo)]
		_placar.modulate = Color("#FF9EA7") if _tempo <= 5.0 else Color("#FFE58A")


func _process(delta: float) -> void:
	if _horda.pausada or _jogador.travado:
		return
	_fase += 3.2 * delta
	for item in alvos:
		if item.t > 0.0:
			item.t = maxf(0.0, item.t - delta)
	if _tempo > 0.0 and _abates > 0:
		var antes := ceili(_tempo)
		_tempo = maxf(0.0, _tempo - delta)
		if _tempo == 0.0:
			_resultado = 2.5
		if ceili(_tempo) != antes:
			_atualizar_placar()
	elif _resultado > 0.0:
		_resultado = maxf(0.0, _resultado - delta)
		if _resultado <= 0.0:
			_placar.hide()
