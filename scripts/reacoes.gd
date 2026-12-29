class_name Reacoes
extends Node3D
## Objetos fixos que reagem ao jogador (tiro, facada, explosão e o E dos utilitários):
##   - luminária: estoura, fica pendurada soltando faísca e a luz DELA some do chão e das paredes
##     (LuzAssada.mudar_lampada); as pendentes balançam. A manutenção conserta todas na onda seguinte;
##   - vidro: trinca onde o tiro pegou e, com dano, estoura. Sobra a parte de baixo quebrada: tiro
##     passa por cima dela, e continua segurando quem anda;
##   - geladeira e frigobar abrem com a luz acesa; impressora cospe papel; cafeteira solta vapor; rack
##     pisca vermelho; carro dispara o alarme com os faróis; armário, caixa e sofá balançam.
## As plantas e as telas reagem no shader (Catalogo V_PLANTA, TelasVivas) com o global "abalo".
## Custo parado: zero (só caixas de colisão). Cada peça só sai do lote enquanto se mexe.
## No multiplayer cada PC vê as suas (é só visual; o vidro quebrado não muda o caminho das criaturas).

const LAMPADAS := {
	# caixa que leva o tiro, onde pendura (dobradiça) e quantos tiros aguenta
	"luz_quadrada": {"caixa": AABB(Vector3(-0.33, 2.7, -0.33), Vector3(0.66, 0.1, 0.66)), "tiros": 1, "cai": 24.0},
	"luz_redonda": {"caixa": AABB(Vector3(-0.12, 2.7, -0.12), Vector3(0.24, 0.1, 0.24)), "tiros": 1},
	"luz_galpao": {"caixa": AABB(Vector3(-0.27, -0.54, -0.27), Vector3(0.54, 0.38, 0.54)), "tiros": 2, "pendura": 2.8},
	"pendente_copa": {"caixa": AABB(Vector3(-0.22, 1.78, -0.22), Vector3(0.44, 0.32, 0.44)), "tiros": 2, "pendura": 2.8},
	"poste_luz_patio": {"caixa": AABB(Vector3(-0.32, 4.34, 0.5), Vector3(0.64, 0.34, 0.64)), "tiros": 1},
	"arandela_arena": {"caixa": AABB(Vector3(-0.31, 1.86, 0.0), Vector3(0.62, 0.4, 0.34)), "tiros": 1},
}
const TIPOS := {
	"painel_vidro": "vidro",
	"porta_vidro": "blindado",
	"geladeira_copa": "geladeira", "frigobar_copa": "geladeira",
	"maquina_cafe_copa": "cafe",
	"impressora_salao": "impressora",
	"rack_servidor_fileira": "rack", "gerador_noc": "rack", "gravador_rolo_estudio": "rack",
	"carro_hatch": "carro", "carro_hatch_escada": "carro", "carro_servico": "carro", "caminhonete_madeira": "carro", "empilhadeira_galpao": "carro",
	"caixa_som_estudio": "som",
	"armario_alto_salao": "lata", "arquivo_baixo_salao": "lata", "expositor_salao": "lata", "carrinho_salao": "lata",
	"estante_latas": "lata", "cacamba_patio": "lata", "armario_pia_copa": "lata", "bancada_pia_copa": "lata",
	"cadeira_plastico_copa": "lata", "banqueta_salao": "lata", "armario_nichos": "papelao",
	"caixas_palete_baixa": "papelao", "caixas_palete_media": "papelao", "caixas_palete_alta": "papelao",
	"caixas_palete_lona": "papelao", "caixote_madeira": "papelao", "paletes_pilha": "papelao",
	"maquina_lanche": "lata", "sofa_salao": "fofo", "banco_espera_retorno": "lata",
}
## Quanto balança cada tipo (radianos).
const BALANCO := {"lata": 0.035, "papelao": 0.05, "fofo": 0.03, "geladeira": 0.02, "impressora": 0.035, "som": 0.07,
	"cafe": 0.018, "carro": 0.012, "rack": 0.0}
const SONS := {"lata": "lata", "papelao": "papelao", "fofo": "papelao", "geladeira": "lata", "cafe": "lata", "carro": "lata",
	"rack": "faisca", "impressora": "lata", "som": "papelao"}
const COR_PO := {"papelao": Color("#D9A066"), "fofo": Color("#EADFF2")}
const TEMPO_BALANCO := 0.45
const VIDA_VIDRO := 85.0
const ALTURA_CACO := 0.8  # o vidro quebrado continua segurando quem anda até esta altura (m)
const MAX_TRINCAS := 24
const TEMPO_ABERTA := 4.0
const TEMPO_ALARME := 6.0
const ABALO_CAI := 1.1  # por segundo
const FAISCAS_POR := 9.0  # s que a lâmpada quebrada ainda solta faísca
const COR_APAGADA := Color("#3A3550")

var inter: Interativos
var construtor: Construtor
var luz: LuzAssada
var telas: Telas
var brilhos: Brilhos

var _todas: Array = []
var _por_no: Dictionary = {}
var _quebradas: Array = []
var _mexendo: Array = []  # balançando agora
var _pendulos: Array = []
var _alarmes: Array = []
var _mat_farol: ShaderMaterial
## Este fica com os faróis ligados o tempo todo (equipe de rua trabalhando no Pátio).
const CARRO_ACESO := "carro_servico"
var _abalo := Vector4(0, -100, 0, 0)
var _trincas: Array = []
var _mat_trinca: StandardMaterial3D
var _mat_caco: StandardMaterial3D
var _tocadores: Array[AudioStreamPlayer3D] = []
var _tocador_i := 0
var _sons: Dictionary = {}
var _part: Dictionary = {}
var _part_i: Dictionary = {}


