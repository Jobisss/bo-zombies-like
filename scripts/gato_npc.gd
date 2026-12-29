class_name GatoNpc
extends ModeloGato
## O Gato vivendo sozinho: senta, deita, dorme, se lambe, boceja e se espreguiça quando ninguém está
## por perto; quando você chega, acorda, senta e te segue com os olhos.
## Na história (peça "Gato" do Montador) ele conversa pela Cenas: a expressão da fala vira a cara
## dele, e "@gesto gato lamber" no .txt faz o gesto junto (GESTOS do ModeloGato).
## No Endless quem fala por ele é o GatoEndless.

const PERTO := 5.0
const ALTURA_OLHO := 1.5

var jogador: Node3D
var conversando := false
## Pode dormir quando está longe do jogador.
var dorme := true
var _t_pose := randf_range(8.0, 16.0)
var _t_gesto := randf_range(3.0, 6.0)


## Troca as caixinhas da peça pelo modelo (PessoaNpc.vestir chama). A colisão continua a mesma.
static func vestir(no: Node3D, variante: int) -> void:
	for f in no.get_children():
		if f is MeshInstance3D:
			no.remove_child(f)
			f.free()
	var g := GatoNpc.new()
	g.pelagem = variante
	no.set_meta("gato", g)
	no.add_child(g)


static func de(no: Node3D) -> GatoNpc:
	return no.get_meta("gato") if no.has_meta("gato") else null


## Na história: liga a cara dele às falas.
func ligar(j: Node3D, dialogo: Dialogo) -> void:
	jogador = j
	dialogo.fala_comecou.connect(_fala_comecou)
	dialogo.fala_completa.connect(func(_f: Dictionary) -> void: falando = false)
	dialogo.acabou.connect(func(_proxima: String) -> void:
		conversando = false
		falando = false
		expressao = "")


func _fala_comecou(f: Dictionary) -> void:
	falando = false
	if Cenas.chave_de(String(f.get("nome", ""))) == "gato":
		conversando = true
		falando = true
		expressao = String(f.get("expressao", ""))
		if String(f["texto"]).to_lower().contains("miau"):
			fazer("miar")
	var pedido: Array = f.get("gesto", [])
	if pedido.size() == 2 and pedido[0] == "gato":
		conversando = true
		if GESTOS.has(pedido[1]):
			gesto = ""
			fazer(pedido[1])


func perto_do_jogador() -> bool:
	return is_instance_valid(jogador) and jogador.global_position.distance_to(global_position) < PERTO


func _process(delta: float) -> void:
	_viver(delta)
	super(delta)


func _viver(delta: float) -> void:
	if andando > 0.05:
		return
	var perto := perto_do_jogador()
	olhar = jogador.global_position + Vector3.UP * ALTURA_OLHO if perto or conversando else Vector3.INF
	if perto or conversando:
		if pose == "dormindo":
			fazer("bocejar")
		pose = "sentado"
		_t_pose = 7.0
	else:
		_t_pose -= delta
		if _t_pose <= 0.0:
			_t_pose = randf_range(12.0, 24.0)
			var antes := pose
			pose = {"sentado": "deitado", "deitado": "dormindo" if dorme else "sentado", "dormindo": "sentado"}[pose]
			if antes == "dormindo":
				fazer("espreguicar")
	if conversando or pose == "dormindo":
		return
	_t_gesto -= delta
	if _t_gesto <= 0.0:
		_t_gesto = randf_range(5.0, 10.0)
		if perto:
			fazer(["piscar_lento", "piscar_lento", "lamber"].pick_random())
		else:
			fazer(["lamber", "lamber", "bocejar"].pick_random() if pose == "sentado" else "bocejar")
