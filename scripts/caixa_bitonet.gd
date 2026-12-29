class_name CaixaBitonet
extends Node3D
## Caixa da Bitonet (a "lootbox" do mapa): fica na peça "Baú do Gato" (bau_gato) do Montador.
## E paga PRECO, a tampa abre e as armas giram por TEMPO_GIRO s até parar numa sorteada pela
## raridade (armas.json "raridade"). Ela fica flutuando TEMPO_PEGAR s: E pega (ou enche a
## munição, se já é sua). Com mais de um baú no mapa, depois de ABERTURAS aberturas a caixa
## muda para outro baú. Ela só fica em baú de área já liberada (Progressao.liberadas). A Loja cuida do aviso e do E; aqui ficam o sorteio e a animação
## (o modelo e as luzes são do ModeloCaixaBitonet).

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
const RARIDADE_PADRAO := {"smg": "comum", "lutogun": "comum",
	"escopta": "incomum", "pingpong": "incomum", "mouse_bumerangue": "incomum", "cafeteira": "incomum", "katana": "rara", "lanca_chamas": "rara",
	"chicote_rede": "incomum", "latencia_zero": "rara", "fibra_laser": "rara", "teclado_mecanico": "comum",
	"carimbo_demitido": "incomum",
	"biatrix": "lendaria"}
const NOMES_RARIDADE := {"comum": "Comum", "incomum": "Incomum", "rara": "Rara", "lendaria": "Lendária"}
const CORES_RARIDADE := {"comum": Color("#E8E2D4"), "incomum": Color("#8FE3B9"),
	"rara": Color("#C9A6F2"), "lendaria": Color("#F7CF5A")}
## Cor da luz da caixa (parada); quando a arma sai, a luz fica na cor da raridade dela.
const MENTA := Color("#7CF5C4")
const ESCURO := Color("#3A2E4A")
const LARGURA_ARMA := 0.72
## O piso do mapa tem esta espessura acima do y da peça: sem isso as patinhas ficam enterradas.
const PISO := 0.05

## No lugar do índice da arma: o drone, que é um upgrade e não ocupa lugar. Só sai uma vez.
const DRONE := -2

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
var _halo: MeshInstance3D
## Luz da caixa agora: 0 parada, 1 aberta. Segue o estado aos poucos.
var _energia := 0.0
var _cor_luz := MENTA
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
	sorteio.append(DRONE)
	for i: int in indices:
		var d: Dictionary = c.pecas[i]
		if int(d.get("preco", 0)) > 0:
			preco = int(d["preco"])
		var no := Node3D.new()
		no.name = "Caixa_%d" % i
		add_child(no)
		no.global_transform = c._nos[i].global_transform
		var mat := ModeloCaixaBitonet.material()
		var modelo := Node3D.new()
		modelo.name = "Modelo"
		modelo.scale = c._esc(d)
		modelo.position.y = PISO
		no.add_child(modelo)
		_mi(modelo, ModeloCaixaBitonet.malha_corpo(), mat)
		var dob := Node3D.new()
		dob.name = "Dobradica"
		dob.position = ModeloCaixaBitonet.DOBRADICA
		modelo.add_child(dob)
		_mi(dob, ModeloCaixaBitonet.malha_tampa(), mat)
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
	# feixe de luz em cima da caixa ativa (para achar de longe) e o brilho no chão
	_feixe = ModeloCaixaBitonet.feixe()
	add_child(_feixe)
	_halo = ModeloCaixaBitonet.halo()
	add_child(_halo)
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
	_halo.visible = ativo >= 0
	if ativo < 0:
		return
	var no: Node3D = baus[ativo]["no"]
	_feixe.global_position = no.global_position + Vector3(0, 3.45, 0)
	_halo.global_transform = no.global_transform
	_halo.position += Vector3(0, PISO + 0.012, 0)
	_suporte.global_transform = no.global_transform
	_suporte.position += Vector3(0, 0.75, 0)
	_etiqueta.global_position = no.global_position + Vector3(0, 1.62, 0)