func ligar(i: Interativos) -> void:
	add_to_group("reacoes")
	inter = i
	construtor = i.construtor
	var main := inter.get_parent()
	luz = main.get("luz_assada")
	telas = main.get("telas")
	brilhos = main.get("brilhos")
	for k in construtor._nos.size():
		var no := construtor._nos[k]
		if not is_instance_valid(no) or not no.visible:
			continue
		var id: String = construtor.pecas[k]["id"]
		if LAMPADAS.has(id):
			_nova_lampada(k, no, id)
		elif TIPOS.has(id):
			_nova_fixa(k, no, id)
	for k in 6:
		var s := AudioStreamPlayer3D.new()
		s.bus = Opcoes.EFEITOS
		s.unit_size = 4.0
		s.max_distance = 32.0
		s.attenuation_filter_cutoff_hz = 20500.0
		add_child(s)
		_tocadores.append(s)
	_montar_particulas()
	_ligar_ondas.call_deferred(main)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("abalo", Vector4(0, -100, 0, 0))
	if telas:
		telas.vivas.clear()
	for r in _quebradas:
		if is_instance_valid(r["no"]):
			(r["no"] as Node3D).remove_meta("luz_apagada")
	if luz:
		luz._apagadas.clear()


func _ligar_ondas(main: Node) -> void:
	var h: Variant = main.get("horda")
	if h is Horda:
		(h as Horda).onda_mudou.connect(func(_n: int) -> void: consertar())


func _nova(k: int, no: Node3D, id: String, tipo: String) -> Dictionary:
	var caixa := Catalogo.aabb(id, construtor._esc(construtor.pecas[k]))
	var r := {"i": k, "no": no, "id": id, "tipo": tipo, "centro": no.global_transform * caixa.get_center(),
		"caixa": caixa, "base": no.transform, "dano": 0.0, "quando": -1000}
	_todas.append(r)
	_por_no[no.get_instance_id()] = r
	if id == CARRO_ACESO:
		_montar_farois(r)
	return r


func _nova_lampada(k: int, no: Node3D, id: String) -> void:
	var r := _nova(k, no, id, "lampada")
	var def: Dictionary = LAMPADAS[id]
	var cx: AABB = def["caixa"]
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Interativos.CAMADA_OBJETO
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = cx.size
	forma.shape = box
	forma.position = cx.get_center()
	corpo.add_child(forma)
	add_child(corpo)
	corpo.global_transform = no.global_transform
	r["centro"] = no.global_transform * cx.get_center()
	_marcar(corpo, r)


func _nova_fixa(k: int, no: Node3D, id: String) -> void:
	var tipo: String = TIPOS[id]
	for f in no.get_children():
		if f is StaticBody3D:
			_marcar(f, _por_no.get(no.get_instance_id(), {}) if _por_no.has(no.get_instance_id()) else _nova(k, no, id, tipo))


func _marcar(corpo: Node, r: Dictionary) -> void:
	corpo.set_meta("interativo", self)
	corpo.set_meta("reacao", r)


# ------------------------------------------------------------------ o que chega de fora
## Tiro ou facada (mesma chamada de Interativos.levar_tiro).
func levar_tiro(col: Object, ponto: Vector3, dir: Vector3, dano: float) -> bool:
	var r: Dictionary = col.get_meta("reacao")
	r["dano"] += dano
	abalar(ponto, 0.7)
	# a escopeta acerta vários chumbos no mesmo quadro: o som e o tranco são um só
	var agora := Time.get_ticks_msec()
	var novo: bool = agora - int(r["quando"]) > 70
	if novo:
		r["quando"] = agora
	match String(r["tipo"]):
		"lampada":
			if novo:
				_tiro_na_lampada(r, dir)
		"vidro":
			if not r.get("quebrado", false):
				if r["dano"] >= VIDA_VIDRO:
					quebrar_vidro(r, dir)
				else:
					_trincar(r, ponto, dir)
			elif novo:
				_soltar("caco", ponto, 5)
		"blindado":
			_trincar(r, ponto, dir)
		_:
			_furo(ponto, dir)
			if novo:
				reagir(r, ponto, dir)
	return false


func explosao(ponto: Vector3, raio: float) -> void:
	abalar(ponto, 1.0)
	for r in _todas:
		var cx: AABB = r["caixa"]
		var inv: Transform3D = (r["no"] as Node3D).global_transform.affine_inverse()
		var local := inv * ponto
		var d := local.distance_to(local.clamp(cx.position, cx.end))
		if r["tipo"] == "lampada":
			d = ponto.distance_to(r["centro"])
		if d > raio:
			continue
		var dir: Vector3 = ((r["centro"] as Vector3) - ponto).normalized()
		match String(r["tipo"]):
			"lampada":
				if d < raio * 0.8:
					quebrar_lampada(r)
				else:
					_empurrar_pendulo(r, dir, 1.0)
			"vidro":
				quebrar_vidro(r, dir)
			"blindado":
				pass
			_:
				reagir(r, r["centro"], dir)


## O jogador usou a peça com o E (utilitarios.gd).
func usar(no: Node3D) -> void:
	var r: Dictionary = _por_no.get(no.get_instance_id(), {})
	if not r.is_empty():
		reagir(r, r["centro"], -no.global_basis.z, true)


## Tranco no mapa: as folhas tremem e os LEDs perto ficam vermelhos (shader).
func abalar(ponto: Vector3, forca: float) -> void:
	if forca >= _abalo.w or Vector3(_abalo.x, _abalo.y, _abalo.z).distance_to(ponto) < 2.0:
		_abalo = Vector4(ponto.x, ponto.y, ponto.z, maxf(forca, _abalo.w))


# ------------------------------------------------------------------ reações
func reagir(r: Dictionary, ponto: Vector3, dir: Vector3, com_e := false) -> void:
	var tipo: String = r["tipo"]
	if r.get("fatiado", false):
		return
	if not com_e:
		tocar(SONS.get(tipo, "lata"), ponto, randf_range(0.9, 1.12))
	_balancar(r, dir)
	if COR_PO.has(tipo):
		_soltar("po", ponto, 8, COR_PO[tipo])
	match tipo:
		"geladeira":
			_abrir_geladeira(r)
		"impressora":
			var no: Node3D = r["no"]
			_soltar("papel", no.to_global(Vector3(-0.1, 0.75, 0.42)), 7, Color("#FBF6EA"), no.global_basis.z + Vector3.UP * 1.1)
			tocar("impressora", r["centro"])
		"cafe":
			var no: Node3D = r["no"]
			# sobe do copo, na frente do nicho, e abre quando passa da máquina
			_soltar("vapor", no.to_global(Vector3(0, 1.09, 0.39)), 15, Color.WHITE, no.global_basis.z * 0.16 + Vector3.UP)
			tocar("vapor", r["centro"])
		"rack":
			_soltar("faisca", ponto, 12)
			_clarao("rack%d" % int(r["i"]), ponto - dir * 0.25, Color("#FF6A6A"), 2.6, 1.4, 0.5)
		"carro":
			_alarme(r)


