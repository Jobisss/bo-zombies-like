class_name Interativos
extends Node3D
## Mapa interativo no modo de teste: portas que abrem, cadeiras que rolam quando o jogador passa,
## monitores, teclados e coisas pequenas que voam com tiro e explosão.
##
## Leve para a GT 710:
##   - parado, cada objeto continua dentro do lote (a malha juntada do construtor) e só tem uma caixa
##     de colisão parada (corpo "congelado", custo quase zero);
##   - quando é tocado (tiro, explosão, jogador encostando) ele sai do lote (Construtor.soltar_malhas)
##     e vira corpo físico com UMA caixa só;
##   - parou de mexer por 1 s: congela de novo. No máximo MAX_ACORDADOS se mexendo ao mesmo tempo;
##   - portas: uma caixa que gira na dobradiça (AnimatableBody3D), sem física de verdade.
## Ao sair do teste tudo volta ao lugar (as peças mexidas são refeitas pelo construtor).

## Camadas de colisão: 1 = mapa e jogador, 2 = objetos soltos, 3 (valor 4) = folhas de porta.
const CAMADA_OBJETO := 2
const CAMADA_PORTA := 4
const MAX_ACORDADOS := 24
const PARADO_PARA_DORMIR := 1.0  # s quase parado antes de congelar
const TEMPO_MAX_ACORDADO := 8.0
const FORCA_TIRO := 0.2  # impulso por ponto de dano (× massa^0,4: velocidade = dano × 0,2 / massa^0,6)
const VEL_MAX := 15.0
## Até que altura (acima do pé do jogador) a base do objeto precisa estar para ele ser empurrado
## andando: cadeira, lixeira e vaso sim; monitor em cima da mesa não.
const ALTURA_CHUTE := 0.45

## Quem mexe e como. massa em kg; "rodinha": cadeira de escritório (fica em pé e gira no eixo
## enquanto rola; um tiro forte derruba); "tela": apaga a tela quando leva tiro.
const TIPOS := {
	"monitor": {"massa": 4.0, "tela": true},
	"monitor_refinado": {"massa": 4.0, "tela": true},
	"teclado": {"massa": 0.8},
	"teclado_refinado": {"massa": 0.8},
	"torre_pc": {"massa": 7.0},
	"cadeira": {"massa": 11.0, "rodinha": true},
	"cadeira_refinada": {"massa": 11.0, "rodinha": true},
	"cadeira_couro": {"massa": 13.0, "rodinha": true},
	"cadeira_cromada": {"massa": 7.0},
	"mesa_audio": {"massa": 2.0},
	"microfone_mesa": {"massa": 0.5},
	"purificador_copa": {"massa": 3.0},
	"bacia_copa": {"massa": 0.3},
	"frascos_copa": {"massa": 0.3},
	"esponja_copa": {"massa": 0.05},
	"cilindro_branco_copa": {"massa": 3.0},
	"samambaia": {"massa": 9.0, "vaso": true},
	"samambaia_refinada": {"massa": 9.0, "vaso": true},
	"espada_sao_jorge": {"massa": 9.0, "vaso": true},
	"costela_adao": {"massa": 9.0, "vaso": true},
	"lirio_paz": {"massa": 9.0, "vaso": true},
	"garrafa_cafe": {"massa": 1.0},
	"roteador": {"massa": 0.5},
	"lixeira_pedal": {"massa": 1.5},
	"caneca_salao": {"massa": 0.35},
	"revista_salao": {"massa": 0.25},
	"bloco_salao": {"massa": 0.18},
	"bandeja_papel_salao": {"massa": 0.75},
	"caixa_suprimentos_salao": {"massa": 2.5},
	"modem_salao": {"massa": 0.7},
	"modem_lilas_salao": {"massa": 0.7},
	"cone_patio": {"massa": 1.6},
}
## Dano que o vaso de planta aguenta antes de se despedaçar (a pistola quebra no 2º tiro).
const VIDA_VASO := 25.0
## Portas: abrem quando o jogador empurra (anda contra) ou quando levam tiro; fecham sozinhas.
const PORTAS := ["porta_vidro", "porta_branca_copa"]
const PORTA_ABERTA := 100.0  # graus
const PORTA_VEL_ABRIR := 330.0  # graus/s
const PORTA_VEL_FECHAR := 110.0
const PORTA_ESPERA := 2.5  # s sem ninguém perto antes de fechar
## Porta de vidro mais larga que isto (escala X) é uma divisória: fica fechada e sólida.
const LARGURA_MAX_PORTA := 1.3

