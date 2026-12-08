class_name Atirador
extends Node3D
## Armas do jogador: tiro hitscan, recuo, dispersão, mira (ADS), recarga, troca e faca.
## Também cuida da "sensação" do tiro: arma na mão com chute e balanço, clarão no cano,
## tremor de tela, marcas de bala, partículas, rastros, números de dano, sons e hitstop.
## Tudo leve: sem sombras, poucas partículas e objetos reaproveitados (pools).

signal arma_trocada
## tipo: "corpo", "cabeca" ou "morte"
signal acertou(tipo: String, dano: int)

const POS_QUADRIL := Vector3(0.17, -0.16, -0.36)
const POS_MIRA := Vector3(0.0, -0.052, -0.26)
const ESCALA_MAO := 0.75
const FOV_NORMAL := 80.0
const FOV_MIRA := 58.0
const TEMPO_MIRA := 0.14
const TEMPO_TROCA := 0.3
const FACA_DANO := 150.0
const FACA_ALCANCE := 2.2
const FACA_ESPERA := 0.6
const COR_SANGUE := Color("#E8243B")

var jogador: Jogador
var armas: Array = []
var municao: Array = []
var indice := 0
var bloqueado := false
var municao_infinita := false

var mira_t := 0.0
var bloom := 0.0
var recarregando := false
var abates := 0
var ultimo_dano := 0
var ultimo_cabeca := false

var _cooldown := 0.0
var _buffer := 0.0
var _gatilho_antes := false
var _tempo_recarga := 0.0
var _trocando := 0.0
var _faca_cd := 0.0
var _faca_anim := 0.0
var _trauma := 0.0
var _kick := 0.0
var _kick_lado := 0.0
var _sway := Vector2.ZERO
var _bob := 0.0
var _t := 0.0
var _ruido := FastNoiseLite.new()
var _tiro_n := 0

var _modelo: Node3D
var _cano: Marker3D
var _flash: MeshInstance3D
var _luz: OmniLight3D
var _flash_t := 0.0

var _efeitos: Node3D
var _particulas: Array[CPUParticles3D] = []
var _part_i := 0
var _marcas: Array[MeshInstance3D] = []
var _marca_i := 0
var _mat_marca: StandardMaterial3D
var _mat_poca: StandardMaterial3D
var _tracos: Array[MeshInstance3D] = []
var _tracos_t: Array[float] = []
var _traco_i := 0
var _sons: Array[AudioStreamPlayer] = []
var _som_i := 0
var _streams: Dictionary = {}


func configurar(p_jogador: Jogador) -> void:
	jogador = p_jogador


func _ready() -> void:
	_ruido.frequency = 2.0
	armas = Armas.carregar()
	for a in armas:
		municao.append({"pente": a["pente"], "reserva": a["reserva"]})

	_cano = Marker3D.new()
	_criar_flash()
	_cano.add_child(_flash)
	_criar_efeitos()
	for i in 8:
		var s := AudioStreamPlayer.new()
		add_child(s)
		_sons.append(s)
	_montar_modelo()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(_efeitos):
		_efeitos.queue_free()
	if jogador and is_instance_valid(jogador.camera):
		jogador.camera.fov = FOV_NORMAL
		jogador.camera.h_offset = 0.0
		jogador.camera.v_offset = 0.0


func arma() -> Dictionary:
	return armas[indice]


func pente() -> int:
	return municao[indice]["pente"]


func reserva() -> int:
	return municao[indice]["reserva"]


## Dispersão atual em graus (o HUD usa para abrir a mira).
func dispersao() -> float:
	var a := arma()
	var d := lerpf(a["disp_quadril"], a["disp_mira"], mira_t) + bloom
	if jogador:
		d += jogador.movendo() * 1.2 * (1.0 - mira_t)
		if not jogador.is_on_floor() and not jogador.voando:
			d += 2.0
	return d