## Sacode a peça em volta do pé dela e devolve para o lugar.
func _balancar(r: Dictionary, dir: Vector3) -> void:
	var forca: float = BALANCO.get(r["tipo"], 0.0)
	if forca <= 0.0:
		return
	_soltar_peca(r)
	var plano := Vector3(dir.x, 0, dir.z)
	r["eixo"] = Vector3.UP.cross(plano).normalized() if plano.length() > 0.05 else Vector3.RIGHT
	r["t"] = 0.0
	r["forca"] = forca
	if not _mexendo.has(r):
		_mexendo.append(r)


## Tira a peça do lote (ou do lote dos parados) para ela poder se mexer.
func _soltar_peca(r: Dictionary) -> void:
	construtor.soltar_malhas(r["no"])
	inter._refazer[r["i"]] = true
	inter._juntar_parado(r, false)


## Parou: volta a ser desenhada junto com as outras paradas.
func _assentar(r: Dictionary) -> void:
	if _mexendo.has(r) or _pendulos.has(r) or r.get("aberta", 0.0) > 0.0:
		return
	inter._juntar_parado(r, true)


# --- geladeira
func _abrir_geladeira(r: Dictionary) -> void:
	var no: Node3D = r["no"]
	if not r.has("portas"):
		# cada porta ganha a dobradiça dela, do lado oposto ao puxador
		_soltar_peca(r)
		r["portas"] = []
		var cx: AABB = Catalogo.aabb(r["id"])
		for meta in ["porta_baixo", "porta_cima"]:
			var piv := Node3D.new()
			piv.position = Vector3(cx.position.x, 0, 0.22 if r["id"] == "frigobar_copa" else 0.29)
			no.add_child(piv)
			for f in no.get_children():
				if f is MeshInstance3D and f.has_meta(meta):
					var t := (f as MeshInstance3D).transform
					no.remove_child(f)
					piv.add_child(f)
					(f as MeshInstance3D).transform = Transform3D(t.basis, t.origin - piv.position)
			if piv.get_child_count() == 0:
				piv.free()
			else:
				(r["portas"] as Array).append(piv)
	var ja: bool = r.get("aberta", 0.0) > 0.0
	r["aberta"] = TEMPO_ABERTA
	if ja:
		return
	_soltar_peca(r)
	tocar("geladeira_abre", r["centro"])
	# a névoa fria escorre do congelador e da beira de baixo para o chão
	var topo: float = (r["caixa"] as AABB).size.y
	for y in ([topo * 0.73, topo * 0.07] if r["id"] == "geladeira_copa" else [topo * 0.08]):
		_soltar("frio", no.to_global(Vector3(0.05, y, 0.26)), 4 if y > 0.5 else 7, Color("#DDF4FF"), no.global_basis.z)
	for k in (r["portas"] as Array).size():
		var tw := create_tween()
		tw.tween_interval(k * 0.09)
		tw.tween_property(r["portas"][k], "rotation:y", deg_to_rad(-112.0 + k * 22.0), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if telas:
		telas.vivas["gel%d" % int(r["i"])] = {"pos": no.to_global(Vector3(0, float((r["caixa"] as AABB).get_center().y), 0.75)),
			"cor": Color("#C9F1FF"), "alcance": 3.6, "energia": 1.25}


func _fechar_geladeira(r: Dictionary) -> void:
	var portas: Array = r["portas"]
	var tw := create_tween().set_parallel(true)
	for piv in portas:
		tw.tween_property(piv, "rotation:y", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if r.get("aberta", 0.0) > 0.0:
			return  # abriu de novo enquanto fechava
		tocar("geladeira_fecha", r["centro"])
		if telas:
			telas.vivas.erase("gel%d" % int(r["i"]))
		_assentar(r))


# --- carro
func _alarme(r: Dictionary) -> void:
	r["alarme"] = TEMPO_ALARME
	if _alarmes.has(r):
		return
	_alarmes.append(r)
	r["bipe"] = 0.0
	if not r.has("farois"):
		_montar_farois(r)


## Onde ficam os faróis e as lanternas de cada carro: [x, altura, frente, trás, meia largura, meia altura].
const FAROIS := {
	"carro_hatch": [0.53, 0.64, 1.91, -1.91, 0.15, 0.07], "carro_hatch_escada": [0.53, 0.64, 1.91, -1.91, 0.15, 0.07],
	"carro_servico": [0.53, 0.64, 1.91, -1.91, 0.15, 0.07], "caminhonete_madeira": [0.58, 0.8, 2.67, -2.7, 0.1, 0.1]}


## A luz dos faróis numa malha só (shader dos Brilhos, soma por cima): o vidro acende, um halo em volta,
## o facho que abre para a frente e a poça de luz no chão. Atrás, as lanternas vermelhas.
func _montar_farois(r: Dictionary) -> void:
	var f: Array = FAROIS.get(r["id"], [])
	if f.is_empty():
		var cx: AABB = Catalogo.aabb(r["id"])
		f = [0.45, 0.8, cx.end.z + 0.02, cx.position.z - 0.02, 0.1, 0.07]
	var quente := Color("#FFE6A6")
	var vermelho := Color("#FF4038")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		var p := Vector3(float(f[0]) * s, f[1], f[2])
		var t := Vector3(float(f[0]) * s * 1.1, f[1], f[3])
		_luz_vidro(st, p, f[4], f[5], 1.0, Color("#FFF3CF"), 0.95)
		_luz_halo(st, p + Vector3(0, 0, 0.05), 0.95, quente, 1.7)
		_luz_halo(st, p + Vector3(0, 0, 0.06), 0.26, Color.WHITE, 1.6)
		_luz_vidro(st, t, f[4], f[5], -1.0, vermelho, 0.8)
		_luz_halo(st, t - Vector3(0, 0, 0.05), 0.5, vermelho, 1.1)
		# facho: cone de 8 lados, caindo um pouco e abrindo para fora
		var d := Vector3(0.05 * s, -0.1, 1.0).normalized()
		var t1 := d.cross(Vector3.UP).normalized()
		var t2 := t1.cross(d)
		for k in 8:
			var a := [k * TAU / 8.0, (k + 1) * TAU / 8.0]
			var dirs := [t1 * cos(a[0]) + t2 * sin(a[0]), t1 * cos(a[1]) + t2 * sin(a[1])]
			for v in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var raio := Vector3(dirs[v[0]])
				_luz_ponto(st, p + d * (3.8 * v[1]) + raio * lerpf(float(f[5]), 0.72, v[1]), raio, quente, 0.26 * (1 - v[1]), Vector2.ZERO, 0.0)
		# poça no chão, comprida para a frente
		_luz_poca(st, Vector3(p.x + 0.12 * s, 0.075, float(f[2]) + 2.7), Vector2(1.15, 2.5), quente, 0.42)
	_luz_poca(st, Vector3(0, 0.075, float(f[3]) - 0.5), Vector2(1.3, 0.8), vermelho, 0.3)
	var mi := MeshInstance3D.new()
	var am := st.commit()
	am.custom_aabb = am.get_aabb().grow(0.8)  # o halo abre no shader
	mi.mesh = am
	if _mat_farol == null:
		_mat_farol = ShaderMaterial.new()
		_mat_farol.shader = Shader.new()
		_mat_farol.shader.code = Brilhos.codigo()
	mi.material_override = _mat_farol
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = (r["no"] as Node3D).global_transform
	r["farois"] = mi


static func _luz_ponto(st: SurfaceTool, p: Vector3, n: Vector3, cor: Color, a: float, uv: Vector2, modo: float, tam := 0.0) -> void:
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom(0, Color(0, 0, 0, 0))
	st.set_color(Color(cor.r, cor.g, cor.b, a))
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(Vector2(modo, tam))
	st.add_vertex(p)


const CANTOS := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]