var construtor: Construtor
var jogador: CharacterBody3D
## Outros corpos que abrem porta andando contra ela (as criaturas da Horda).
var empurradores: Array = []
## Sombras falsas: a sombra do objeto que saiu do lugar passa a andar com ele.
var sombras: Sombras

## Lâmpadas, vidros, geladeira, carros...: o que reage sem sair voando (reacoes.gd).
var reacoes: Reacoes
## Objetos fatiados pelo Corte Real da Fibra Laser.
var corte: CorteObjetos

var _objetos: Array = []  # [{i, no, corpo, def, acordado, parado, mexeu, quebrou}]
var _acordados: Array = []
var _portas: Array = []  # [{i, no, piv, corpo, s, largura, ang, alvo, longe, solta}]
## Peças que mudaram de forma ou de lugar: o construtor refaz ao sair do teste.
var _refazer: Dictionary = {}
var _mat_quebrada: Material
var _fisica_mat: PhysicsMaterial
var _fisica_rodinha: PhysicsMaterial


func _ready() -> void:
	add_to_group("interativos")
	_fisica_mat = PhysicsMaterial.new()
	_fisica_mat.friction = 0.7
	_fisica_mat.bounce = 0.15
	_fisica_rodinha = PhysicsMaterial.new()
	_fisica_rodinha.friction = 0.15
	_fisica_rodinha.bounce = 0.2


## Chamado ANTES do construtor juntar as malhas: fecha as portas e separa a folha de cada uma
## (as malhas entram no lote já no lugar certo).
func preparar(c: Construtor) -> void:
	construtor = c
	_mat_quebrada = Catalogo.material(Color("#17181F"))
	for i in c._nos.size():
		var no := c._nos[i]
		if not is_instance_valid(no) or not no.visible:
			continue
		var id: String = c.pecas[i]["id"]
		var piv: Node3D = null
		if id == "porta_vidro" and float(c.pecas[i].get("sx", 1.0)) > LARGURA_MAX_PORTA:
			# "porta" esticada (5 m) = divisória de vidro: não abre e não deixa passar
			_parede_de_vidro(i, no)
			if _tem_parede_atras(no):
				_rua_atras(no)
			continue
		if id == "porta_vidro":
			piv = _separar_folha(no, _maior_vidro(no))
		elif id == "porta_branca_copa":
			piv = _separar_folha(no, null)
		else:
			piv = no.get_node_or_null("Dobradica") as Node3D
		if piv == null:
			continue
		piv.rotation.y = 0.0  # começa fechada
		_refazer[i] = true
		_portas.append({"i": i, "no": no, "piv": piv})


func _parede_de_vidro(i: int, no: Node3D) -> void:
	var caixa := Catalogo.aabb("porta_vidro", construtor._esc(construtor.pecas[i]))
	var corpo := StaticBody3D.new()
	corpo.name = "VidroSolido"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(caixa.size.x, caixa.size.y, maxf(caixa.size.z, 0.1))
	forma.shape = bx
	forma.position = caixa.get_center()
	corpo.add_child(forma)
	no.add_child(corpo)
	_refazer[i] = true  # ao sair do teste a peça é refeita sem o corpo


## A divisória está encostada numa parede inteira (Recepção do térreo)? Sem parede atrás ela é uma
## janela de verdade, como a da sala da história que dá para a sala do Fabiano: nada tapa a vista.
func _tem_parede_atras(no: Node3D) -> bool:
	var meio := no.global_transform * Vector3(0, 1.46, 0)
	for k in construtor._nos.size():
		var pc: Dictionary = construtor.pecas[k]
		if pc["id"] != "parede" or String(pc.get("ab_tipo", "")) != "" or not is_instance_valid(construtor._nos[k]):
			continue
		var caixa := Catalogo.aabb("parede", construtor._esc(pc)).grow(0.1)
		if caixa.has_point(construtor._nos[k].global_transform.affine_inverse() * meio):
			return true
	return false


