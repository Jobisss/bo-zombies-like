class_name EfeitosAmigo
extends Node3D
## O que a arma de um amigo mostra e toca, visto daqui: traço, clarão, explosão, sangue, mouse
## voando, café, chicote, laser, fogo, carimbo, confete, golpe e som. Ele manda só o nome do efeito e os
## pontos (Atirador._avisar -> Partida); quem desenha é o MEU Atirador, com as mesmas funções e os
## mesmos objetos reaproveitados, então fica igual e não pesa. O dano não passa por aqui (ZumbiRemoto).

const SONS := 4
## Sons que são só retorno para quem atirou.
const SO_MEUS := ["acerto", "cabeca", "morte", "vazio", "troca"]
## Sem isto o efeito some ou fica preso: vão com garantia. O resto é enfeite de um quadro.
const CERTOS := ["mouse", "mouse_volta", "cafe", "cafe_poca", "chicote", "chicote_prende", "chicote_solta",
	"demitido", "demitido_pof", "confete", "estilhacos", "golpe"]
const LASER_SOME := 0.25
const FITA := 0.16

var amigo: JogadorRemoto
var at: Atirador
var partida: Partida
var mouse: VooMouse
var cafe: EfeitoCafe
var chicote: ChicoteAmigo
## Quantos efeitos já mostrou, por nome (para os testes).
var vistos := {}
var _sons: Array[AudioStreamPlayer3D] = []
var _som_i := 0
var _streams := {}
var _laser_t := 0.0
var _laser_ate := Vector3.ZERO
var _laser_alvo := Vector3.ZERO
var _laser_corta := false
var _laser_marca := 0.0
var _feixe: FeixeLaser
var _zumbido: AudioStreamPlayer3D
var _fogo := []
var _fogo_t := 0.0
var _fogo_sobra := 0.0
var _ronco: AudioStreamPlayer3D
## id da criatura -> {"z", "t"}: carimbadas por ele, inchando até estourar.
var _demitidos := {}
var _fita: MeshInstance3D
var _fita_pts: Array = []  # [base, ponta, idade]


func _init(p_amigo: JogadorRemoto, p_partida: Partida, atirador: Atirador) -> void:
	amigo = p_amigo
	partida = p_partida
	at = atirador
	name = "Efeitos"


func _ready() -> void:
	for i in SONS:
		var s := AudioStreamPlayer3D.new()
		s.bus = Opcoes.EFEITOS
		s.unit_size = 6.0
		s.max_distance = 60.0
		s.position.y = 1.2
		add_child(s)
		_sons.append(s)


## O que vai pela rede no lugar de uma criatura: o id dela.
static func empacotar(dados: Array) -> Array:
	return dados.map(func(d: Variant) -> Variant:
		if not d is Object:
			return d
		if d is ZumbiRemoto:
			return {"z": d.id}
		return {"z": d.get_meta("id_rede", 0)} if d is Zumbi else null)


func _zumbi(d: Variant, morto := false) -> Zumbi:
	if not d is Dictionary:
		return null
	var id := int(d.get("z", 0))
	var z: Variant = partida.horda.zumbis.get(id)
	if z == null and morto:
		z = partida.horda.recem_mortos.get(id)
	return z if is_instance_valid(z) else null


func mostrar(nome: String, dados: Array) -> void:
	vistos[nome] = int(vistos.get(nome, 0)) + 1
	at.de_longe = true
	at.som_de_longe = _tocar
	if nome.begins_with("_fx_"):
		if at.has_method(nome):
			at.callv(nome, dados.map(func(d: Variant) -> Variant: return _zumbi(d, nome == "_fx_laser") if d is Dictionary and d.has("z") else d))
	else:
		_mostrar(nome, dados)
	at.som_de_longe = Callable()
	at.de_longe = false