static func _luz_vidro(st: SurfaceTool, c: Vector3, l: float, h: float, lado: float, cor: Color, a: float) -> void:
	for q: Vector2 in CANTOS:
		_luz_ponto(st, c + Vector3(q.x * l, q.y * h, 0.012 * lado), Vector3(0, 0, lado), cor, a, q, 0.0)


static func _luz_halo(st: SurfaceTool, c: Vector3, tam: float, cor: Color, a: float) -> void:
	for q: Vector2 in CANTOS:
		_luz_ponto(st, c, Vector3.BACK, cor, a, q, 1.0, tam)


static func _luz_poca(st: SurfaceTool, c: Vector3, meio: Vector2, cor: Color, a: float) -> void:
	for q: Vector2 in CANTOS:
		_luz_ponto(st, c + Vector3(q.x * meio.x, 0, q.y * meio.y), Vector3.UP, cor, a, q, 3.0)


func _passo_alarme(r: Dictionary, delta: float) -> void:
	r["alarme"] -= delta
	r["bipe"] -= delta
	var no: Node3D = r["no"]
	var aceso: bool = fmod(float(r["alarme"]), 0.45) > 0.2 and r["alarme"] > 0.0
	(r["farois"] as MeshInstance3D).visible = aceso
	var chave := "farol%d" % int(r["i"])
	if telas:
		if aceso:
			var cx: AABB = Catalogo.aabb(r["id"])
			telas.vivas[chave] = {"pos": no.to_global(Vector3(0, 0.8, cx.end.z + 0.7)), "cor": Color("#FFE9A8"), "alcance": 5.5, "energia": 1.25}
			telas.vivas[chave + "t"] = {"pos": no.to_global(Vector3(0, 0.8, cx.position.z - 0.5)), "cor": Color("#FF5147"), "alcance": 3.2, "energia": 1.1}
		else:
			telas.vivas.erase(chave)
			telas.vivas.erase(chave + "t")
	if r["bipe"] <= 0.0 and r["alarme"] > 0.4:
		r["bipe"] = 0.9
		tocar("alarme", r["centro"])
	if r["alarme"] <= 0.0:
		(r["farois"] as MeshInstance3D).visible = r["id"] == CARRO_ACESO
		_alarmes.erase(r)