# ------------------------------------------------------------------ entrada
func _unhandled_input(event: InputEvent) -> void:
	if bloqueado:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_sway += event.relative
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			trocar_para((indice + armas.size() - 1) % armas.size())
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			trocar_para((indice + 1) % armas.size())
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				recarregar()
			KEY_F:
				facada()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				var i: int = event.keycode - KEY_1
				if i < armas.size():
					trocar_para(i)


func trocar_para(i: int) -> void:
	if i == indice and _modelo != null:
		return
	indice = clampi(i, 0, armas.size() - 1)
	recarregando = false
	bloom = 0.0
	_trocando = TEMPO_TROCA
	_cooldown = maxf(_cooldown, TEMPO_TROCA * 0.6)
	_tocar("troca", 0.9)
	_montar_modelo()
	arma_trocada.emit()


## Chamado quando o painel muda o tamanho do pente.
func ajustar_municao() -> void:
	for i in armas.size():
		municao[i]["pente"] = mini(municao[i]["pente"], int(armas[i]["pente"]))


func recarregar() -> void:
	var a := arma()
	var m: Dictionary = municao[indice]
	if recarregando or _trocando > 0.0 or m["pente"] >= int(a["pente"]):
		return
	if m["reserva"] <= 0 and not municao_infinita:
		return
	recarregando = true
	_tempo_recarga = float(a["recarga"])
	_tocar("recarga_sai")


func _terminar_recarga_passo() -> void:
	var a := arma()
	var m: Dictionary = municao[indice]
	var falta: int = int(a["pente"]) - m["pente"]
	var qtd := 1 if a["por_cartucho"] else falta
	if not municao_infinita:
		qtd = mini(qtd, m["reserva"])
		m["reserva"] -= qtd
	m["pente"] += qtd
	_tocar("recarga_entra")
	if a["por_cartucho"] and m["pente"] < int(a["pente"]) and (m["reserva"] > 0 or municao_infinita):
		_tempo_recarga = float(a["recarga"])
	else:
		recarregando = false


# ------------------------------------------------------------------- loop
func _process(delta: float) -> void:
	if jogador == null:
		return
	# delta "de verdade", para o hitstop não congelar as animações da arma
	var real := delta / maxf(Engine.time_scale, 0.001)
	_t += real
	_cooldown -= delta
	_buffer -= real
	_faca_cd -= delta
	_trocando = maxf(_trocando - delta, 0.0)
	bloom = move_toward(bloom, 0.0, delta * 5.0)

	var a := arma()
	var ativo := not bloqueado and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var gatilho := ativo and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var mirar := ativo and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and _trocando <= 0.0
	if gatilho and not _gatilho_antes:
		_buffer = 0.12
	_gatilho_antes = gatilho

	if recarregando:
		_tempo_recarga -= delta
		# escopeta: atirar interrompe a recarga cartucho a cartucho
		if a["por_cartucho"] and _buffer > 0.0 and pente() > 0:
			recarregando = false
		elif _tempo_recarga <= 0.0:
			_terminar_recarga_passo()

	if not recarregando and _trocando <= 0.0 and _cooldown <= 0.0:
		var quer := _buffer > 0.0 if a["modo"] == "semi" else gatilho
		if quer:
			_buffer = 0.0
			if pente() > 0:
				_disparar()
			else:
				_tocar("vazio")
				_cooldown = 0.25
				recarregar()

	# mira
	mira_t = move_toward(mira_t, 1.0 if mirar and not recarregando else 0.0, delta / TEMPO_MIRA)
	var suave := mira_t * mira_t * (3.0 - 2.0 * mira_t)
	jogador.camera.fov = lerpf(FOV_NORMAL, FOV_MIRA, suave)
	jogador.mult_vel = lerpf(1.0, 0.6, mira_t)

	# recuo volta sozinho
	jogador.recuo = jogador.recuo.lerp(Vector2.ZERO, 1.0 - exp(-float(a["recuperacao"]) * delta))

	_animar_modelo(real, suave)
	_atualizar_tremor(real)
	_atualizar_efeitos(real)


