class_name CaixaBitonet
extends Node3D
## Caixa da Bitonet (a "lootbox" do mapa): fica na peça "Baú do Gato" (bau_gato) do Montador.
## E paga PRECO, a tampa abre e as armas giram por TEMPO_GIRO s até parar numa sorteada pela
## raridade (armas.json "raridade"). Ela fica flutuando TEMPO_PEGAR s: E pega (ou enche a
## munição, se já é sua). Com mais de um baú no mapa, depois de ABERTURAS aberturas a caixa
## muda para outro baú. Ela só fica em baú de área já liberada (Progressao.liberadas). A Loja cuida do aviso e do E; aqui ficam o modelo e o sorteio.

const PRECO := 950
const TEMPO_GIRO := 3.0
const TEMPO_PEGAR := 8.0
const ABERTURAS := 6
## Preço sobe a cada abertura (até PRECO_MAX): compensa as armas novas virem primeiro.
const AUMENTO := 150
const PRECO_MAX := 4000
## Peso de uma arma que já saiu da caixa: multiplica a cada vez que sai (as que nunca vieram
## ganham prioridade).
const PESO_REPETIDA := 0.3
## Chance de cada raridade (a soma não precisa dar 100).
const CHANCES := {"comum": 45.0, "incomum": 30.0, "rara": 20.0, "lendaria": 5.0}
## Raridade de quem não tem "raridade" no armas.json (ex.: armas.json antigo salvo no usuário).
const RARIDADE_PADRAO := {"smg": "comum", "lutogun": "comum", "grampeador": "comum",
	"escopta": "incomum", "pingpong": "incomum", "mouse_bumerangue": "incomum", "katana": "rara",
	"biatrix": "lendaria"}
const NOMES_RARIDADE := {"comum": "Comum", "incomum": "Incomum", "rara": "Rara", "lendaria": "Lendária"}
const CORES_RARIDADE := {"comum": Color("#E8E2D4"), "incomum": Color("#8FE3B9"),
	"rara": Color("#C9A6F2"), "lendaria": Color("#F7CF5A")}
## Cores do baú (lilás da Bitonet, tampa creme, ferragens douradas, logo menta).
const LILAS := Color("#B79AE6")
const LILAS_ESCURO := Color("#7E63B0")
const CREME := Color("#F4E6C8")
const DOURADO := Color("#E9C46A")
const MENTA := Color("#7FE0B4")
const ESCURO := Color("#3A2E4A")
const DOBRADICA := Vector3(0, 0.56, -0.33)
const LARGURA_ARMA := 0.72

var loja: Node
var preco := PRECO
var atirador: Atirador
## [{i, no, modelo, tampa, mat, centro, ativo}]
var baus: Array = []
## Índice do baú onde a caixa está (-1: nenhuma área liberada tem baú ainda).
var ativo := -1
var aberturas := 0
## Total de aberturas na partida (o preço sobe com ele) e quantas vezes cada arma saiu.
var aberturas_total := 0
var saidas: Dictionary = {}
## "pronta", "girando", "esperando" (arma flutuando para pegar), "fechando"
var estado := "pronta"
var sorteada := -1
var t := 0.0
## Ids das armas que podem sair (com raridade no armas.json) e o modelo de cada uma.
var sorteio: Array[int] = []
var _vistas: Dictionary = {}
var _suporte: Node3D
var _etiqueta: Label3D
var _feixe: MeshInstance3D
var _t_troca := 0.0
var _mostrando := -1
var _fonte := SystemFont.new()