# ------------------------------------------------------------------ vaso de planta
## O próprio vaso é cortado em 8 cacos que caem em volta, sobra um montinho de terra e a planta tomba.
## Fica assim até sair do jogo. No fim os cacos viram uma malha só (1 desenho por vaso quebrado).
func quebrar_vaso(no: Node3D, dir: Vector3) -> void:
	var vaso: MeshInstance3D = null
	var folhas: Array = []
	for f in no.find_children("*", "MeshInstance3D", true, false):
		if f.has_meta("vaso"):
			vaso = f
		else:
			folhas.append(f)
	if vaso == null:
		return
	var pe := no.global_position
	var espaco := get_world_3d().direct_space_state
	var bate := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(pe + Vector3.UP * 0.4, pe + Vector3.DOWN * 6.0, 1))
	var chao: float = float(bate["position"].y) if not bate.is_empty() else pe.y
	var plano := Vector3(dir.x, 0, dir.z)
	plano = plano.normalized() if plano.length() > 0.05 else Vector3.RIGHT
	var giro := no.global_basis.get_euler().y
	tocar("vaso_quebra", pe, randf_range(0.92, 1.1))
	_soltar("po", pe + Vector3.UP * 0.25, 14, Color("#7A4A3C"))
	_soltar("caco", pe + Vector3.UP * 0.25, 10)
	# cacos
	var pecas := _cortar(vaso)
	var nos: Array = []
	var tw := create_tween().set_parallel()
	for k in pecas.size():
		var mi := MeshInstance3D.new()
		mi.mesh = pecas[k]["malha"]
		mi.material_override = vaso.material_override
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var base := Basis(Vector3.UP, giro)
		var de := Transform3D(base, vaso.global_transform * (pecas[k]["centro"] as Vector3))
		var fora: Vector3 = base * (pecas[k]["fora"] as Vector3)
		var longe := randf_range(0.26, 0.5)
		var ate := Vector3(pe.x, chao, pe.z) + fora * longe + plano * randf_range(0.05, 0.3)
		# deita com a parte de fora para cima (ou para baixo), num ângulo qualquer
		var eixo := Vector3.UP.cross(fora).normalized()
		var deitado := Basis(Vector3.UP, randf_range(-0.7, 0.7)) * Basis(eixo, (-1.0 if k % 3 == 0 else 1.0) * randf_range(1.35, 1.65)) * base
		ate.y += 0.045
		mi.global_transform = de
		nos.append(mi)
		var q0 := de.basis.get_rotation_quaternion()
		var q1 := deitado.get_rotation_quaternion()
		tw.tween_method(func(u: float) -> void:
			mi.global_transform = Transform3D(Basis(q0.slerp(q1, minf(u * 1.15, 1.0))), de.origin.lerp(ate, u) + Vector3.UP * 0.5 * u * (1.0 - u)), 0.0, 1.0, randf_range(0.32, 0.46))
	vaso.visible = false
	# terra
	var terra := MeshInstance3D.new()
	terra.mesh = _montinho()
	terra.material_override = Catalogo.material_atlas("patio", Color("#8C7078"))
	terra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terra)
	terra.global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(pe.x, chao, pe.z) + plano * 0.06)
	terra.scale = Vector3.ONE * 0.2
	tw.tween_property(terra, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT)
	# a planta cai e tomba para o lado do tiro
	var de_no := no.global_transform
	var tomba := Basis(Vector3.UP.cross(plano).normalized(), randf_range(0.75, 1.05)) * Basis(Vector3.UP, giro)
	var fim := Transform3D(tomba, Vector3(pe.x, chao + 0.06, pe.z) + plano * 0.05 - tomba * Vector3(0, 0.33, 0))
	tw.tween_method(func(u: float) -> void: no.global_transform = de_no.interpolate_with(fim, u), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void: _juntar_cacos(nos))


## Junta os cacos parados numa malha só.
func _juntar_cacos(nos: Array) -> void:
	var st := SurfaceTool.new()
	for mi: MeshInstance3D in nos:
		st.append_from(mi.mesh, 0, global_transform.affine_inverse() * mi.global_transform)
	var tudo := MeshInstance3D.new()
	tudo.mesh = st.commit()
	tudo.material_override = (nos[0] as MeshInstance3D).material_override
	tudo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tudo)
	for mi: MeshInstance3D in nos:
		mi.queue_free()


## Corta a malha do vaso em 4 fatias x 2 alturas; leva junto a cor da luz assada. [{malha, centro, fora}]
static func _cortar(vaso: MeshInstance3D) -> Array:
	var arr := vaso.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
	var cx := vaso.mesh.get_aabb()
	var grupos: Array = []
	for k in 8:
		grupos.append([])
	for t in range(0, ind.size(), 3):
		var m := (vs[ind[t]] + vs[ind[t + 1]] + vs[ind[t + 2]]) / 3.0
		var fatia := int(fposmod(atan2(m.z, m.x) + (0.5 if m.y > cx.get_center().y else 0.0), TAU) / TAU * 4.0) % 4
		grupos[fatia + (4 if m.y > cx.get_center().y else 0)].append(t)
	var pecas: Array = []
	for g: Array in grupos:
		if g.is_empty():
			continue
		var meio := Vector3.ZERO
		for t: int in g:
			meio += (vs[ind[t]] + vs[ind[t + 1]] + vs[ind[t + 2]]) / 3.0
		meio /= g.size()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t: int in g:
			for k in 3:
				var i := ind[t + k]
				if arr[Mesh.ARRAY_COLOR] != null:
					st.set_color(arr[Mesh.ARRAY_COLOR][i])
				st.set_normal(arr[Mesh.ARRAY_NORMAL][i])
				st.set_uv(arr[Mesh.ARRAY_TEX_UV][i])
				if arr[Mesh.ARRAY_TEX_UV2] != null:
					st.set_uv2(arr[Mesh.ARRAY_TEX_UV2][i])
				st.add_vertex(vs[i] - meio)
		var fora := Vector3(meio.x, 0, meio.z)
		pecas.append({"malha": st.commit(), "centro": meio, "fora": fora.normalized() if fora.length() > 0.01 else Vector3.RIGHT})
	return pecas


## Montinho de terra espalhada (atlas do Pátio).
static func _montinho() -> ArrayMesh:
	const E := preload("res://scripts/modelos_estacionamento.gd")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.46, 0.42, 0.48))  # sem luz assada: um meio-tom de sala acesa
	E.M._torno(st, Transform3D(Basis().scaled(Vector3(1.15, 1, 0.9)), Vector3.ZERO), [[0.3, 0.0, 0.0], [0.22, 0.045, 0.4], [0.1, 0.1, 0.8], [0.0, 0.115, 1.0]], E.R_TERRA, 10)
	for k in 6:
		var a := k * 1.05 + 0.3
		E.M._torno(st, Transform3D(Basis(), Vector3(cos(a) * (0.36 + 0.05 * (k % 3)), 0.0, sin(a) * 0.36)), E.M._bola(0.035, 0.6), E.R_TERRA, 5)
	return st.commit()


# ------------------------------------------------------------------ vidro
func _trincar(r: Dictionary, ponto: Vector3, dir: Vector3) -> void:
	tocar("vidro_trinca", ponto, randf_range(0.9, 1.15))
	_soltar("caco", ponto - dir * 0.05, 4)
	if _mat_trinca == null:
		_mat_trinca = StandardMaterial3D.new()
		_mat_trinca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_trinca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_trinca.albedo_texture = Catalogo.imagem(Catalogo.PASTA_TEXTURAS_PECAS, "vidro_trinca")
		_mat_trinca.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_trinca.render_priority = 1  # por cima do vidro
	var mi: MeshInstance3D
	if _trincas.size() >= MAX_TRINCAS:
		mi = _trincas.pop_front()["mi"]
	else:
		mi = MeshInstance3D.new()
		mi.mesh = QuadMesh.new()
		mi.material_override = _mat_trinca
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var no: Node3D = r["no"]
	var n := no.global_basis.z.normalized()
	var lado := -signf(dir.dot(n))
	(mi.mesh as QuadMesh).size = Vector2.ONE * randf_range(0.75, 1.1)
	# presa no plano do vidro (a caixa de colisão é mais grossa que ele)
	var local := no.global_transform.affine_inverse() * ponto
	local.z = 0.026 * (lado if lado != 0.0 else 1.0)
	mi.global_transform = Transform3D(no.global_basis.orthonormalized().rotated(n, randf() * TAU), no.global_transform * local)
	_trincas.append({"mi": mi, "r": r})