func _mostrar(nome: String, d: Array) -> void:
	match nome:
		"som":
			_tocar(d[0], d[1], d[2])
		"clarao":
			amigo.clarao(d[0], d[1])
		"traco":
			at._traco(amigo.avatar.cano(), d[0], d[1], d[2])
		"poeira":
			at._poeira(d[0], d[1], d[2], d[3])
		"marca":
			at._marca(d[0], d[1])
		"sangue":
			var z := _zumbi(d[5])
			if is_instance_valid(at.sangue):
				var fora: Array[RID] = []
				if z:
					fora = z.corpos_rids()
				at.sangue.acerto(d[0], d[1], maxf(d[2], 1.0), d[3], d[4], fora)
		"estilhacos":
			at._estilhacos(d[0], d[1])
		"confete":
			at._confete(d[0])
		"golpe":
			amigo.avatar.golpear(d[0], d[1])
		"mouse":
			_lancar_mouse(d[0], d[1], d[2])
		"mouse_volta":
			if mouse:
				mouse.recolher()
		"cafe":
			_lancar_cafe(d)
		"cafe_poca":
			_ligar_cafe(d[1], d[2], true)
			cafe.deixar_poca(d[0], true, null, 1.1)
		"chicote", "chicote_prende", "chicote_solta":
			if chicote == null:
				chicote = ChicoteAmigo.new()
				chicote.configurar(null, amigo.avatar.cano)
				add_child(chicote)
			if nome == "chicote":
				amigo.avatar.coice()
				chicote.estalar(d[0], d[1], d[2])
			elif nome == "chicote_prende":
				chicote.prender(_zumbi(d[0]), d[1], d[0] != null)
			else:
				chicote.soltar(d[0])
		"laser":
			if _laser_t <= 0.0:
				_laser_ate = d[0]
			_laser_alvo = d[0]
			_laser_corta = d[1]
			_laser_t = LASER_SOME
		"laser_ramo":
			if _feixe and d[0] in [0, 1]:
				_feixe.ramificar(d[0], d[1])
		"fogo":  # [onde acaba, largura, Sopro do Dragão]
			_fogo = [d[0], clampf(d[1], 0.5, 2.0), d[2]]
			_fogo_t = LASER_SOME
		"teclado":
			var z := _zumbi(d[0])
			if z:
				z.marcar_teclado()
		"demitido":
			var z := _zumbi(d[0])
			if z and not z.morto:
				z.marcar_demitido(z.global_position + d[1], d[2], d[3])
				_demitidos[int(d[0]["z"])] = {"z": z, "t": 0.0, "pof": -1.0}
		"demitido_pof":
			var info: Variant = _demitidos.get(int(d[0]["z"]))
			if info != null:
				info["pof"] = 0.5  # a notícia da morte pode chegar um pouco depois do estouro


func _lancar_mouse(direcao: Vector3, alcance: float, turbo: int) -> void:
	if mouse == null:
		mouse = VooMouse.new()
		add_child(mouse)
		# o corpo do amigo não colide; o meu é que não pode rebater o mouse dele
		mouse.configurar(amigo.avatar.cano, amigo.avatar.cano, partida.jogador.get_rid(), Atirador.MASCARA_TIRO)
	amigo.avatar.coice()
	mouse.lancar(amigo.avatar.cano(), direcao, alcance, 0.0, 0.0, turbo)


func _ligar_cafe(duracao: float, tamanho: float, nobre: bool) -> void:
	if cafe == null:
		cafe = EfeitoCafe.new()
		cafe.de_amigo = true  # ninguém escuta o sinal de dano deste
		cafe.configurar(partida.jogador.get_rid(), Atirador.MASCARA_TIRO)
		add_child(cafe)
	cafe.duracao = clampf(duracao, 0.5, 4.0)
	cafe.tamanho = clampf(tamanho, 0.5, 2.0)
	cafe.nobre = nobre


func _lancar_cafe(d: Array) -> void:
	_ligar_cafe(d[1], d[2], d[3])
	amigo.avatar.coice()
	cafe.lancar(amigo.avatar.cano(), d[0], 0.0, d[3])


func _tocar(nome: String, tom := 1.0, volume := 0.0) -> void:
	if nome in SO_MEUS:
		return
	var st := _stream(nome)
	if st == null:
		return
	var s := _sons[_som_i]
	_som_i = (_som_i + 1) % SONS
	s.stream = st
	s.pitch_scale = tom
	s.volume_db = volume
	s.play()