func montar(p_loja: Node, at: Atirador, c: Construtor, indices: Array) -> void:
	loja = p_loja
	atirador = at
	_fonte.font_names = PackedStringArray(["Bahnschrift", "DejaVu Sans", "Arial"])
	_fonte.font_weight = 800
	for i in atirador.armas.size():
		if raridade(atirador.armas[i]) in CHANCES:
			sorteio.append(i)
	for i: int in indices:
		var d: Dictionary = c.pecas[i]
		if int(d.get("preco", 0)) > 0:
			preco = int(d["preco"])
		var no := Node3D.new()
		no.name = "Caixa_%d" % i
		add_child(no)
		no.global_transform = c._nos[i].global_transform
		var mat := ShaderMaterial.new()
		mat.shader = Zumbi.shader()
		var modelo := Node3D.new()
		modelo.name = "Modelo"
		modelo.scale = c._esc(d)
		no.add_child(modelo)
		_mi(modelo, malha_corpo(), mat)
		var dob := Node3D.new()
		dob.name = "Dobradica"
		dob.position = DOBRADICA
		modelo.add_child(dob)
		_mi(dob, malha_tampa(), mat)
		var formas: Array = c._nos[i].find_children("*", "CollisionShape3D", true, false)
		var marca := _marcador()
		add_child(marca)
		marca.global_position = no.global_position + Vector3(0, 0.06, 0)
		baus.append({"i": i, "no": no, "modelo": modelo, "tampa": dob, "mat": mat, "formas": formas,
			"marca": marca, "centro": no.global_position + Vector3(0, 0.45, 0),
			"area": _area_do_bau(no.global_position)})
		Zumbi.aplicar_luz(mat, no.global_position + Vector3(0, 0.8, 0))
	if baus.is_empty():
		return
	ativo = _sortear_bau()
	# feixe de luz em cima da caixa ativa (para achar de longe), uma malha só
	_feixe = MeshInstance3D.new()
	_feixe.name = "Feixe"
	var cil := CylinderMesh.new()
	cil.top_radius = 0.3
	cil.bottom_radius = 0.42
	cil.height = 6.0
	cil.radial_segments = 10
	cil.rings = 1
	cil.cap_top = false
	cil.cap_bottom = false
	_feixe.mesh = cil
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mf.cull_mode = BaseMaterial3D.CULL_DISABLED
	mf.albedo_color = Color(0.45, 0.85, 0.75, 0.18)
	_feixe.material_override = mf
	_feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_feixe)
	# arma girando/flutuando e a etiqueta com o nome e a raridade
	_suporte = Node3D.new()
	_suporte.name = "ArmaSorteada"
	add_child(_suporte)
	_etiqueta = Label3D.new()
	_etiqueta.font = _fonte
	_etiqueta.font_size = 48
	_etiqueta.pixel_size = 0.0022
	_etiqueta.outline_size = 16
	_etiqueta.outline_modulate = ESCURO
	_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiqueta.no_depth_test = true
	_etiqueta.render_priority = 10
	_etiqueta.visible = false
	add_child(_etiqueta)
	_colocar_feixe()
	_atualizar_ativos()
	var prog := _progressao()
	if prog:
		prog.area_liberada.connect(_ao_liberar_area)


func _progressao() -> Progressao:
	return loja.progressao if loja is Loja else null


## Zona do mapa onde o baú está ("" = mapa sem zonas: vale sempre). Baú fora de todas as zonas
## conta como da zona mais perto.
func _area_do_bau(p: Vector3) -> String:
	var prog := _progressao()
	if prog == null or prog.zonas.is_empty():
		return ""
	var ponto := Vector2(p.x, p.z)
	var melhor := INF
	var area := ""
	for z in prog.zonas:
		var r: Rect2 = z["r"]
		var d := ponto.distance_to(ponto.clamp(r.position, r.end))
		if d < melhor:
			melhor = d
			area = z["nome"]
	return area


func _bau_liberado(k: int) -> bool:
	var area: String = baus[k]["area"]
	var prog := _progressao()
	return area == "" or prog == null or prog.liberadas.has(area)


## Sorteia um baú de área já liberada, sem repetir "menos" (-1 se não tem nenhum).
func _sortear_bau(menos := -1) -> int:
	var livres: Array = range(baus.size()).filter(
		func(k: int) -> bool: return k != menos and _bau_liberado(k))
	return -1 if livres.is_empty() else int(livres.pick_random())


## Se a caixa ainda não tinha onde ficar, aparece assim que abre uma área com baú.
func _ao_liberar_area(_nome: String) -> void:
	if ativo >= 0:
		return
	ativo = _sortear_bau()
	if ativo < 0:
		return
	_colocar_feixe()
	_atualizar_ativos()
	loja.avisar("A Caixa da Bitonet apareceu!")


