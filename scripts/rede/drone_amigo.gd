class_name DroneAmigo
extends DroneEntrega
## Drone de um amigo: segue a posição que chega e solta as mesmas bolinhas, sem dar dano (o dano sai do
## PC dele). O sinal "atingiu" existe, mas ninguém escuta.

const SUAVE := 12.0
const SOME := 1.5

var _pos := Vector3.ZERO
var _giro := 0.0
var _cacando := false
var _carga := 1.0
var _silencio := 0.0


func receber(visivel: bool, pos: Vector3, giro: float, cacando: bool, carga: float) -> void:
	if not visivel:
		reiniciar()
		return
	_pos = pos
	_giro = giro
	_cacando = cacando
	_carga = carga
	_silencio = 0.0
	if modelo.visible:
		return
	global_position = pos
	rotation.y = giro
	modelo.scale = Vector3.ONE
	modelo.show()
	if _motor.stream:
		_motor.play()
	set_physics_process(true)


func atirar_bolinha(pos: Vector3, dir: Vector3, alcance: float) -> void:
	if modelo.visible and _bolas.size() < MAX_BOLAS:
		_bolas.append({"pos": pos, "dir": dir, "resto": alcance + 0.4})


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_jogador):
		return
	_atualizar_bolas(delta)
	_silencio += delta
	if _silencio > SOME:
		reiniciar()
		return
	var k := 1.0 - exp(-SUAVE * delta)
	global_position = global_position.lerp(_pos, k)
	rotation.y = lerp_angle(rotation.y, _giro, k)
	_t_visual += delta
	modelo.position.y = sin(_t_visual * 5.0) * 0.024
	modelo.atualizar(delta, _carga, true, _cacando)