## Porta de vidro que não abre: atrás dela aparece a rua de noite (vista_rua.png).
## A parede do mapa passa no meio da porta: ela sai 5 cm para a rua caber entre a parede e o vidro.
func _rua_atras(no: Node3D) -> void:
	no.position += no.global_basis.z.normalized() * 0.05
	var mi := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(1.84 * no_escala(no), 2.84)
	mi.mesh = m
	mi.position = Vector3(0, 1.46, -0.027)
	mi.material_override = Catalogo.material_vista("vista_rua")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("luz_ignorar_caixa", true)
	no.add_child(mi)


func no_escala(no: Node3D) -> float:
	return float(construtor.pecas[construtor._nos.find(no)].get("sx", 1.0))


## Chamado DEPOIS de juntar as malhas: cria os corpos (parados) dos objetos e das portas.
func ligar(j: CharacterBody3D) -> void:
	jogador = j
	jogador.collision_mask |= CAMADA_PORTA
	for p in _portas:
		_montar_porta(p)
	for i in construtor._nos.size():
		var no := construtor._nos[i]
		var id: String = construtor.pecas[i]["id"]
		if not TIPOS.has(id) or not is_instance_valid(no) or not no.visible:
			continue
		_objetos.append(_montar_objeto(i, no, id))
	_montar_manchas()
	reacoes = Reacoes.new()
	reacoes.name = "Reacoes"
	add_child(reacoes)
	reacoes.ligar(self)
	corte = CorteObjetos.new()
	add_child(corte)
	corte.ligar(self)


## Sai do teste: apaga os corpos e refaz as peças que mexeram (voltam para o lugar do mapa).
func desligar() -> void:
	for o in _objetos:
		if is_instance_valid(o["corpo"]):
			o["corpo"].queue_free()
	_objetos.clear()
	_acordados.clear()
	_portas.clear()
	if sombras:
		sombras.soltas.clear()
		sombras._versao_feita = -1
	if construtor:
		var houve := false
		for i in _refazer:
			if int(i) < construtor._nos.size():
				construtor._refazer_no(int(i))
				houve = true
		if houve:
			construtor.versao += 1  # a luz assada do Montador calcula de novo as peças refeitas
	_refazer.clear()


func qtd_acordados() -> int:
	return _acordados.size()


# ------------------------------------------------------------------ montar
## Maior painel fino de vidro da porta (a folha).
func _maior_vidro(no: Node3D) -> MeshInstance3D:
	var melhor: MeshInstance3D = null
	var area := 0.0
	for f in no.get_children():
		var mi := f as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var a := mi.get_aabb()
		if a.size.z < 0.07 and a.size.x * a.size.y > area:
			area = a.size.x * a.size.y
			melhor = mi
	return melhor


## Põe a folha (uma malha, ou todas quando so == null) dentro de um nó "dobradiça" na borda dela.
func _separar_folha(no: Node3D, so: MeshInstance3D) -> Node3D:
	var malhas: Array[MeshInstance3D] = []
	for f in no.get_children():
		if f is MeshInstance3D and (so == null or f == so):
			malhas.append(f)
		elif f is StaticBody3D and so == null:
			# a porta inteira gira: a caixa parada sai JÁ (sai da árvore agora; a malha de navegação
			# é montada no mesmo quadro e, com a caixa ainda lá, as criaturas achavam que era parede)
			no.remove_child(f)
			f.queue_free()
	if malhas.is_empty():
		return null
	var caixa := _caixa_de(malhas, Transform3D.IDENTITY)
	# porta branca: dobradiças do lado +X; vidro: do lado -X
	var x := caixa.end.x if so == null else caixa.position.x
	var piv := Node3D.new()
	piv.name = "Dobradica"
	piv.position = Vector3(x, 0, caixa.get_center().z)
	no.add_child(piv)
	for mi in malhas:
		var t := mi.transform
		no.remove_child(mi)
		piv.add_child(mi)
		mi.transform = Transform3D(t.basis, t.origin - piv.position)
	return piv