## Só a caixa ativa aparece (e colide); nos outros lugares fica um marcador no chão.
func _atualizar_ativos() -> void:
	for k in baus.size():
		var b: Dictionary = baus[k]
		var ligado := k == ativo
		(b["no"] as Node3D).visible = ligado
		(b["marca"] as Node3D).visible = not ligado
		for f in b["formas"]:
			if is_instance_valid(f):
				(f as CollisionShape3D).set_deferred("disabled", not ligado)


static var _mat_marca: ShaderMaterial

## Marcador de lugar da caixa: patinha lilás num anel tracejado, no chão (1 desenho).
func _marcador() -> MeshInstance3D:
	if _mat_marca == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 cor : source_color = vec4(0.72, 0.6, 0.9, 1.0);
float bola(vec2 p, vec2 c, float r) { return 1.0 - smoothstep(r - 0.015, r + 0.015, length(p - c)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float anel = smoothstep(0.80, 0.83, r) * (1.0 - smoothstep(0.93, 0.96, r));
	anel *= step(0.0, sin(ang * 12.0 + TIME * 1.5));
	float pata = bola(p, vec2(0.0, 0.16), 0.28);
	pata = max(pata, bola(p, vec2(-0.34, -0.2), 0.12));
	pata = max(pata, bola(p, vec2(-0.12, -0.38), 0.12));
	pata = max(pata, bola(p, vec2(0.12, -0.38), 0.12));
	pata = max(pata, bola(p, vec2(0.34, -0.2), 0.12));
	float a = max(anel, pata) * (0.55 + 0.2 * sin(TIME * 2.0));
	ALBEDO = cor.rgb;
	ALPHA = a;
}
"""
		_mat_marca = ShaderMaterial.new()
		_mat_marca.shader = sh
	var mi := MeshInstance3D.new()
	mi.name = "MarcaCaixa"
	var q := PlaneMesh.new()
	q.size = Vector2(1.3, 1.3)
	mi.mesh = q
	mi.material_override = _mat_marca
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Preço agora (sobe AUMENTO a cada abertura, até PRECO_MAX).
func preco_atual() -> int:
	return mini(preco + AUMENTO * aberturas_total, maxi(PRECO_MAX, preco))


func _mi(pai: Node3D, malha: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _colocar_feixe() -> void:
	_feixe.visible = ativo >= 0
	if ativo < 0:
		return
	var no: Node3D = baus[ativo]["no"]
	_feixe.global_position = no.global_position + Vector3(0, 3.6, 0)
	_suporte.global_transform = no.global_transform
	_suporte.position += Vector3(0, 0.75, 0)
	_etiqueta.global_position = no.global_position + Vector3(0, 1.35, 0)


static func raridade(arma: Dictionary) -> String:
	return String(arma.get("raridade", RARIDADE_PADRAO.get(String(arma["id"]), "")))


## Pontos que a Loja usa para saber o que está perto (cada baú; os inativos dizem que está vazio).
func alvos() -> Array:
	var l: Array = []
	for k in baus.size():
		l.append({"bau": k, "centro": baus[k]["centro"]})
	return l


## [texto, pode_usar]
func texto(alvo: Dictionary, pontos: int) -> Array:
	var k: int = alvo["bau"]
	if ativo < 0:
		return ["A Caixa da Bitonet ainda não apareceu: abra mais áreas", false]
	if k != ativo:
		return ["A Caixa da Bitonet aparece aqui às vezes (agora está em outro lugar: siga a luz)", false]
	match estado:
		"pronta":
			if pontos >= preco_atual():
				return ["E: abrir a Caixa da Bitonet  (%d pts)" % preco_atual(), true]
			return ["Caixa da Bitonet: precisa de %d pts" % preco_atual(), false]
		"girando":
			return ["Sorteando...", false]
		"esperando":
			var arma: Dictionary = atirador.armas[sorteada]
			var r := raridade(arma)
			if atirador.possui[sorteada]:
				return ["E: pegar munição da %s  (%s)" % [arma["nome"], NOMES_RARIDADE[r]], true]
			return ["E: pegar %s  (%s)" % [arma["nome"], NOMES_RARIDADE[r]], true]
	return ["", false]


## E no baú. Devolve true se fez alguma coisa. pagar: callable(preco) -> bool.
func usar(alvo: Dictionary, pagar: Callable) -> bool:
	if alvo["bau"] != ativo:
		return false
	if estado == "pronta":
		if sorteio.is_empty() or not pagar.call(preco_atual()):
			return false
		_abrir()
		return true
	if estado == "esperando":
		if atirador.possui[sorteada]:
			atirador.encher_municao(sorteada)
			atirador.trocar_para(sorteada)
		else:
			atirador.dar_arma(sorteada)
		_fechar()
		return true
	return false


## Peso de cada arma: a chance da raridade dividida entre as armas dela, vezes PESO_REPETIDA para
## cada vez que a arma já saiu (as que ainda não vieram têm prioridade).
func pesos() -> Dictionary:
	var por: Dictionary = {}
	for i in sorteio:
		var r := raridade(atirador.armas[i])
		por[r] = int(por.get(r, 0)) + 1
	var p: Dictionary = {}
	for i in sorteio:
		var r := raridade(atirador.armas[i])
		p[i] = float(CHANCES[r]) / float(por[r]) * pow(PESO_REPETIDA, int(saidas.get(i, 0)))
	return p


## Sorteia uma arma pelos pesos (evita a que está na mão).
func sortear() -> int:
	var p := pesos()
	if p.size() > 1:
		p.erase(atirador.indice)
	var total := 0.0
	for i in p:
		total += float(p[i])
	var x := randf() * total
	for i in p:
		x -= float(p[i])
		if x <= 0.0:
			return i
	return p.keys()[-1]


func _abrir() -> void:
	estado = "girando"
	t = TEMPO_GIRO
	_t_troca = 0.0
	sorteada = sortear()
	aberturas += 1
	aberturas_total += 1
	saidas[sorteada] = int(saidas.get(sorteada, 0)) + 1
	var tampa: Node3D = baus[ativo]["tampa"]
	create_tween().tween_property(tampa, "rotation:x", -1.9, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_suporte.visible = true
	_suporte.position.y = baus[ativo]["no"].global_position.y + 0.4
	_etiqueta.visible = false
	if loja and loja.has_method("_tocar_caixa"):
		loja._tocar_caixa()


func _fechar() -> void:
	estado = "fechando"
	t = 0.6
	_mostrar(-1)
	_etiqueta.visible = false
	var tampa: Node3D = baus[ativo]["tampa"]
	create_tween().tween_property(tampa, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


func _mostrar(i: int) -> void:
	if _mostrando == i:
		return
	_mostrando = i
	for k in _vistas:
		(_vistas[k] as Node3D).visible = false
	if i < 0:
		return
	if not _vistas.has(i):
		var vista: Node3D = loja._modelo_arma(String(atirador.armas[i]["id"])) if loja else Node3D.new()
		var caixa: AABB = loja._caixa_de(vista) if loja else AABB(Vector3.ZERO, Vector3.ONE)
		var esc := LARGURA_ARMA / maxf(caixa.size.z, 0.05)
		var pivo := Node3D.new()
		pivo.scale = Vector3.ONE * esc
		pivo.rotation.y = -PI * 0.5  # de lado, cano para a direita de quem olha
		pivo.add_child(vista)
		vista.position = -caixa.get_center()
		_suporte.add_child(pivo)
		_vistas[i] = pivo
	(_vistas[i] as Node3D).visible = true


func _process(delta: float) -> void:
	if ativo < 0:
		return
	var no: Node3D = baus[ativo]["no"]
	match estado:
		"girando":
			t -= delta
			var k := 1.0 - t / TEMPO_GIRO  # 0 -> 1
			# sobe da caixa e troca de arma cada vez mais devagar (roleta)
			_suporte.global_position = no.global_position + Vector3(0, lerpf(0.4, 0.95, ease(k, 0.4)), 0)
			_t_troca -= delta
			if _t_troca <= 0.0:
				_t_troca = lerpf(0.06, 0.32, k * k)
				var outra: int = sorteio.pick_random()
				if sorteio.size() > 1:
					while outra == _mostrando:
						outra = sorteio.pick_random()
				_mostrar(outra)
			if t <= 0.0:
				estado = "esperando"
				t = TEMPO_PEGAR
				_mostrar(sorteada)
				var arma: Dictionary = atirador.armas[sorteada]
				var r := raridade(arma)
				_etiqueta.text = "%s\n%s" % [arma["nome"], NOMES_RARIDADE[r]]
				_etiqueta.modulate = CORES_RARIDADE[r]
				_etiqueta.visible = true
		"esperando":
			t -= delta
			_suporte.global_position = no.global_position + Vector3(0, 0.95 + sin(Time.get_ticks_msec() * 0.004) * 0.03, 0)
			# nos últimos 2 s afunda devagar de volta para a caixa
			if t < 2.0:
				_suporte.global_position.y -= (2.0 - t) * 0.25
			if t <= 0.0:
				_fechar()
		"fechando":
			t -= delta
			if t <= 0.0:
				estado = "pronta"
				if aberturas >= ABERTURAS and baus.size() > 1:
					_mudar_de_lugar()
	_suporte.rotation.y += delta * (6.0 if estado == "girando" else 0.8)
	var mat: ShaderMaterial = baus[ativo]["mat"]
	mat.set_shader_parameter("flash", 0.06 + 0.05 * sin(Time.get_ticks_msec() * 0.003) if estado == "pronta" else 0.0)


func _mudar_de_lugar() -> void:
	var novo := _sortear_bau(ativo)
	if novo < 0:
		return  # só um baú nas áreas liberadas: fica aqui e muda quando abrir outra área
	aberturas = 0
	(baus[ativo]["mat"] as ShaderMaterial).set_shader_parameter("flash", 0.0)
	ativo = novo
	_colocar_feixe()
	_atualizar_ativos()
	if loja and loja.has_method("avisar"):
		loja.avisar("A Caixa da Bitonet mudou de lugar!")


# ------------------------------------------------------------------ modelo
static var _corpo: ArrayMesh
static var _tampa: ArrayMesh


## Baú lilás com cantoneiras douradas e o logo de sinal (menta) na frente. Frente = +Z.
static func malha_corpo() -> ArrayMesh:
	if _corpo:
		return _corpo
	var st := ModeloItens._comecar()
	var C := ModeloItens
	st.set_color(LILAS)
	C.caixa(st, Vector3(0, 0.29, 0), Vector3(0.9, 0.54, 0.66), 0.03)
	# faixa escura na boca da caixa e fundo (o lado de dentro quando abre)
	st.set_color(ESCURO)
	C.caixa(st, Vector3(0, 0.562, 0), Vector3(0.8, 0.012, 0.56), 0.0)
	st.set_color(LILAS_ESCURO)
	C.caixa(st, Vector3(0, 0.03, 0), Vector3(0.94, 0.06, 0.7), 0.015)
	# cantoneiras douradas
	st.set_color(DOURADO)
	for x: float in [-0.44, 0.44]:
		for z: float in [-0.32, 0.32]:
			C.caixa(st, Vector3(x, 0.3, z), Vector3(0.05, 0.54, 0.05), 0.012)
	# logo: bolinha e 2 arcos de sinal na frente, numa placa creme
	st.set_color(CREME)
	C.caixa(st, Vector3(0, 0.3, 0.334), Vector3(0.36, 0.26, 0.012), 0.0)
	st.set_color(MENTA)
	var c := Vector3(0, 0.24, 0.342)
	_disco(st, c, 0.028, 10)
	for k in 2:
		_arco(st, c, 0.06 + k * 0.05, 0.022, 9)
	_corpo = ModeloItens._fechar(st)
	return _corpo


## Tampa abaulada (gira na dobradiça de trás, em DOBRADICA). Espaço relativo à dobradiça.
static func malha_tampa() -> ArrayMesh:
	if _tampa:
		return _tampa
	var st := ModeloItens._comecar()
	var C := ModeloItens
	var d := DOBRADICA
	# casco em meia-elipse (eixo em X): frente em z +R, dobradiça atrás em z -R
	var R := 0.335
	var alto := 0.2
	var xm := 0.46
	var n := 8
	var meio := Vector3(0, 0.56, 0) - d
	var arco: Array[Vector3] = []
	for k in n + 1:
		var a := PI * k / n
		arco.append(Vector3(0, 0.56 + sin(a) * alto, cos(a) * R) - d)
	st.set_color(CREME)
	for k in n:
		var p0 := arco[k]
		var p1 := arco[k + 1]
		var dentro := meio + Vector3(0, -0.05, 0)
		C._tri(st, p0 + Vector3(-xm, 0, 0), p0 + Vector3(xm, 0, 0), p1 + Vector3(xm, 0, 0), dentro)
		C._tri(st, p0 + Vector3(-xm, 0, 0), p1 + Vector3(xm, 0, 0), p1 + Vector3(-xm, 0, 0), dentro)
		# tampas dos lados (meia-elipse)
		for sx: float in [-xm, xm]:
			var o := Vector3(sx, 0, 0)
			C._tri(st, meio + o, p0 + o, p1 + o, meio + o - Vector3(signf(sx), 0, 0))
	# lado de baixo (aparece com a tampa aberta)
	st.set_color(LILAS_ESCURO)
	var b0 := arco[0] + Vector3(-xm, 0, 0)
	var b1 := arco[0] + Vector3(xm, 0, 0)
	var b2 := arco[n] + Vector3(xm, 0, 0)
	var b3 := arco[n] + Vector3(-xm, 0, 0)
	var cima := meio + Vector3(0, 0.1, 0)
	C._tri(st, b0, b1, b2, cima)
	C._tri(st, b0, b2, b3, cima)
	# faixa dourada no meio do casco
	st.set_color(DOURADO)
	for k in n:
		var q0 := arco[k] + (arco[k] - meio).normalized() * 0.006
		var q1 := arco[k + 1] + (arco[k + 1] - meio).normalized() * 0.006
		var dentro2 := meio
		C._tri(st, q0 + Vector3(-0.05, 0, 0), q0 + Vector3(0.05, 0, 0), q1 + Vector3(0.05, 0, 0), dentro2)
		C._tri(st, q0 + Vector3(-0.05, 0, 0), q1 + Vector3(0.05, 0, 0), q1 + Vector3(-0.05, 0, 0), dentro2)
	C.caixa(st, Vector3(0, 0.575, 0.335) - d, Vector3(0.94, 0.04, 0.04), 0.01)
	C.caixa(st, Vector3(0, 0.6, 0.35) - d, Vector3(0.1, 0.12, 0.03), 0.01)  # fecho
	_tampa = ModeloItens._fechar(st)
	return _tampa


static func _disco(st: SurfaceTool, c: Vector3, r: float, lados: int) -> void:
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		ModeloItens._tri(st, c, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, c + Vector3.FORWARD)


## Arco de sinal (para cima, de -50° a 50° em volta da vertical), espessura "e".
static func _arco(st: SurfaceTool, c: Vector3, r: float, e: float, n: int) -> void:
	for i in n:
		var a0 := deg_to_rad(40.0 + 100.0 * i / n)
		var a1 := deg_to_rad(40.0 + 100.0 * (i + 1) / n)
		var p0 := c + Vector3(cos(a0), sin(a0), 0) * r
		var p1 := c + Vector3(cos(a1), sin(a1), 0) * r
		var q0 := c + Vector3(cos(a0), sin(a0), 0) * (r + e)
		var q1 := c + Vector3(cos(a1), sin(a1), 0) * (r + e)
		var dentro := c + Vector3.FORWARD
		ModeloItens._tri(st, p0, p1, q1, dentro)
		ModeloItens._tri(st, p0, q1, q0, dentro)