# ------------------------------------------------------------------- tiro
func _disparar() -> void:
	var a := arma()
	_cooldown = 60.0 / maxf(float(a["rpm"]), 1.0)
	municao[indice]["pente"] -= 1
	_tiro_n += 1

	var cam := jogador.camera
	var origem := cam.global_position
	var base := cam.global_transform.basis
	var disp := deg_to_rad(dispersao())
	var alvos: Dictionary = {}
	var primeiro_ponto: Variant = null
	var bagos := maxi(int(a["bagos"]), 1)
	for b in bagos:
		var ang := sqrt(randf()) * disp
		var phi := randf() * TAU
		var dir := (base * Vector3(sin(ang) * cos(phi), sin(ang) * sin(phi), -cos(ang))).normalized()
		var ponto := _raio(origem, dir, float(a["alcance"]), float(a["dano"]), int(a["penetracao"]), alvos, b < 4)
		if primeiro_ponto == null:
			primeiro_ponto = ponto
		if b == 0 and (_tiro_n % 3 == 1 or bagos > 1):
			_traco(_cano.global_position, ponto)

	if float(a["explosao"]) > 0.0 and primeiro_ponto != null:
		_explodir(primeiro_ponto, float(a["explosao"]), float(a["dano"]), alvos)

	# aplica o dano somado por boneco (escopeta soma os bagos num número só)
	var matou_cabeca := false
	for boneco in alvos:
		var info: Dictionary = alvos[boneco]
		var dano: float = info["dano"]
		var matou: bool = boneco.levar_dano(dano)
		ultimo_dano = int(dano)
		ultimo_cabeca = info["cabeca"]
		_numero_dano(info["ponto"], int(dano), info["cabeca"], matou)
		if matou:
			abates += 1
			_sangue(info["ponto"], 40, 1.6)
			_poca(boneco.global_position)
			_tocar("morte")
			acertou.emit("morte", int(dano))
			if info["cabeca"]:
				matou_cabeca = true
		else:
			_tocar("cabeca" if info["cabeca"] else "acerto", 1.0, -4.0)
			acertou.emit("cabeca" if info["cabeca"] else "corpo", int(dano))
	if matou_cabeca:
		_hitstop(0.05)

	# recuo e sensação
	var reducao := lerpf(1.0, 0.6, mira_t)
	jogador.recuo.x += deg_to_rad(float(a["recuo_v"]) * reducao)
	jogador.recuo.y += deg_to_rad(randf_range(-1.0, 1.0) * float(a["recuo_h"]) * reducao)
	bloom = minf(bloom + float(a["bloom"]), 4.0)
	_kick += float(a["chute"])
	_kick_lado = randf_range(-1.0, 1.0)
	_trauma = minf(_trauma + float(a["tremor"]) * lerpf(1.0, 0.6, mira_t), 1.0)
	_flash_t = 0.04
	_flash.rotation.z = randf() * TAU
	var esc := 0.7 + float(a["dano"]) * float(a["bagos"]) / 250.0
	_flash.scale = Vector3.ONE * clampf(esc, 0.7, 2.2) * randf_range(0.85, 1.15)
	_tocar(String(a["som"]), randf_range(0.95, 1.05))


## Lança um raio. Devolve o ponto final. Acertos em bonecos vão para "alvos".
func _raio(origem: Vector3, dir: Vector3, alcance: float, dano: float, penetra: int, alvos: Dictionary, com_efeito: bool) -> Vector3:
	var espaco := get_world_3d().direct_space_state
	var excluir: Array[RID] = [jogador.get_rid()]
	var fim := origem + dir * alcance
	for passo in penetra + 1:
		var q := PhysicsRayQueryParameters3D.create(origem, fim, 0xFFFFFFFF, excluir)
		var r := espaco.intersect_ray(q)
		if r.is_empty():
			return fim
		var col: Object = r["collider"]
		if col and col.has_meta("boneco"):
			var boneco: Boneco = col.get_meta("boneco")
			var cabeca: bool = col.get_meta("parte") == "cabeca"
			var d := dano * (2.0 if cabeca else 1.0)
			if not alvos.has(boneco):
				alvos[boneco] = {"dano": 0.0, "cabeca": false, "ponto": r["position"]}
			alvos[boneco]["dano"] += d
			alvos[boneco]["cabeca"] = alvos[boneco]["cabeca"] or cabeca
			if com_efeito:
				_sangue(r["position"], 14 if cabeca else 8, 1.0)
			excluir.append_array(boneco.corpos_rids())
			origem = r["position"]
			dano *= 0.5
		else:
			if com_efeito:
				_poeira(r["position"], r["normal"])
				_marca(r["position"], r["normal"])
			return r["position"]
	return fim


