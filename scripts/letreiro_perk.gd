class_name LetreiroPerk
extends Node3D
## Letreiro de uma máquina de vantagem: o adesivo dela flutuando em cima (dá para achar de longe) e,
## no roteador, o mesmo adesivo no painel da frente e uma cinta na cor da vantagem. No lugar do
## texto solto com nome e preço, que agora ficam no cartão de compra (HudPerks).
## Apagado sem energia, aceso quando dá para comprar, pequeno depois de comprado.

const TAM := 0.62
const APAGADO := Color(0.30, 0.27, 0.36)
const COMPRADO := Color(0.80, 0.78, 0.84)

var _placa: Sprite3D
var _painel: Sprite3D
var _y := 0.0
var _fase := 0.0
var _estado := -1
var _etiquetas: Array = []
var _tw: Tween


func montar(peca: Node3D, id: String, topo: float, dados: Dictionary) -> void:
	name = "Letreiro"
	global_transform = Transform3D(peca.global_basis.orthonormalized(), peca.global_position)
	_y = minf(topo + 0.38, 2.68)
	_fase = peca.global_position.x
	var tex := ItensPerk.icone(dados["icone"])
	_placa = _adesivo(tex, TAM)
	_placa.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_placa.position.y = _y
	if id == "roteador_perk":
		_painel = _adesivo(tex, 0.40)
		_painel.position = Vector3(0, 0.60, 0.262)
		var cinta := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.635, 0.09, 0.475)
		cinta.mesh = caixa
		cinta.position.y = 0.17
		cinta.material_override = Catalogo.material(Color(String(dados["cor"])))
		cinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cinta)
	for l in peca.find_children("*", "Label3D", true, false):
		if not l.has_meta("placa"):
			_etiquetas.append([l, (l as Label3D).visible])
			(l as Label3D).visible = false


func _adesivo(tex: Texture2D, tam: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = tam / 256.0
	s.shaded = false
	s.modulate = APAGADO
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	return s


## 0 apagado, 1 aceso, 2 já comprado.
func mudar(estado: int) -> void:
	if estado == _estado:
		return
	var primeira := _estado < 0
	_estado = estado
	var cor: Color = [APAGADO, Color.WHITE, COMPRADO][estado]
	var esc := 0.62 if estado == 2 else 1.0
	if _tw:
		_tw.kill()
	if _painel:
		_painel.modulate = cor
	if primeira:
		_placa.modulate = cor
		_placa.scale = Vector3.ONE * esc
		return
	_tw = create_tween()
	if estado == 1:  # acende piscando, como letreiro
		for k in 3:
			_tw.tween_callback(_placa.set_modulate.bind(cor))
			_tw.tween_interval(0.05 + 0.04 * k)
			_tw.tween_callback(_placa.set_modulate.bind(APAGADO))
			_tw.tween_interval(0.07)
	_tw.tween_callback(_placa.set_modulate.bind(cor))
	_tw.tween_property(_placa, "scale", Vector3.ONE * esc, 0.35).from(Vector3.ONE * esc * 1.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _estado != 1:
		return
	_fase += delta * 2.2
	_placa.position.y = _y + sin(_fase) * 0.035


## Devolve o texto da peça como estava (ao sair do teste).
func desligar() -> void:
	for e in _etiquetas:
		if is_instance_valid(e[0]):
			(e[0] as Label3D).visible = e[1]
	queue_free()