## Dados do que está na posição i do sorteio (arma ou drone).
func _item(i: int) -> Dictionary:
	return DroneEntrega.FICHA if i == DRONE else atirador.armas[i]


static func raridade(arma: Dictionary) -> String:
	return String(arma.get("raridade", RARIDADE_PADRAO.get(String(arma["id"]), "")))


## Pontos que a Loja usa para saber o que está perto (cada baú; os inativos dizem que está vazio).
func alvos() -> Array:
	var l: Array = []
	for k in baus.size():
		l.append({"bau": k, "i": baus[k]["i"], "centro": baus[k]["centro"]})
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
			var arma := _item(sorteada)
			var r := raridade(arma)
			if sorteada == DRONE:
				return ["E: instalar %s  (%s, não ocupa lugar de arma)" % [arma["nome"], NOMES_RARIDADE[r]], true]
			if atirador.possui[sorteada]:
				if arma["id"] in [Atirador.ID_CHICOTE, Atirador.ID_LASER, Atirador.ID_TECLADO, Atirador.ID_CARIMBO]:
					return ["E: equipar %s  (%s)" % [arma["nome"], NOMES_RARIDADE[r]], true]
				return ["E: pegar munição da %s  (%s)" % [arma["nome"], NOMES_RARIDADE[r]], true]
			return ["E: pegar %s  (%s)%s" % [arma["nome"], NOMES_RARIDADE[r], atirador.texto_da_troca(sorteada)], true]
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
		if sorteada == DRONE:
			atirador.dar_drone()
		elif atirador.possui[sorteada]:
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
	var valem := sorteio.filter(func(i: int) -> bool: return i != DRONE or not atirador.tem_drone)
	for i in valem:
		var r := raridade(_item(i))
		por[r] = int(por.get(r, 0)) + 1
	var p: Dictionary = {}
	for i in valem:
		var r := raridade(_item(i))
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
	var tw := create_tween().set_parallel()
	tw.tween_property(tampa, "rotation:x", ModeloCaixaBitonet.ANGULO_ABERTA, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tampa, "position:z", ModeloCaixaBitonet.Z_ABERTA, 0.25)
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
	var tw := create_tween().set_parallel()
	tw.tween_property(tampa, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(tampa, "position:z", ModeloCaixaBitonet.DOBRADICA.z, 0.35)


func _mostrar(i: int) -> void:
	if _mostrando == i:
		return
	_mostrando = i
	for k in _vistas:
		(_vistas[k] as Node3D).visible = false
	if i == -1:
		return
	if not _vistas.has(i):
		var vista: Node3D = loja._modelo_arma(String(_item(i)["id"])) if loja else Node3D.new()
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
				var arma := _item(sorteada)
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
	_atualizar_luz(delta)


## Acende por dentro quando abre e pinta a luz com a cor da raridade quando a arma para.
func _atualizar_luz(delta: float) -> void:
	var aberta := estado == "girando" or estado == "esperando"
	var cor := CORES_RARIDADE[raridade(_item(sorteada))] as Color if estado == "esperando" else MENTA
	_energia = move_toward(_energia, 1.0 if aberta else 0.0, delta * 2.5)
	_cor_luz = _cor_luz.lerp(cor, minf(delta * 8.0, 1.0))
	for m: ShaderMaterial in [_feixe.material_override, _halo.material_override]:
		m.set_shader_parameter("cor", _cor_luz)
		m.set_shader_parameter("energia", _energia)
	var mat: ShaderMaterial = baus[ativo]["mat"]
	mat.set_shader_parameter("cor_brilho", _cor_luz)
	mat.set_shader_parameter("energia", _energia)


func _mudar_de_lugar() -> void:
	var novo := _sortear_bau(ativo)
	if novo < 0:
		return  # só um baú nas áreas liberadas: fica aqui e muda quando abrir outra área
	aberturas = 0
	(baus[ativo]["mat"] as ShaderMaterial).set_shader_parameter("energia", 0.0)
	ativo = novo
	_colocar_feixe()
	_atualizar_ativos()
	if loja and loja.has_method("avisar"):
		loja.avisar("A Caixa da Bitonet mudou de lugar!")
