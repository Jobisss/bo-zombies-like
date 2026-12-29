class_name PosesEncarregado
extends RefCounted
## Poses do Encarregado, uma para cada golpe (no lugar de tremer o corpo inteiro). Entram por cima
## da animação comum da criatura: Zumbi._animar chama aplicar() no fim. Servem ao Encarregado da
## história (Chefes), ao do Endless (ChefeSolto, em todos os PCs) e à cena final (CenaEncarregado).
## Ângulos em radianos; a frente é -Z. Braço: 0 = esticado para a frente, + sobe, - desce.
## Perna: + para a frente. Tronco e cabeça: - inclina para a frente.
## O modelo não tem joelho nem cotovelo: ajoelhar é descer o corpo com as pernas para trás.

const Osso := ModeloZumbi.Osso
const OSSOS := [Osso.RAIZ, Osso.TRONCO, Osso.CABECA, Osso.BRACO_E, Osso.BRACO_D, Osso.PERNA_E, Osso.PERNA_D]
## Quão rápido o corpo entra na pose (maior = mais seco).
const RAPIDEZ := {"pisao": 34.0, "soco": 30.0, "golpe": 16.0, "caido": 14.0, "pisao_aviso": 16.0}

var z: Zumbi
## Nome da pose agora ("" = animação comum).
var atual := ""
## Segundos nesta pose.
var t := 0.0
## Agarrão: quanto os braços já abriram (0 a 1).
var abertura := 0.0
## Cena final: braço do soco (-1 = esquerdo dele, 1 = direito).
var lado := 1.0
var _peso := 0.0
var _giros := {}
var _lugares := {}


func _init(criatura: Zumbi) -> void:
	z = criatura
	for o in OSSOS:
		_giros[o] = Quaternion.IDENTITY
		_lugares[o] = Vector3.ZERO


func usar(nome: String) -> void:
	if nome == atual:
		return
	atual = nome
	t = 0.0


func aplicar(delta: float) -> void:
	if z.rastejando or z._tombo >= 0.0:
		return
	t += delta
	_peso = move_toward(_peso, 0.0 if atual == "" else 1.0, delta * 7.0)
	if _peso <= 0.0:
		return
	var k := 1.0 - exp(-float(RAPIDEZ.get(atual, 11.0)) * delta)
	var alvo := _pose() if atual != "" else {}
	for o in OSSOS:
		if atual != "":
			var a: Array = alvo.get(o, [Vector3.ZERO, Vector3.ZERO])
			_giros[o] = (_giros[o] as Quaternion).slerp(Quaternion.from_euler(a[1]), k)
			_lugares[o] = (_lugares[o] as Vector3).lerp(a[0], k)
		var g0 := z._esq.get_bone_pose_rotation(o)
		var p0 := z._esq.get_bone_pose_position(o)
		var p1: Vector3 = z._pos_base[o] + (_lugares[o] as Vector3) * z._esc
		z._esq.set_bone_pose_rotation(o, g0.slerp(_giros[o], _peso))
		z._esq.set_bone_pose_position(o, p0.lerp(p1, _peso))


static func _so(ang: Vector3) -> Array:
	return [Vector3.ZERO, ang]