func _stream(nome: String) -> AudioStream:
	if not _streams.has(nome):
		var caminho := "res://dados/sons/%s.wav" % nome.get_file()
		_streams[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _streams[nome]


func _process(delta: float) -> void:
	amigo.avatar.arma_fora = mouse != null and mouse.em_voo
	_atualizar_laser(delta)
	_atualizar_fogo(delta)
	_atualizar_demitidos(delta)
	_atualizar_fita(delta)


# ------------------------------------------------------------------ fibra laser: feixe contínuo
func _atualizar_laser(delta: float) -> void:
	if _laser_t <= 0.0:
		return
	_laser_t -= delta
	if _feixe == null:
		_feixe = FeixeLaser.new()
		add_child(_feixe)
		_zumbido = AudioStreamPlayer3D.new()
		_zumbido.bus = Opcoes.EFEITOS
		_zumbido.unit_size = 4.0
		_zumbido.max_distance = 30.0
		_zumbido.volume_db = -10.0
		var wav := _stream("fibra_zumbido") as AudioStreamWAV
		if wav:
			wav = wav.duplicate()
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
			_zumbido.stream = wav
		add_child(_zumbido)
	var liga := _laser_t > 0.0 and amigo.vivo()
	if not liga:
		_feixe.apagar()
		CorteLaser.de(self).levantar(self)
		_zumbido.stop()
		return
	if _zumbido.stream and not _zumbido.playing:
		_zumbido.play()
	_laser_ate = _laser_ate.lerp(_laser_alvo, 1.0 - exp(-20.0 * delta))
	var de := amigo.avatar.cano()
	_feixe.mostrar(de, _laser_ate, 0.0, amigo.turbo >= Turbo.NIVEL_MAX, _laser_corta)
	_laser_marca -= delta
	if _laser_marca <= 0.0:
		_laser_marca = 0.05
		_queimar_laser(de)


## O risco na parede e a queimadura na pele nascem aqui mesmo, com um raio do cano dele até o fim.
func _queimar_laser(de: Vector3) -> void:
	var marcas := CorteLaser.de(self)
	var q := PhysicsRayQueryParameters3D.create(de, _laser_ate + de.direction_to(_laser_ate) * 0.25,
		1 if _laser_corta else Atirador.MASCARA_TIRO, [partida.jogador.get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var col: Object = r.get("collider")
	if col and col.has_meta("boneco"):
		marcas.levantar(self)
		marcas.queimar(col.get_meta("boneco"), r["position"], de.direction_to(_laser_ate))
	elif col and not col.has_meta("interativo"):
		marcas.riscar(self, r["position"], r["normal"], _laser_corta)
	else:
		marcas.levantar(self)
	if col and randf() < 0.4:
		marcas.faiscar(r["position"], r["normal"], 2, 1.0, 1 if randf() < 0.4 else 0)


# ------------------------------------------------------------------ lança-chamas: jato contínuo
func _atualizar_fogo(delta: float) -> void:
	if _fogo_t <= 0.0:
		return
	_fogo_t -= delta
	if _ronco == null:
		_ronco = AudioStreamPlayer3D.new()
		_ronco.bus = Opcoes.EFEITOS
		_ronco.unit_size = 5.0
		_ronco.max_distance = 40.0
		_ronco.volume_db = -6.0
		_ronco.stream = LancaChamas.ronco()
		add_child(_ronco)
	if _fogo_t <= 0.0 or not amigo.vivo():
		_fogo_t = 0.0
		_ronco.stop()
		return
	if _ronco.stream and not _ronco.playing:
		_ronco.play()
	_fogo_sobra = at.lanca.desenho().jorrar(delta, _fogo_sobra, amigo.avatar.cano(), _fogo[0], _fogo[1], _fogo[2])


# ------------------------------------------------------------------ carimbo
func _atualizar_demitidos(delta: float) -> void:
	for id: int in _demitidos.keys():
		var info: Dictionary = _demitidos[id]
		if not is_instance_valid(info["z"]):
			_demitidos.erase(id)
			continue
		var z: Zumbi = info["z"]
		info["t"] += delta
		if info["pof"] >= 0.0:
			info["pof"] -= delta
			if z.morto or info["pof"] < 0.0:
				z.limpar_demitido(true)
				_demitidos.erase(id)
		elif info["t"] > Atirador.CARIMBO_ATRASO + 1.0:
			z.limpar_demitido()  # ele caiu ou trocou de mapa antes de estourar
			_demitidos.erase(id)
		else:
			z.inflar_demitido(minf(info["t"] / Atirador.CARIMBO_ATRASO, 1.0))


# ------------------------------------------------------------------ rastro da katana
func _atualizar_fita(delta: float) -> void:
	for p in _fita_pts:
		p[2] += delta
	while not _fita_pts.is_empty() and _fita_pts[0][2] > FITA:
		_fita_pts.pop_front()
	if amigo.id_arma() == "katana" and amigo.avatar.cortando():
		var t := amigo.avatar.arma.global_transform
		_fita_pts.append([t * Vector3(0, 0.03, 0.18), t * Vector3(0, 0.03, 0.56), 0.0])
	if _fita == null:
		if _fita_pts.is_empty():
			return
		_fita = MeshInstance3D.new()
		_fita.mesh = ImmediateMesh.new()
		_fita.material_override = at._material_rastro()
		_fita.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fita.top_level = true
		add_child(_fita)
		_fita.global_transform = Transform3D.IDENTITY
	var im: ImmediateMesh = _fita.mesh
	im.clear_surfaces()
	if _fita_pts.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _fita_pts:
		var a := clampf(1.0 - float(p[2]) / FITA, 0.0, 1.0)
		im.surface_set_color(Color(0.66, 0.69, 0.95, 0.1 * a))
		im.surface_add_vertex(p[0])
		im.surface_set_color(Color(0.5, 0.89, 0.71, 0.8 * a))
		im.surface_add_vertex(p[1])
	im.surface_end()
