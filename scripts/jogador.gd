class_name Jogador
extends CharacterBody3D
## Jogador em 1ª pessoa para testar o mapa e as armas.
## N liga o voo livre (atravessa paredes) para analisar o mapa por dentro.

signal pediu_sair

const VEL_ANDAR := 4.5
const VEL_CORRER := 6.5
const PULO := 4.5
const GRAVIDADE := 14.0
const SENSIBILIDADE := 0.0025
const VEL_VOO := 6.0
## Degrau mais alto que o jogador sobe andando, sem pular (piso empilhado, calçada...).
const DEGRAU := 0.4

var camera: Camera3D
## Recuo da arma (pitch, yaw) em radianos, somado à mira. O Atirador empurra e ele volta sozinho.
var recuo := Vector2.ZERO
## Inclinação lateral da câmera (tremor).
var rolagem := 0.0
## Multiplicador de velocidade (mirando anda mais devagar).
var mult_vel := 1.0
## Segundos que o jogador ainda fica lento (poça de gosma do Gotejador).
var lento := 0.0
var voando := false
## Quando true, ignora o mouse (painel de ajuste aberto).
var travado := false

var _inclinacao := 0.0
var _forma: CollisionShape3D


func _ready() -> void:
	_forma = CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35
	capsula.height = 1.7
	_forma.shape = capsula
	_forma.position.y = 0.85
	add_child(_forma)

	camera = Camera3D.new()
	camera.position.y = 1.6
	camera.fov = 80.0
	camera.near = 0.03
	camera.far = 120.0
	add_child(camera)
	camera.make_current()
	floor_snap_length = DEGRAU  # desce degraus sem "voar"
	floor_max_angle = deg_to_rad(55.0)  # escada curta e inclinada também conta como chão


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not travado:
		rotate_y(-event.relative.x * SENSIBILIDADE)
		_inclinacao = clampf(_inclinacao - event.relative.y * SENSIBILIDADE, -1.45, 1.45)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pediu_sair.emit()
		elif event.keycode == KEY_N:
			alternar_voo()


func alternar_voo() -> void:
	voando = not voando
	_forma.disabled = voando
	velocity = Vector3.ZERO


func olhar_para(alvo: Vector3) -> void:
	var olho := camera.global_position
	var d := alvo - olho
	rotation.y = atan2(-d.x, -d.z)
	_inclinacao = atan2(d.y, Vector2(d.x, d.z).length())


func _process(_delta: float) -> void:
	camera.rotation = Vector3(clampf(_inclinacao + recuo.x, -1.5, 1.5), recuo.y, rolagem)


func _physics_process(delta: float) -> void:
	var v := Vector2.ZERO
	if not travado:
		if Input.is_physical_key_pressed(KEY_W):
			v.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			v.y += 1.0
		if Input.is_physical_key_pressed(KEY_A):
			v.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			v.x += 1.0
	var correndo := Input.is_physical_key_pressed(KEY_SHIFT)

	if voando:
		var dir := camera.global_transform.basis * Vector3(v.x, 0, v.y)
		if Input.is_physical_key_pressed(KEY_SPACE):
			dir.y += 1.0
		if Input.is_physical_key_pressed(KEY_CTRL):
			dir.y -= 1.0
		var rapido := VEL_VOO * (3.0 if correndo else 1.0)
		global_position += dir.normalized() * rapido * delta if dir.length() > 0.01 else Vector3.ZERO
		return

	var vel := (VEL_CORRER if correndo else VEL_ANDAR) * mult_vel
	if lento > 0.0:
		lento -= delta
		vel *= 0.5
	var dir := (transform.basis * Vector3(v.x, 0, v.y)).normalized()
	velocity.x = dir.x * vel
	velocity.z = dir.z * vel
	if is_on_floor():
		velocity.y = PULO if Input.is_physical_key_pressed(KEY_SPACE) and not travado else 0.0
	else:
		velocity.y -= GRAVIDADE * delta
	var no_chao := is_on_floor() and velocity.y <= 0.0
	var antes := global_position
	move_and_slide()
	# andou bem menos do que queria (bateu num degrau): tenta subir
	if no_chao and dir.length() > 0.1:
		var andou := Vector2(global_position.x - antes.x, global_position.z - antes.z).length()
		if andou < vel * delta * 0.5:
			_subir_degrau(Vector3(dir.x, 0, dir.z) * vel * delta)


## Se tem um degrau baixo (até DEGRAU) logo à frente, sobe o jogador para cima dele.
## Funciona também no meio de uma rampa ou escada (o teste olha só para a frente, a partir de cima).
func _subir_degrau(passo: Vector3) -> void:
	if passo.length() < 0.0001:
		return
	var frente := passo.normalized() * maxf(passo.length(), 0.3)
	# 1) tem algo na frente na altura dos pés? (de pé no lugar, empurrando para a frente)
	var batida := KinematicCollision3D.new()
	if not test_move(global_transform, frente, batida):
		return
	var alto := global_transform.translated(Vector3(0, DEGRAU, 0))
	# 2) lá em cima tem espaço para subir e para andar para a frente?
	if test_move(global_transform, Vector3(0, DEGRAU, 0)) or test_move(alto, frente):
		return  # teto baixo, ou é parede de verdade
	# 3) onde o pé pousa lá na frente
	var pouso := KinematicCollision3D.new()
	if not test_move(alto.translated(frente), Vector3(0, -DEGRAU - 0.05, 0), pouso):
		return
	if pouso.get_normal().y < 0.5:
		return
	var subida := DEGRAU - pouso.get_travel().length()
	if subida > 0.01:
		global_position.y += subida + 0.005


func movendo() -> float:
	return clampf(Vector2(velocity.x, velocity.z).length() / VEL_CORRER, 0.0, 1.0)