func quebrar_vidro(r: Dictionary, dir: Vector3) -> void:
	if r.get("quebrado", false):
		return
	r["quebrado"] = true
	var no: Node3D = r["no"]
	for k in range(_trincas.size() - 1, -1, -1):
		if _trincas[k]["r"] == r:
			(_trincas[k]["mi"] as Node).queue_free()
			_trincas.remove_at(k)
	_soltar_peca(r)
	if _mat_caco == null:
		_mat_caco = StandardMaterial3D.new()
		_mat_caco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_caco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_caco.albedo_color = Color(0.72, 0.92, 1.0, 0.62)
		_mat_caco.cull_mode = BaseMaterial3D.CULL_DISABLED
	for f in no.get_children():
		if f is MeshInstance3D and LuzAssada._transparente((f as MeshInstance3D).material_override):
			(f as MeshInstance3D).visible = false
	_assentar(r)
	var cx: AABB = r["caixa"]
	var meia := cx.size.x * 0.5 - 0.08
	var mi := MeshInstance3D.new()
	mi.mesh = _malha_cacos(meia, cx.end.y - 0.08, int(r["i"]))
	mi.material_override = _mat_caco
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = no.global_transform
	r["cacos"] = mi
	# a colisão baixa: o tiro passa por cima, quem anda ainda esbarra na mureta de caco
	for corpo in no.get_children():
		if corpo is StaticBody3D:
			for forma in corpo.get_children():
				if forma is CollisionShape3D and (forma as CollisionShape3D).shape is BoxShape3D:
					var box := BoxShape3D.new()
					box.size = Vector3(cx.size.x, ALTURA_CACO, cx.size.z)
					(forma as CollisionShape3D).set_deferred("shape", box)
					(forma as CollisionShape3D).set_deferred("position", Vector3(cx.get_center().x, ALTURA_CACO * 0.5, cx.get_center().z))
	tocar("vidro_quebra", r["centro"], randf_range(0.93, 1.07))
	var p := _soltar("caco_grande", r["centro"], 30, Color("#CFF3FF"), dir)
	if p:
		p.emission_box_extents = Vector3(meia, cx.size.y * 0.42, 0.03)
		p.global_basis = no.global_basis.orthonormalized()
		p.direction = p.global_basis.inverse() * (dir + Vector3.UP * 0.2)


## Dentes de vidro presos na moldura e cacos no chão (uma malha).
static func _malha_cacos(meia: float, topo: float, semente: int) -> ArrayMesh:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var x := -meia
	var h := sorte.randf_range(0.5, 0.75)
	while x < meia - 0.01:
		var x2 := minf(x + sorte.randf_range(0.12, 0.3), meia)
		var h2 := sorte.randf_range(0.16, 0.72) if x2 < meia else sorte.randf_range(0.5, 0.8)
		for v: Vector2 in [Vector2(x, 0.08), Vector2(x2, 0.08), Vector2(x2, h2), Vector2(x, 0.08), Vector2(x2, h2), Vector2(x, h)]:
			st.add_vertex(Vector3(v.x, v.y, 0))
		x = x2
		h = h2
	# dentes pendurados em cima e dos lados
	for k in 6:
		var cx := sorte.randf_range(-meia, meia)
		var l := sorte.randf_range(0.08, 0.2)
		for v: Vector2 in [Vector2(cx - l, topo), Vector2(cx + l, topo), Vector2(cx + sorte.randf_range(-l, l), topo - sorte.randf_range(0.15, 0.5))]:
			st.add_vertex(Vector3(clampf(v.x, -meia, meia), v.y, 0))
	for s in [-1.0, 1.0]:
		for k in 3:
			var y := sorte.randf_range(0.9, topo - 0.2)
			for v: Vector2 in [Vector2(meia, y - 0.18), Vector2(meia, y + 0.18), Vector2(meia - sorte.randf_range(0.1, 0.28), y)]:
				st.add_vertex(Vector3(v.x * s, v.y, 0))
	st.set_normal(Vector3.UP)
	for k in 18:
		var c := Vector3(sorte.randf_range(-meia, meia), 0.066 + k * 0.0004, sorte.randfn(0.0, 0.45))
		var a := sorte.randf() * TAU
		for j in 3:
			st.add_vertex(c + Vector3(cos(a + j * 2.1), 0, sin(a + j * 2.1)) * sorte.randf_range(0.04, 0.13))
	return st.commit()


# ------------------------------------------------------------------ lâmpadas
func _tiro_na_lampada(r: Dictionary, dir: Vector3) -> void:
	r["tiros"] = int(r.get("tiros", 0)) + 1
	_empurrar_pendulo(r, dir, 2.4)
	if r.get("quebrada", false):
		tocar("lata", r["centro"], 1.5)
	elif r["tiros"] >= int(LAMPADAS[r["id"]]["tiros"]):
		quebrar_lampada(r)
	else:
		tocar("lata", r["centro"], 1.35)