func _explodir(ponto: Vector3, raio: float, dano: float, alvos: Dictionary) -> void:
	_trauma = minf(_trauma + 0.35, 1.0)
	_tocar("explosao", randf_range(0.95, 1.05))
	var p := _proxima_particula()
	p.global_position = ponto
	p.color = Color("#F7E7A1")
	p.amount = 40
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.restart()
	for b in get_tree().get_nodes_in_group("bonecos"):
		var boneco := b as Boneco
		if boneco == null or alvos.has(boneco) or boneco.morto or not boneco.is_visible_in_tree():
			continue
		var dist := boneco.centro().distance_to(ponto)
		if dist <= raio:
			alvos[boneco] = {"dano": dano * (1.0 - 0.5 * dist / raio), "cabeca": false, "ponto": boneco.centro()}


func facada() -> void:
	if _faca_cd > 0.0 or jogador == null:
		return
	_faca_cd = FACA_ESPERA
	_faca_anim = 1.0
	recarregando = false
	_tocar("faca", randf_range(0.95, 1.08))
	var cam := jogador.camera
	var dir := -cam.global_transform.basis.z
	var espaco := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + dir * FACA_ALCANCE, 0xFFFFFFFF, [jogador.get_rid()])
	var r := espaco.intersect_ray(q)
	if r.is_empty():
		return
	var col: Object = r["collider"]
	if col and col.has_meta("boneco"):
		var boneco: Boneco = col.get_meta("boneco")
		var matou := boneco.levar_dano(FACA_DANO)
		_sangue(r["position"], 20, 1.2)
		_numero_dano(r["position"], int(FACA_DANO), false, matou)
		_trauma = minf(_trauma + 0.25, 1.0)
		ultimo_dano = int(FACA_DANO)
		ultimo_cabeca = false
		if matou:
			abates += 1
			_poca(boneco.global_position)
			_tocar("morte")
			acertou.emit("morte", int(FACA_DANO))
			_hitstop(0.06)
		else:
			_tocar("acerto")
			acertou.emit("corpo", int(FACA_DANO))
	else:
		_poeira(r["position"], r["normal"])