static func _caixa_de(malhas: Array, base: Transform3D) -> AABB:
	var caixa := AABB()
	var primeira := true
	for mi in malhas:
		var a: AABB = base * (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
		caixa = a if primeira else caixa.merge(a)
		primeira = false
	return caixa


func _montar_porta(p: Dictionary) -> void:
	var piv: Node3D = p["piv"]
	var malhas: Array = piv.find_children("*", "MeshInstance3D", true, false)
	var caixa := _caixa_de(malhas, Transform3D.IDENTITY)
	var corpo := AnimatableBody3D.new()
	corpo.collision_layer = CAMADA_PORTA
	corpo.collision_mask = 0
	corpo.set_meta("interativo", self)
	corpo.set_meta("porta", p)
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(caixa.size.x, 0.1), maxf(caixa.size.y, 0.1), maxf(caixa.size.z, 0.06))
	forma.shape = box
	forma.position = caixa.get_center()
	corpo.add_child(forma)
	# fica fora da dobradiça e é levado a cada quadro físico: assim o motor de física sabe que ela
	# girou (e empurra quem estiver no caminho)
	add_child(corpo)
	corpo.global_transform = piv.global_transform
	p["corpo"] = corpo
	p["s"] = 1.0 if caixa.get_center().x >= 0.0 else -1.0  # para que lado a folha sai da dobradiça
	p["largura"] = caixa.size.x
	p["ang"] = 0.0
	p["alvo"] = 0.0
	p["longe"] = 0.0
	p["solta"] = false


func _montar_objeto(i: int, no: Node3D, id: String) -> Dictionary:
	var def: Dictionary = TIPOS[id]
	var d: Dictionary = construtor.pecas[i]
	var caixa := Catalogo.aabb(id, construtor._esc(d))
	var corpo := RigidBody3D.new()
	corpo.name = "Obj_%s_%d" % [id, i]
	corpo.collision_layer = CAMADA_OBJETO
	corpo.collision_mask = 1 | CAMADA_OBJETO | CAMADA_PORTA
	corpo.mass = def["massa"]
	corpo.physics_material_override = _fisica_rodinha if def.get("rodinha", false) else _fisica_mat
	corpo.linear_damp = 1.2 if def.get("rodinha", false) else 0.1
	corpo.angular_damp = 1.5 if def.get("rodinha", false) else 0.3
	corpo.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	corpo.freeze = true
	corpo.continuous_cd = def["massa"] < 1.0  # coisa leve e rápida não atravessa a parede
	corpo.set_meta("interativo", self)
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# caixa fina demais (teclado) atravessa o chão e treme: mínimo de 6 cm, com a base no lugar certo
	box.size = Vector3(maxf(caixa.size.x, 0.06), maxf(caixa.size.y, 0.06), maxf(caixa.size.z, 0.06))
	forma.shape = box
	forma.position = Vector3(caixa.get_center().x, caixa.position.y + box.size.y * 0.5, caixa.get_center().z)
	corpo.add_child(forma)
	add_child(corpo)
	corpo.global_transform = no.global_transform
	var o := {"i": i, "no": no, "corpo": corpo, "def": def, "acordado": false, "parado": 0.0,
		"mexeu": false, "quebrou": false, "base": caixa.position.y, "raio": Vector2(caixa.size.x, caixa.size.z).length() * 0.5,
		"inicio": no.global_position, "pegada": Vector2(caixa.size.x, caixa.size.z) * 1.15 + Vector2(0.08, 0.08),
		"centro": caixa.get_center(), "meia_alt": caixa.size.y * 0.5, "caixa": caixa, "casa": no.global_transform}
	corpo.set_meta("objeto", o)
	return o