func quebrar_lampada(r: Dictionary) -> void:
	if r.get("quebrada", false):
		return
	r["quebrada"] = true
	r["tiros"] = 99
	r["faisca"] = randf_range(0.6, 1.4)
	r["idade"] = 0.0
	_quebradas.append(r)
	var no: Node3D = r["no"]
	_soltar_peca(r)
	r["escuras"] = []
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("tela"):
			continue
		# a parte acesa dá lugar a uma cópia apagada
		var velha := (mi as MeshInstance3D).duplicate() as MeshInstance3D
		velha.remove_meta("tela")
		velha.material_override = Catalogo.material(COR_APAGADA)
		mi.get_parent().add_child(velha)
		(mi as MeshInstance3D).visible = false
		(r["escuras"] as Array).append([mi, velha])
	no.set_meta("luz_apagada", true)
	if luz and Catalogo.luz_assada:
		luz.mudar_lampada(no)
	if brilhos:
		brilhos.lampadas_mudaram()
	tocar("lampada_quebra", r["centro"], randf_range(0.92, 1.1))
	_soltar("caco", r["centro"], 12)
	_soltar("faisca", r["centro"], 14)
	_clarao("lamp%d" % int(r["i"]), (r["centro"] as Vector3) + Vector3.DOWN * 0.4, Color("#FFE3A0"), 5.0, 2.2, 0.16)
	var cai: float = LAMPADAS[r["id"]].get("cai", 0.0)
	if cai > 0.0:
		# solta de um lado e fica pendurada pela borda
		var tw := create_tween()
		tw.tween_method(_inclinar.bind(r), 0.0, deg_to_rad(cai), 0.75).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: _assentar(r))
	else:
		_assentar(r)


func _inclinar(ang: float, r: Dictionary) -> void:
	if is_instance_valid(r["no"]):
		_girar(r, Vector3(-0.33, 2.8, 0), Vector3.BACK, -ang)


## Gira a peça em volta de um ponto dela.
static func _girar(r: Dictionary, pivo: Vector3, eixo: Vector3, ang: float) -> void:
	(r["no"] as Node3D).transform = (r["base"] as Transform3D) * Transform3D(Basis.IDENTITY, pivo) \
		* Transform3D(Basis(eixo, ang), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivo)


## Onda nova: a manutenção troca as lâmpadas quebradas e os móveis fatiados pelo laser.
func consertar() -> void:
	inter.corte.consertar()
	if _quebradas.is_empty():
		return
	for r in _quebradas:
		var no: Node3D = r["no"]
		if not is_instance_valid(no):
			continue
		_soltar_peca(r)
		no.transform = r["base"]
		for par in r["escuras"]:
			(par[0] as MeshInstance3D).visible = true
			(par[1] as Node).get_parent().remove_child(par[1])
			(par[1] as Node).queue_free()
		r["quebrada"] = false
		r["tiros"] = 0
		no.remove_meta("luz_apagada")
		if luz and Catalogo.luz_assada:
			luz.mudar_lampada(no)
		_assentar(r)
	_quebradas.clear()
	if brilhos:
		brilhos.lampadas_mudaram()


func _empurrar_pendulo(r: Dictionary, dir: Vector3, forca: float) -> void:
	if not (LAMPADAS.get(r["id"], {}) as Dictionary).has("pendura"):
		return
	var local := (r["base"] as Transform3D).basis.inverse() * dir
	r["vel"] = (r.get("vel", Vector2.ZERO) as Vector2) + Vector2(local.x, local.z) * forca
	r["ang"] = r.get("ang", Vector2.ZERO)
	if not _pendulos.has(r):
		_soltar_peca(r)
		_pendulos.append(r)


# ------------------------------------------------------------------ cada quadro
func _process(delta: float) -> void:
	if _abalo.w > 0.0:
		_abalo.w = maxf(_abalo.w - ABALO_CAI * delta, 0.0)
		RenderingServer.global_shader_parameter_set("abalo", _abalo)
	for k in range(_mexendo.size() - 1, -1, -1):
		var r: Dictionary = _mexendo[k]
		r["t"] += delta
		var x: float = r["t"] / TEMPO_BALANCO
		if x >= 1.0:
			(r["no"] as Node3D).transform = r["base"]
			_mexendo.remove_at(k)
			_assentar(r)
			continue
		var ang: float = sin(x * TAU * 2.5) * (1.0 - x) * (1.0 - x) * float(r["forca"])
		var eixo := (r["base"] as Transform3D).basis.orthonormalized().inverse() * (r["eixo"] as Vector3)
		_girar(r, Vector3.ZERO, eixo.normalized(), ang)
	for k in range(_pendulos.size() - 1, -1, -1):
		var r: Dictionary = _pendulos[k]
		var a: Vector2 = r["ang"]
		var v: Vector2 = r["vel"]
		v += (-a * 14.0 - v * 0.9) * delta
		a = (a + v * delta).limit_length(0.8)
		r["ang"] = a
		r["vel"] = v
		if a.length() < 0.006 and v.length() < 0.02:
			(r["no"] as Node3D).transform = r["base"]
			r["vel"] = Vector2.ZERO
			_pendulos.remove_at(k)
			_assentar(r)
			continue
		_girar(r, Vector3(0, float(LAMPADAS[r["id"]]["pendura"]), 0), Vector3(-a.y, 0, a.x).normalized(), a.length())
	for r in _quebradas:
		r["idade"] += delta
		if r["idade"] < FAISCAS_POR:
			r["faisca"] -= delta
			if r["faisca"] <= 0.0:
				r["faisca"] = randf_range(0.9, 2.6)
				_soltar("faisca", r["centro"], 7)
				tocar("faisca", r["centro"], randf_range(0.9, 1.3))
				_clarao("lamp%d" % int(r["i"]), (r["centro"] as Vector3) + Vector3.DOWN * 0.3, Color("#BFE0FF"), 3.0, 1.2, 0.09)
	for k in range(_alarmes.size() - 1, -1, -1):
		_passo_alarme(_alarmes[k], delta)
	for r in _todas_abertas():
		r["aberta"] -= delta
		if r["aberta"] <= 0.0:
			_fechar_geladeira(r)
	if telas:
		for chave in telas.vivas.keys():
			var l: Dictionary = telas.vivas[chave]
			if l.has("some"):
				l["some"] -= delta
				if l["some"] <= 0.0:
					telas.vivas.erase(chave)


var _geladeiras: Array = []
var _geladeiras_ok := false


func _todas_abertas() -> Array:
	if not _geladeiras_ok:
		_geladeiras_ok = true
		_geladeiras = _todas.filter(func(r: Dictionary) -> bool: return r["tipo"] == "geladeira")
	return _geladeiras.filter(func(r: Dictionary) -> bool: return r.get("aberta", 0.0) > 0.0)