func _hitstop(dur: float) -> void:
	Engine.time_scale = 0.05
	get_tree().create_timer(dur, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


# ------------------------------------------------------------ arma na mão
func _montar_modelo() -> void:
	if _modelo:
		_modelo.queue_free()
	_modelo = Node3D.new()
	_modelo.name = "ArmaNaMao"
	_modelo.scale = Vector3.ONE * ESCALA_MAO
	add_child(_modelo)
	var a := arma()
	var cor := Color(String(a["cor"]))
	var escuro := Color("#4A4E57")
	var preto := Color("#2B2D31")
	var cano_z := -0.3
	match String(a["id"]):
		"pistola":
			_caixa(Vector3(0.05, 0.065, 0.2), Vector3(0, 0, -0.06), cor)
			_caixa(Vector3(0.045, 0.13, 0.055), Vector3(0, -0.08, 0.02), escuro, -0.25)
			_caixa(Vector3(0.012, 0.02, 0.012), Vector3(0, 0.042, -0.15), preto)
			cano_z = -0.17
		"smg":
			_caixa(Vector3(0.06, 0.085, 0.3), Vector3(0, 0, -0.08), cor)
			_caixa(Vector3(0.03, 0.03, 0.12), Vector3(0, 0.01, -0.29), escuro)
			_caixa(Vector3(0.04, 0.16, 0.05), Vector3(0, -0.11, -0.1), escuro)
			_caixa(Vector3(0.045, 0.11, 0.05), Vector3(0, -0.08, 0.04), escuro, -0.2)
			_caixa(Vector3(0.012, 0.03, 0.012), Vector3(0, 0.055, -0.2), preto)
			cano_z = -0.35
		"escopeta":
			_caixa(Vector3(0.07, 0.08, 0.36), Vector3(0, 0, -0.04), cor)
			_caixa(Vector3(0.045, 0.045, 0.32), Vector3(0, 0.02, -0.38), escuro)
			_caixa(Vector3(0.06, 0.05, 0.14), Vector3(0, -0.035, -0.32), Color("#C98F5A"))
			_caixa(Vector3(0.05, 0.12, 0.06), Vector3(0, -0.08, 0.08), escuro, -0.25)
			_caixa(Vector3(0.012, 0.025, 0.012), Vector3(0, 0.055, -0.5), preto)
			cano_z = -0.55
		"escopta":
			_modelo.add_child(ModeloEscopta.criar())
			cano_z = ModeloEscopta.CANO_Z
		"rifle":
			_caixa(Vector3(0.06, 0.095, 0.42), Vector3(0, 0, -0.08), cor)
			_caixa(Vector3(0.03, 0.03, 0.18), Vector3(0, 0.01, -0.37), escuro)
			_caixa(Vector3(0.04, 0.18, 0.06), Vector3(0, -0.12, -0.1), escuro, 0.15)
			_caixa(Vector3(0.05, 0.1, 0.16), Vector3(0, -0.02, 0.18), escuro)
			_caixa(Vector3(0.03, 0.035, 0.08), Vector3(0, 0.065, -0.05), preto)
			cano_z = -0.46
		"cacabug":
			_caixa(Vector3(0.12, 0.12, 0.38), Vector3(0, -0.01, -0.06), cor)
			_caixa(Vector3(0.08, 0.08, 0.16), Vector3(0, 0, -0.32), escuro)
			_caixa(Vector3(0.1, 0.1, 0.02), Vector3(0, 0, -0.38), Color("#A8E6C3"), 0.0, true)
			_caixa(Vector3(0.1, 0.1, 0.02), Vector3(0, 0, -0.27), Color("#A8E6C3"), 0.0, true)
			_caixa(Vector3(0.05, 0.12, 0.06), Vector3(0, -0.1, 0.04), escuro, -0.2)
			_caixa(Vector3(0.016, 0.03, 0.016), Vector3(0, 0.07, -0.2), preto)
			cano_z = -0.42
		_:
			_caixa(Vector3(0.06, 0.08, 0.3), Vector3(0, 0, -0.08), cor)
	if _cano.get_parent():
		_cano.get_parent().remove_child(_cano)
	_cano.position = Vector3(0, 0.01, cano_z)
	_modelo.add_child(_cano)
	_modelo.position = POS_QUADRIL + Vector3(0, -0.3, 0)


func _caixa(t: Vector3, p: Vector3, cor: Color, inclina: float = 0.0, brilha: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = t
	mi.mesh = m
	mi.position = p
	mi.rotation.x = inclina
	mi.material_override = Catalogo.material(cor, brilha)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_modelo.add_child(mi)


func _animar_modelo(dt: float, suave: float) -> void:
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-16.0 * dt))
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * dt))
	var mov := jogador.movendo() if jogador.is_on_floor() else 0.0
	_bob += dt * (6.0 + 5.0 * mov) * maxf(mov, 0.0)
	var mult := 1.0 - suave * 0.85
	var bob := Vector3(sin(_bob) * 0.012, -absf(cos(_bob)) * 0.01, 0) * mov * mult
	var respira := Vector3(0, sin(_t * 1.6) * 0.002, 0) * mult
	var sway := Vector3(-_sway.x, _sway.y, 0) * 0.00012 * mult
	var pos := POS_QUADRIL.lerp(POS_MIRA, suave) + bob + respira + sway
	pos.z += _kick
	pos.x += _kick * _kick_lado * 0.2
	var rot := Vector3(_kick * 3.0, -_sway.x * 0.0008 * mult, _kick * _kick_lado * 0.5)
	if recarregando:
		pos.y -= 0.06
		rot.x -= 0.5
		rot.z += 0.4
	if _trocando > 0.0:
		pos.y -= 0.3 * (_trocando / TEMPO_TROCA)
	if _faca_anim > 0.0:
		_faca_anim = maxf(_faca_anim - dt * 4.0, 0.0)
		var k := sin(_faca_anim * PI)
		pos += Vector3(-0.12, 0.02, -0.15) * k
		rot.y += 0.8 * k
	_modelo.position = _modelo.position.lerp(pos, 1.0 - exp(-28.0 * dt))
	_modelo.rotation = _modelo.rotation.lerp(rot, 1.0 - exp(-22.0 * dt))