func _pose() -> Dictionary:
	match atual:
		"aviso":  # raspa o pé no chão, cabeça baixa, ombro na frente
			var raspa := sin(t * 15.0)
			return {
				Osso.RAIZ: [Vector3(0, -0.05, 0), Vector3(0, 0.25, 0)],
				Osso.TRONCO: _so(Vector3(-0.42, 0.30, 0.10)),
				Osso.CABECA: _so(Vector3(-0.35, -0.35, sin(t * 30.0) * 0.05)),
				Osso.BRACO_E: _so(Vector3(-1.35, 0.35, 0)),
				Osso.BRACO_D: _so(Vector3(-0.55, 0.30, 0)),
				Osso.PERNA_E: _so(Vector3(0.18, 0, 0.05)),
				Osso.PERNA_D: _so(Vector3(-0.38 + raspa * 0.48, 0, -0.05)),
			}
		"golpe":  # corrida pesada: ombro na frente, braços para trás, passadas largas
			var s := sin(t * 17.0)
			return {
				Osso.RAIZ: [Vector3(0, absf(s) * 0.09, 0), Vector3(0, 0.22, s * 0.10)],
				Osso.TRONCO: _so(Vector3(-0.62, 0.28, 0)),
				Osso.CABECA: _so(Vector3(0.28, -0.40, 0)),
				Osso.BRACO_E: _so(Vector3(-1.95 + s * 0.2, 0.25, 0)),
				Osso.BRACO_D: _so(Vector3(-1.75 - s * 0.2, -0.25, 0)),
				Osso.PERNA_E: _so(Vector3(s * 1.0, 0, 0.04)),
				Osso.PERNA_D: _so(Vector3(-s * 1.0, 0, -0.04)),
			}
		"preso":  # cabeça enfiada na parede, os braços empurram para sair
			var f := sin(t * 10.0)
			return {
				Osso.RAIZ: [Vector3(0, 0, 0.06 * f), Vector3.ZERO],
				Osso.TRONCO: _so(Vector3(-0.70 + f * 0.12, 0, sin(t * 5.0) * 0.08)),
				Osso.CABECA: _so(Vector3(-0.45, sin(t * 20.0) * 0.12, 0)),
				Osso.BRACO_E: _so(Vector3(0.45 + f * 0.30, 0.45, 0)),
				Osso.BRACO_D: _so(Vector3(0.45 + f * 0.30, -0.45, 0)),
				Osso.PERNA_E: _so(Vector3(-0.35 + f * 0.25, 0, 0.12)),
				Osso.PERNA_D: _so(Vector3(-0.35 - f * 0.25, 0, -0.12)),
			}
		"tonto":  # a cabeça roda e o corpo balança, braços moles
			return {
				Osso.RAIZ: [Vector3(sin(t * 3.2) * 0.05, 0, 0), Vector3(0, 0, sin(t * 3.2) * 0.12)],
				Osso.TRONCO: _so(Vector3(0.10 + cos(t * 3.2) * 0.12, 0, -sin(t * 3.2) * 0.14)),
				Osso.CABECA: _so(Vector3(sin(t * 6.5) * 0.38, 0, cos(t * 6.5) * 0.42)),
				Osso.BRACO_E: _so(Vector3(-1.05 + sin(t * 3.2) * 0.2, 0.55, 0)),
				Osso.BRACO_D: _so(Vector3(-1.05 - sin(t * 3.2) * 0.2, -0.55, 0)),
				Osso.PERNA_E: _so(Vector3(0.10, 0, 0.14)),
				Osso.PERNA_D: _so(Vector3(-0.10, 0, -0.14)),
			}
		"cansado":  # dobrado, mãos nas pernas, ofegante
			var ar := sin(t * 7.0)
			return {
				Osso.RAIZ: [Vector3(0, -0.05 + ar * 0.015, 0), Vector3.ZERO],
				Osso.TRONCO: _so(Vector3(-0.72 + ar * 0.10, 0, 0)),
				Osso.CABECA: _so(Vector3(-0.20 + ar * 0.12, 0, 0)),
				Osso.BRACO_E: _so(Vector3(-0.75, -0.12, 0)),
				Osso.BRACO_D: _so(Vector3(-0.75, 0.12, 0)),
				Osso.PERNA_E: _so(Vector3(0.16, 0, 0.12)),
				Osso.PERNA_D: _so(Vector3(0.16, 0, -0.12)),
			}
		"apito":  # mão na boca, peito cheio; depois ruge
			if t > 0.8:
				return _rugido()
			return {
				Osso.TRONCO: _so(Vector3(0.18, 0, 0)),
				Osso.CABECA: _so(Vector3(0.12 + sin(t * 40.0) * 0.03, 0, 0)),
				Osso.BRACO_E: _so(Vector3(-1.2, 0.3, 0)),
				Osso.BRACO_D: _so(Vector3(0.75, 0.75, 0)),
			}
		"rugido":
			return _rugido()
		"pisao_aviso":  # levanta uma perna e segura
			return {
				Osso.RAIZ: [Vector3(0, 0.05, 0), Vector3(0, 0, -0.14)],
				Osso.TRONCO: _so(Vector3(0.22, 0, 0.10)),
				Osso.CABECA: _so(Vector3(-0.30, 0, 0)),
				Osso.BRACO_E: _so(Vector3(0.95, 0.50, 0)),
				Osso.BRACO_D: _so(Vector3(0.95, -0.50, 0)),
				Osso.PERNA_E: _so(Vector3(1.15 + sin(t * 35.0) * 0.05, 0, 0.10)),
				Osso.PERNA_D: _so(Vector3(-0.05, 0, -0.04)),
			}
		"pisao":  # bate com tudo
			return {
				Osso.RAIZ: [Vector3(0, -0.09, 0), Vector3.ZERO],
				Osso.TRONCO: _so(Vector3(-0.55, 0, 0)),
				Osso.CABECA: _so(Vector3(0.20, 0, 0)),
				Osso.BRACO_E: _so(Vector3(-1.15, 0.45, 0)),
				Osso.BRACO_D: _so(Vector3(-1.15, -0.45, 0)),
				Osso.PERNA_E: _so(Vector3(0.30, 0, 0.10)),
				Osso.PERNA_D: _so(Vector3(-0.20, 0, -0.10)),
			}
		"agarrao":  # os braços fecham em volta da tela e cedem a cada aperto
			var treme := sin(t * 34.0) * 0.03
			var fecha := lerpf(0.42, -0.45, abertura) + treme
			return {
				Osso.RAIZ: [Vector3(0, 0, -0.05), Vector3.ZERO],
				Osso.TRONCO: _so(Vector3(-0.16 + treme, 0, sin(t * 9.0) * 0.06)),
				Osso.CABECA: _so(Vector3(0.05, sin(t * 11.0) * 0.16, treme * 2.0)),
				Osso.BRACO_E: _so(Vector3(0.38, -fecha, 0)),
				Osso.BRACO_D: _so(Vector3(0.38, fecha, 0)),
				Osso.PERNA_E: _so(Vector3(0.25, 0, 0.10)),
				Osso.PERNA_D: _so(Vector3(-0.25, 0, -0.10)),
			}
		"ajoelhado":
			var ar2 := sin(t * 6.0)
			return {
				Osso.RAIZ: [Vector3(0, -0.24, 0), Vector3.ZERO],
				Osso.TRONCO: _so(Vector3(-0.38 + ar2 * 0.07, 0, 0)),
				Osso.CABECA: _so(Vector3(0.30 + ar2 * 0.06, 0, 0.12)),
				Osso.BRACO_E: _so(Vector3(-1.15, 0.25, 0)),
				Osso.BRACO_D: _so(Vector3(-1.15, -0.25, 0)),
				Osso.PERNA_E: _so(Vector3(-1.35, 0, 0.08)),
				Osso.PERNA_D: _so(Vector3(-1.35, 0, -0.08)),
			}
		"arma_soco":  # levantou: torce o corpo e puxa o braço para trás
			var d := _braco_do_soco(Vector3(0.35, -1.25 * lado, 0), Vector3(-0.35, 0.35 * lado, 0))
			d[Osso.RAIZ] = [Vector3(0, 0, 0.08), Vector3(0, -0.30 * lado, 0)]
			d[Osso.TRONCO] = _so(Vector3(0.12, -0.45 * lado, 0))
			d[Osso.CABECA] = _so(Vector3(-0.10, 0.60 * lado, sin(t * 30.0) * 0.03))
			return d
		"soco":  # estica o braço do lado dele, passando rente à cabeça de quem desviou
			var d := _braco_do_soco(Vector3(0.30, 0.10 * lado, 0), Vector3(-1.2, 0.3 * lado, 0))
			d[Osso.RAIZ] = [Vector3(0, -0.05, -0.38), Vector3(0, 0.25 * lado, 0)]
			d[Osso.TRONCO] = _so(Vector3(-0.35, 0.30 * lado, 0))
			d[Osso.CABECA] = _so(Vector3(0.10, -0.40 * lado, 0))
			d[Osso.PERNA_E] = _so(Vector3(0.45, 0, 0.06))
			d[Osso.PERNA_D] = _so(Vector3(-0.45, 0, -0.06))
			return d
		"passou":  # errou o soco e perdeu o equilíbrio
			var d := _braco_do_soco(Vector3(-0.75, 0.25 * lado, 0), Vector3(-1.0, 0.5 * lado, 0))
			d[Osso.RAIZ] = [Vector3(0, -0.10, 0.12), Vector3(0, 0.30 * lado, 0)]
			d[Osso.TRONCO] = _so(Vector3(-0.34 + sin(t * 8.0) * 0.05, 0.25 * lado, 0))
			d[Osso.CABECA] = _so(Vector3(0.22, 0, sin(t * 8.0) * 0.10))
			return d
		"caido":
			return {
				Osso.TRONCO: _so(Vector3(0.10, 0, 0)),
				Osso.CABECA: _so(Vector3(0.15, 0.35, 0.10)),
				Osso.BRACO_E: _so(Vector3(0.55, 1.15, 0)),
				Osso.BRACO_D: _so(Vector3(0.35, -1.25, 0)),
				Osso.PERNA_E: _so(Vector3(0.35, 0, 0.25)),
				Osso.PERNA_D: _so(Vector3(0.05, 0, -0.25)),
			}
	return {}


func _rugido() -> Dictionary:
	var treme := sin(t * 38.0) * 0.04
	return {
		Osso.RAIZ: [Vector3(0, -0.03, 0), Vector3.ZERO],
		Osso.TRONCO: _so(Vector3(0.28 + treme, 0, 0)),
		Osso.CABECA: _so(Vector3(0.42 + treme, sin(t * 7.0) * 0.18, 0)),
		Osso.BRACO_E: _so(Vector3(0.45 + treme, 1.05, 0)),
		Osso.BRACO_D: _so(Vector3(0.45 - treme, -1.05, 0)),
		Osso.PERNA_E: _so(Vector3(0.12, 0, 0.20)),
		Osso.PERNA_D: _so(Vector3(0.12, 0, -0.20)),
	}


func _braco_do_soco(bate: Vector3, outro: Vector3) -> Dictionary:
	var e := lado < 0.0
	return {
		Osso.BRACO_E: _so(bate if e else outro),
		Osso.BRACO_D: _so(outro if e else bate),
	}