# ------------------------------------------------------------------ som, clarão, partículas e furo
func tocar(nome: String, ponto: Vector3, tom := 1.0) -> void:
	if not _sons.has(nome):
		_sons[nome] = load("res://dados/sons/props/%s.wav" % nome)
	if _sons[nome] == null or _tocadores.is_empty():
		return
	var s := _tocadores[_tocador_i]
	_tocador_i = (_tocador_i + 1) % _tocadores.size()
	s.stream = _sons[nome]
	s.pitch_scale = tom
	s.global_position = ponto
	s.play()


## Luz de verdade por um instante (telas.gd a soma nas peças em volta).
func _clarao(chave: String, ponto: Vector3, cor: Color, alcance: float, energia: float, dura: float) -> void:
	if telas:
		telas.vivas[chave] = {"pos": ponto, "cor": cor, "alcance": alcance, "energia": energia, "some": maxf(dura, Telas.INTERVALO)}


func _furo(ponto: Vector3, dir: Vector3) -> void:
	var at: Variant = inter.get_parent().get("atirador")
	if not (at is Atirador):
		return
	var q := PhysicsRayQueryParameters3D.create(ponto - dir * 0.08, ponto + dir * 0.08, 1)
	var b := get_world_3d().direct_space_state.intersect_ray(q)
	if not b.is_empty():
		(at as Atirador)._marca(b["position"], b["normal"])


func _montar_particulas() -> void:
	var caco := PrismMesh.new()
	caco.size = Vector3(0.07, 0.09, 0.008)
	var grande := PrismMesh.new()
	grande.size = Vector3(0.16, 0.22, 0.01)
	var faisca := BoxMesh.new()
	faisca.size = Vector3(0.018, 0.018, 0.07)
	var papel := QuadMesh.new()
	papel.size = Vector2(0.21, 0.29)
	# nuvenzinha desenhada (vapor.png): corte por alfa em vez de transparência, então ela esconde o
	# que está atrás, ganha o contorno de tinta do jogo e se rasga ao sumir
	var nuvem := QuadMesh.new()
	nuvem.size = Vector2(0.3, 0.3)
	var cubo := BoxMesh.new()
	cubo.size = Vector3(0.06, 0.05, 0.06)
	# tipo: [malha, quantos ao mesmo tempo, vida, velocidade, gravidade, cor, abertura]
	for def in [["caco", caco, 3, 0.7, 2.6, -11.0, Color("#CFF3FF"), 80.0], ["caco_grande", grande, 2, 0.95, 1.8, -10.0, Color("#CFF3FF"), 40.0],
			["faisca", faisca, 3, 0.45, 3.6, -9.0, Color("#FFE27A"), 100.0], ["papel", papel, 1, 2.6, 2.6, -1.9, Color("#FBF6EA"), 32.0],
			["vapor", nuvem, 2, 1.7, 0.62, 0.12, Color.WHITE, 7.0], ["frio", nuvem, 2, 1.3, 0.75, -1.1, Color.WHITE, 38.0], ["po", cubo, 2, 0.5, 2.0, -9.0, Color("#D9A066"), 80.0]]:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var fumaca: bool = def[0] in ["vapor", "frio"]
		if fumaca:
			mat.albedo_texture = Catalogo.imagem(Catalogo.PASTA_TEXTURAS_PECAS, "vapor")
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.4
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			mat.billboard_keep_scale = true
			mat.particles_anim_h_frames = 2
			mat.particles_anim_v_frames = 2
		(def[1] as PrimitiveMesh).material = mat
		_part[def[0]] = []
		_part_i[def[0]] = 0
		for k in int(def[2]):
			var p := CPUParticles3D.new()
			p.emitting = false
			p.one_shot = true
			p.explosiveness = 0.35 if def[0] == "papel" else (0.0 if def[0] == "vapor" else (0.5 if fumaca else 1.0))
			p.lifetime = def[3]
			p.mesh = def[1]
			p.initial_velocity_min = float(def[4]) * 0.4
			p.initial_velocity_max = def[4]
			p.gravity = Vector3(0, def[5], 0)
			p.color = def[6]
			p.spread = def[7]
			p.local_coords = false
			p.angle_min = -180.0
			p.angle_max = 180.0
			p.angular_velocity_min = -420.0
			p.angular_velocity_max = 420.0
			p.particle_flag_rotate_y = def[0] in ["papel", "caco_grande"]
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.3
			if fumaca:
				_fumaca(p, def[0])
			if def[0] == "caco_grande":
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			add_child(p)
			(_part[def[0]] as Array).append(p)


## Nasce pequena, cresce subindo (ou se espalha no chão, a fria) e se rasga no fim.
static func _fumaca(p: CPUParticles3D, tipo: String) -> void:
	var cresce := Curve.new()
	cresce.add_point(Vector2(0, 0.22 if tipo == "vapor" else 0.4))
	cresce.add_point(Vector2(0.45, 0.8))
	cresce.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = cresce
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.15
	var some := Gradient.new()
	some.set_color(0, Color.WHITE)
	some.set_color(1, Color(1, 1, 1, 0.3))
	some.add_point(0.55, Color.WHITE)
	p.color_ramp = some
	p.particle_flag_rotate_y = false
	p.angle_min = -25.0
	p.angle_max = 25.0
	p.angular_velocity_min = -30.0
	p.angular_velocity_max = 30.0
	p.anim_offset_min = 0.0
	p.anim_offset_max = 1.0
	p.initial_velocity_min = p.initial_velocity_max * 0.75
	if tipo == "frio":
		p.damping_min = 0.5
		p.damping_max = 0.9
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.14


func _soltar(tipo: String, ponto: Vector3, qtd: int, cor := Color(0, 0, 0, 0), dir := Vector3.UP) -> CPUParticles3D:
	if DisplayServer.get_name() == "headless":
		return null
	var lista: Array = _part[tipo]
	var p: CPUParticles3D = lista[_part_i[tipo]]
	_part_i[tipo] = (int(_part_i[tipo]) + 1) % lista.size()
	p.global_position = ponto
	p.direction = dir.normalized()
	p.amount = qtd
	if cor.a > 0.0:
		p.color = cor
	p.restart()
	return p