func _atualizar_tremor(dt: float) -> void:
	_trauma = maxf(_trauma - dt * 1.8, 0.0)
	var s := _trauma * _trauma
	var cam := jogador.camera
	cam.h_offset = 0.05 * s * _ruido.get_noise_2d(_t * 40.0, 0.0)
	cam.v_offset = 0.05 * s * _ruido.get_noise_2d(0.0, _t * 40.0)
	jogador.rolagem = deg_to_rad(3.0) * s * _ruido.get_noise_2d(_t * 40.0, 100.0)


# --------------------------------------------------------------- efeitos
func _criar_flash() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.97, 0.85, 1))
	g.set_color(1, Color(1, 0.7, 0.3, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.no_depth_test = true
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	_flash = MeshInstance3D.new()
	_flash.mesh = q
	_flash.material_override = mat
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1, 0.85, 0.6)
	_luz.omni_range = 5.0
	_luz.light_energy = 0.0
	_luz.shadow_enabled = false
	_luz.position = Vector3(0, 0, -0.6)
	add_child(_luz)


func _criar_efeitos() -> void:
	_efeitos = Node3D.new()
	_efeitos.name = "EfeitosDoTiro"
	# fica no mundo, fora da câmera, para as marcas não andarem junto com o jogador
	(jogador.get_parent() if jogador else get_tree().current_scene).add_child.call_deferred(_efeitos)

	var cubinho := BoxMesh.new()
	cubinho.size = Vector3(0.05, 0.05, 0.05)
	var mat_p := StandardMaterial3D.new()
	mat_p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_p.vertex_color_use_as_albedo = true
	cubinho.material = mat_p
	for i in 10:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = 10
		p.lifetime = 0.5
		p.mesh = cubinho
		p.direction = Vector3.UP
		p.spread = 70.0
		p.gravity = Vector3(0, -12, 0)
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 4.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		p.local_coords = false
		_efeitos.add_child(p)
		_particulas.append(p)

	_mat_marca = _mat_redondo(Color("#3A3D42"))
	_mat_poca = _mat_redondo(COR_SANGUE)
	for i in 32:
		var mi := MeshInstance3D.new()
		mi.mesh = QuadMesh.new()
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_efeitos.add_child(mi)
		_marcas.append(mi)

	var mat_t := StandardMaterial3D.new()
	mat_t.albedo_color = Color(1, 0.95, 0.7, 0.8)
	mat_t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_t.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var caixa_t := BoxMesh.new()
	caixa_t.size = Vector3(0.012, 0.012, 1.0)
	for i in 6:
		var t := MeshInstance3D.new()
		t.mesh = caixa_t
		t.material_override = mat_t
		t.visible = false
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_efeitos.add_child(t)
		_tracos.append(t)
		_tracos_t.append(0.0)


## Material de círculo (textura de 32 px gerada em código, alpha scissor: barato na GT 710).
func _mat_redondo(cor: Color) -> StandardMaterial3D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.8, 0.85])
	g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	return m