# ------------------------------------------------------------------ sombras (manchinha embaixo)
## Uma MultiMesh só (1 desenho) com uma mancha suave embaixo de cada objeto. Parado, a mancha não
## muda; acordado, um raio para baixo por quadro acha onde ela cai (mesa ou chão).
const SHADER_MANCHA := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
void vertex() { COLOR = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float d = length(max(p - 0.45, vec2(0.0))) / 0.55;
	float a = 1.0 - smoothstep(0.0, 1.0, d);
	ALBEDO = vec3(0.16, 0.13, 0.2);
	ALPHA = a * a * COLOR.r;
}
"""
var _manchas: MultiMeshInstance3D


func _montar_manchas() -> void:
	if _objetos.is_empty():
		return
	if sombras:
		for o in _objetos:
			sombras.soltas[o["i"]] = true
		sombras._versao_feita = -1  # tira as sombras paradas deles (uma vez, ao entrar no teste)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	mm.mesh = plano
	mm.instance_count = _objetos.size()
	_manchas = MultiMeshInstance3D.new()
	_manchas.name = "Manchas"
	_manchas.multimesh = mm
	_manchas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SHADER_MANCHA
	_manchas.material_override = mat
	add_child(_manchas)
	for k in _objetos.size():
		_objetos[k]["k"] = k
		_mover_mancha(_objetos[k], false)


## Põe a mancha do objeto no apoio embaixo dele. com_raio: procura o apoio (objeto se mexendo).
func _mover_mancha(o: Dictionary, com_raio: bool) -> void:
	if _manchas == null:
		return
	var corpo: RigidBody3D = o["corpo"]
	var tam: Vector2 = o["pegada"]
	var centro: Vector3 = corpo.global_transform * o["centro"]
	var apoio := corpo.global_position.y + float(o["base"])
	if com_raio:
		var q := PhysicsRayQueryParameters3D.create(centro, centro + Vector3.DOWN * 4.0, 1, [corpo.get_rid()])
		if is_instance_valid(jogador):
			q.exclude = [corpo.get_rid(), jogador.get_rid()]
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		apoio = r["position"].y if not r.is_empty() else centro.y - 4.0
	var altura := maxf(centro.y - float(o["meia_alt"]) - apoio, 0.0)
	var forca := 0.5 * clampf(1.0 - altura / 1.2, 0.0, 1.0) if (o["no"] as Node3D).visible else 0.0
	var giro := Basis(Vector3.UP, corpo.global_rotation.y)
	var esc := 1.0 + altura * 0.4  # mais longe do chão: mancha maior e mais clara
	var t := Transform3D(giro.scaled(Vector3(tam.x * esc, 1.0, tam.y * esc)), Vector3(centro.x, apoio + 0.006, centro.z))
	_manchas.multimesh.set_instance_transform(o["k"], t)
	_manchas.multimesh.set_instance_custom_data(o["k"], Color(forca, 0, 0, 0))


# ------------------------------------------------------------------ lote dos que já pararam
## Objeto que mexeu e parou de novo volta a ser desenhado junto com os outros parados (uma malha por
## material), senão cada monitor derrubado custaria 4 desenhos para sempre.
var _membros: Dictionary = {}  # chave (material + formato) -> [MeshInstance3D, ...]
var _lotes_parados: Dictionary = {}  # chave -> MeshInstance3D
var _chaves_sujas: Dictionary = {}


static func _chave_malha(mi: MeshInstance3D) -> String:
	var arr := mi.mesh.surface_get_arrays(0)
	var formato := ""
	for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		formato += "1" if arr[k] != null and arr[k].size() > 0 else "0"
	return "%d_%s_%d" % [mi.material_override.get_instance_id(), formato, mi.mesh.get_surface_count()]


func _juntar_parado(o: Dictionary, juntar: bool) -> void:
	if o.get("no_lote", false) == juntar:
		return
	o["no_lote"] = juntar
	for f in (o["no"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		var mi := f as MeshInstance3D
		if mi.mesh == null or mi.material_override == null or mi.has_meta("agrupada"):
			continue
		if juntar and not mi.visible:
			continue
		var chave := _chave_malha(mi)
		if not _membros.has(chave):
			_membros[chave] = []
		if juntar:
			_membros[chave].append(mi)
			mi.visible = false
			mi.set_meta("junto", true)
		elif mi.has_meta("junto"):
			_membros[chave].erase(mi)
			mi.visible = true
			mi.remove_meta("junto")
		_chaves_sujas[chave] = true
	if not _chaves_sujas.is_empty():
		_refazer_lotes_parados.call_deferred()


func _refazer_lotes_parados() -> void:
	for chave in _chaves_sujas:
		var lista: Array = _membros.get(chave, [])
		var lote: MeshInstance3D = _lotes_parados.get(chave)
		var st: SurfaceTool = null
		var mat: Material = null
		for mi in lista:
			if not is_instance_valid(mi):
				continue
			if st == null:
				st = SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				mat = (mi as MeshInstance3D).material_override
			for sup in (mi as MeshInstance3D).mesh.get_surface_count():
				st.append_from((mi as MeshInstance3D).mesh, sup, (mi as MeshInstance3D).global_transform)
		if st == null:
			if lote:
				lote.queue_free()
				_lotes_parados.erase(chave)
			continue
		if lote == null:
			lote = MeshInstance3D.new()
			lote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lote.material_override = mat
			add_child(lote)
			_lotes_parados[chave] = lote
		lote.mesh = st.commit()
	_chaves_sujas.clear()


# ------------------------------------------------------------------ acordar / dormir
func _acordar(o: Dictionary) -> void:
	if o["acordado"]:
		o["parado"] = 0.0
		return
	if not o["mexeu"]:
		construtor.soltar_malhas(o["no"])
		o["mexeu"] = true
		_refazer[o["i"]] = true
	_juntar_parado(o, false)
	var corpo: RigidBody3D = o["corpo"]
	corpo.freeze = false
	corpo.sleeping = false
	o["acordado"] = true
	o["parado"] = 0.0
	o["vida"] = 0.0
	_acordados.append(o)
	if o["def"].get("rodinha", false):
		corpo.axis_lock_angular_x = true
		corpo.axis_lock_angular_z = true
	while _acordados.size() > MAX_ACORDADOS:
		_dormir(_acordados[0])


func _dormir(o: Dictionary) -> void:
	var corpo: RigidBody3D = o["corpo"]
	corpo.linear_velocity = Vector3.ZERO
	corpo.angular_velocity = Vector3.ZERO
	corpo.freeze = true
	o["acordado"] = false
	_acordados.erase(o)
	(o["no"] as Node3D).global_transform = corpo.global_transform
	_mover_mancha(o, true)
	_juntar_parado(o, true)


## Tiro (ou facada) acertou um corpo deste sistema. Devolve true se apagou uma tela.
func levar_tiro(col: Object, ponto: Vector3, dir: Vector3, dano: float) -> bool:
	if col.has_meta("porta"):
		_empurrar_porta(col.get_meta("porta"), dir, true)
		return false
	if not col.has_meta("objeto"):
		return false
	var o: Dictionary = col.get_meta("objeto")
	reacoes.abalar(ponto, 0.6)
	_acordar(o)
	var corpo: RigidBody3D = o["corpo"]
	# coisa leve voa mais rápido que coisa pesada, mas a pesada também sai do lugar
	var impulso := dir.normalized() * dano * FORCA_TIRO * pow(corpo.mass, 0.4)
	impulso.y += impulso.length() * 0.25  # um pouco para cima: voa em vez de só escorregar
	if o["def"].get("rodinha", false) and impulso.length() > 18.0:
		corpo.axis_lock_angular_x = false  # tiro forte derruba a cadeira
		corpo.axis_lock_angular_z = false
	corpo.apply_impulse(impulso, ponto - corpo.global_position)
	_limitar(corpo)
	if o["def"].get("vaso", false) and not o["quebrou"]:
		o["dano"] = float(o.get("dano", 0.0)) + dano
		if o["dano"] >= VIDA_VASO:
			_quebrar_vaso(o, dir)
		return false
	if o["def"].get("tela", false) and not o["quebrou"]:
		o["quebrou"] = true
		(o["no"] as Node3D).set_meta("tela_apagada", true)  # a luz dela some (telas.gd)
		for mi in (o["no"] as Node3D).find_children("*", "MeshInstance3D", true, false):
			if mi.has_meta("tela"):
				(mi as MeshInstance3D).material_override = _mat_quebrada
		return true
	return false


## O vaso se despedaça e a planta cai no chão. Ela para de ser um corpo: não rola nem segura tiro.
func _quebrar_vaso(o: Dictionary, dir: Vector3) -> void:
	_acordar(o)
	_acordados.erase(o)
	o["quebrou"] = true
	o["acordado"] = false
	var corpo: RigidBody3D = o["corpo"]
	corpo.freeze = true
	corpo.collision_layer = 0
	corpo.collision_mask = 0
	_objetos.erase(o)
	corpo.queue_free()
	_mover_mancha(o, true)
	reacoes.quebrar_vaso(o["no"], dir)


## Explosão (Biatrix): empurra tudo no raio para longe do centro e abre as portas.
func explosao(ponto: Vector3, raio: float, dano: float) -> void:
	if reacoes:
		reacoes.explosao(ponto, raio)
	for o in _objetos.duplicate():
		var corpo: RigidBody3D = o["corpo"]
		var centro: Vector3 = corpo.global_position + Vector3.UP * 0.3
		var dist := centro.distance_to(ponto)
		if dist > raio:
			continue
		if o["def"].get("vaso", false):
			if not o["quebrou"]:
				_quebrar_vaso(o, centro - ponto)
			continue
		_acordar(o)
		var dir := (centro - ponto).normalized() if dist > 0.05 else Vector3.UP
		dir.y = maxf(dir.y, 0.35)
		# velocidade (não força): até 9 m/s no centro para o leve, menos para o pesado
		var vel := 9.0 * (1.0 - dist / raio) * clampf(dano / 240.0, 0.3, 1.5) / maxf(1.0, sqrt(corpo.mass * 0.5))
		corpo.linear_velocity += dir.normalized() * vel
		if o["def"].get("rodinha", false):
			corpo.axis_lock_angular_x = false
			corpo.axis_lock_angular_z = false
		corpo.angular_velocity += Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
		_limitar(corpo)
	for p in _portas:
		var piv: Node3D = p["piv"]
		if piv.global_position.distance_to(ponto) < raio:
			_empurrar_porta(p, piv.global_position - ponto, true)


static func _limitar(corpo: RigidBody3D) -> void:
	if corpo.linear_velocity.length() > VEL_MAX:
		corpo.linear_velocity = corpo.linear_velocity.normalized() * VEL_MAX


# ------------------------------------------------------------------ portas
## Abre a porta para o lado para onde "dir" aponta (o lado oposto de quem empurra).
func _empurrar_porta(p: Dictionary, dir: Vector3, com_tiro: bool) -> void:
	var no: Node3D = p["no"]
	var z := (no.global_transform.basis.inverse() * dir).z  # para que lado da parede vai
	if absf(z) < 0.01:
		return
	var lado := signf(z)
	# folha na direção (s, 0, 0) girada por a vai para z = -s·sen(a): sen(a) com o sinal de -lado·s
	var alvo := -lado * float(p["s"]) * PORTA_ABERTA
	if p["alvo"] != 0.0 and signf(p["alvo"]) != signf(alvo) and absf(p["ang"]) > 20.0 and not com_tiro:
		return  # já está aberta para o outro lado: deixa passar
	if not p["solta"]:
		construtor.soltar_malhas(p["piv"])
		p["solta"] = true
	p["alvo"] = alvo
	p["longe"] = 0.0
	if com_tiro:
		p["ang"] = clampf(p["ang"] + signf(alvo) * 25.0, -PORTA_ABERTA, PORTA_ABERTA)  # tranco na hora


func _portas_fisica(delta: float) -> void:
	var quem: Array = []
	if is_instance_valid(jogador):
		quem.append(jogador)
	for e in empurradores:
		if is_instance_valid(e):
			quem.append(e)
	for p in _portas:
		var no: Node3D = p["no"]
		var piv: Node3D = p["piv"]
		var perto := false
		for corpo in quem:
			var pe: Vector3 = corpo.global_position
			if pe.distance_squared_to(piv.global_position) >= 9.0:
				continue
			var vel: Vector3 = corpo.velocity
			var inv := no.global_transform.affine_inverse()
			var loc := inv * pe
			var vloc := no.global_transform.basis.inverse() * vel
			var x0: float = piv.position.x
			var x1: float = x0 + float(p["s"]) * float(p["largura"])
			var dentro := loc.x > minf(x0, x1) - 0.3 and loc.x < maxf(x0, x1) + 0.3 and loc.y > piv.position.y - 1.0 and loc.y < piv.position.y + 2.5
			var dz := loc.z - piv.position.z
			perto = perto or (dentro and absf(dz) < 1.8)
			# andando contra a porta (ou colado nela): abre para o outro lado
			if dentro and absf(dz) < 1.25 and (dz * vloc.z < -0.3 or absf(dz) < 0.5):
				_empurrar_porta(p, no.global_transform.basis * Vector3(0, 0, -signf(dz)), false)
		if perto:
			p["longe"] = 0.0
		elif p["alvo"] != 0.0:
			p["longe"] += delta
			if p["longe"] > PORTA_ESPERA:
				p["alvo"] = 0.0
		var ang: float = p["ang"]
		var alvo: float = p["alvo"]
		if is_equal_approx(ang, alvo):
			continue
		var vel_g := PORTA_VEL_ABRIR if absf(alvo) > absf(ang) else PORTA_VEL_FECHAR
		ang = move_toward(ang, alvo, vel_g * delta)
		p["ang"] = ang
		piv.rotation.y = deg_to_rad(ang)
		(p["corpo"] as AnimatableBody3D).global_transform = piv.global_transform


# ------------------------------------------------------------------ cada quadro
func _physics_process(delta: float) -> void:
	if construtor == null:
		return
	_portas_fisica(delta)
	# jogador andando por cima/contra: empurra (cadeira rola, lixeira tomba)
	if is_instance_valid(jogador):
		var pe := jogador.global_position
		var v := Vector2(jogador.velocity.x, jogador.velocity.z)
		if v.length() > 0.5:
			for o in _objetos:
				var corpo: RigidBody3D = o["corpo"]
				var cp := corpo.global_position
				var base: float = cp.y + float(o["base"])
				if base > pe.y + ALTURA_CHUTE or base < pe.y - 0.6:
					continue
				var d := Vector2(cp.x - pe.x, cp.z - pe.z)
				var alcance: float = float(o["raio"]) + 0.4
				if d.length_squared() > alcance * alcance:
					continue
				# só o que está na frente (para onde ele anda)
				if d.dot(v) <= 0.0:
					continue
				_acordar(o)
				var fora := d.normalized() if d.length() > 0.01 else v.normalized()
				var dir := (fora + v.normalized()).normalized()
				var rapido := maxf(v.length() * 1.15, 1.6)
				var atual := Vector2(corpo.linear_velocity.x, corpo.linear_velocity.z)
				if atual.dot(dir) < rapido:
					corpo.linear_velocity = Vector3(dir.x * rapido, corpo.linear_velocity.y, dir.y * rapido)
				if o["def"].get("rodinha", false):
					corpo.angular_velocity.y += randf_range(-3.0, 3.0)  # gira no eixo enquanto rola
	# segue os corpos e congela quem parou
	for k in range(_acordados.size() - 1, -1, -1):
		var o: Dictionary = _acordados[k]
		var corpo: RigidBody3D = o["corpo"]
		(o["no"] as Node3D).global_transform = corpo.global_transform
		_mover_mancha(o, true)
		if corpo.global_position.y < float(o["inicio"].y) - 30.0:
			_dormir(o)  # caiu do mapa
			(o["no"] as Node3D).visible = false
			continue
		o["vida"] = float(o.get("vida", 0.0)) + delta
		if o["vida"] > TEMPO_MAX_ACORDADO and corpo.linear_velocity.length() < 1.0:
			_dormir(o)  # tremendo sem parar (preso entre coisas): congela assim mesmo
			continue
		if corpo.linear_velocity.length() < 0.08 and corpo.angular_velocity.length() < 0.15:
			o["parado"] += delta
			if o["parado"] > PARADO_PARA_DORMIR:
				_dormir(o)
		else:
			o["parado"] = 0.0