func _atualizar_efeitos(dt: float) -> void:
	_flash_t -= dt
	_flash.visible = _flash_t > 0.0
	_luz.light_energy = 1.5 if _flash_t > 0.0 else 0.0
	for i in _tracos.size():
		if _tracos_t[i] > 0.0:
			_tracos_t[i] -= dt
			_tracos[i].visible = _tracos_t[i] > 0.0


func _proxima_particula() -> CPUParticles3D:
	var p := _particulas[_part_i]
	_part_i = (_part_i + 1) % _particulas.size()
	p.amount = 10
	p.lifetime = 0.5
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.direction = Vector3.UP
	return p


func _sangue(ponto: Vector3, qtd: int, forca: float) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var p := _proxima_particula()
	p.global_position = ponto
	p.color = COR_SANGUE
	p.amount = qtd
	p.initial_velocity_min = 1.5 * forca
	p.initial_velocity_max = 4.5 * forca
	p.restart()


func _poeira(ponto: Vector3, normal: Vector3) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var p := _proxima_particula()
	p.global_position = ponto + normal * 0.02
	p.direction = normal
	p.color = Color("#E9E4D8")
	p.amount = 6
	p.lifetime = 0.35
	p.restart()


func _colocar_marca(ponto: Vector3, normal: Vector3, tam: float, mat: Material) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var mi := _marcas[_marca_i]
	_marca_i = (_marca_i + 1) % _marcas.size()
	(mi.mesh as QuadMesh).size = Vector2(tam, tam)
	mi.material_override = mat
	var cima := Vector3.RIGHT if absf(normal.y) > 0.99 else Vector3.UP
	mi.global_transform = Transform3D(Basis.looking_at(-normal, cima), ponto + normal * 0.006)
	mi.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	mi.visible = true


func _marca(ponto: Vector3, normal: Vector3) -> void:
	_colocar_marca(ponto, normal, 0.07, _mat_marca)


func _poca(pos: Vector3) -> void:
	var p := pos
	p.y = 0.0
	_colocar_marca(p + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.3, 0.3)), Vector3.UP, randf_range(0.9, 1.3), _mat_poca)


func _traco(de: Vector3, ate: Vector3) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var comp := de.distance_to(ate)
	if comp < 1.0:
		return
	var t := _tracos[_traco_i]
	_tracos_t[_traco_i] = 0.05
	_traco_i = (_traco_i + 1) % _tracos.size()
	var meio := (de + ate) * 0.5
	var cima := Vector3.RIGHT if absf((ate - de).normalized().y) > 0.99 else Vector3.UP
	t.global_transform = Transform3D(Basis.looking_at(ate - de, cima), meio)
	t.scale = Vector3(1, 1, comp)
	t.visible = true


func _numero_dano(ponto: Vector3, valor: int, cabeca: bool, matou: bool) -> void:
	if not is_instance_valid(_efeitos) or not _efeitos.is_inside_tree():
		return
	var l := Label3D.new()
	l.text = str(valor)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0009
	l.font_size = 40 if not matou else 54
	l.outline_size = 12
	l.modulate = Color("#E8505B") if matou else (Color("#F7D154") if cabeca else Color.WHITE)
	_efeitos.add_child(l)
	l.global_position = ponto + Vector3(randf_range(-0.15, 0.15), 0.1, 0)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y + 0.6, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)


# ------------------------------------------------------------------ sons
func _tocar(nome: String, tom: float = 1.0, volume: float = 0.0) -> void:
	if not _streams.has(nome):
		var caminho := "res://dados/sons/%s.wav" % nome
		_streams[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	var st: AudioStream = _streams[nome]
	if st == null:
		return
	var s := _sons[_som_i]
	_som_i = (_som_i + 1) % _sons.size()
	s.stream = st
	s.pitch_scale = tom
	s.volume_db = volume
	s.play()
