class_name HudGato
extends "res://scripts/hud_combate.gd"
## Fala do Gato no Endless: adesivo pequeno embaixo, no meio, com o retrato dele. Não para o jogo,
## não pede tecla e some sozinho. Fica longe da mira e dos números dos cantos.

signal letra(c: String)

const LETRAS_POR_SEG := 34.0
const LARGO := 440.0
const FOTO := 92.0
const TAM := 17
const LINHA := 22.0
## Do pé da tela até o pé do adesivo: em cima da fileira de armas.
const Y := 118.0
const LARANJA := Color("#F2994B")
const CREME := Color("#FFF0CF")

var texto := ""
var expressao := ""
var _linhas_txt := PackedStringArray()
var _letras := 0.0
var _fica := 0.0
var _entra := 0.0
var _fotos := {}


func _ready() -> void:
	super()
	visible = false


func mostrar(t: String, cara: String) -> void:
	texto = t
	expressao = cara
	_linhas_txt = _linhas(t, TAM, LARGO - FOTO - 34.0)
	_letras = 0.0
	_entra = 0.0
	_fica = 2.0 + t.length() * 0.035
	visible = true


func esconder() -> void:
	visible = false


## O texto ainda está aparecendo.
func escrevendo() -> bool:
	return visible and _letras < texto.length()


func _process(delta: float) -> void:
	if not visible:
		return
	_entra = minf(_entra + delta / 0.18, 1.0)
	if escrevendo():
		var antes := int(_letras)
		_letras += delta * LETRAS_POR_SEG
		if int(_letras) > antes and antes < texto.length():
			letra.emit(texto[antes])
	else:
		_fica -= delta
		if _fica <= -0.25:
			visible = false
	queue_redraw()


func _foto() -> Texture2D:
	var nome := "gato" + ("_" + expressao if expressao != "" else "")
	if escrevendo() and fmod(_letras, 6.0) < 3.4:
		nome += "_falando"
	if not _fotos.has(nome):
		var caminho := "%s/%s.png" % [Cenas.RETRATOS, nome]
		_fotos[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _fotos[nome]


func _draw() -> void:
	var some := clampf(1.0 + _fica / 0.25, 0.0, 1.0)
	var alt := maxf(LINHA * _linhas_txt.size() + 26.0, 58.0)
	var salto := 1.0 + 0.10 * sin(_entra * PI)
	var c := Vector2(size.x * 0.5, size.y - Y - alt * 0.5 + 24.0 * pow(1.0 - _entra, 2.0) + 10.0 * (1.0 - some)).round()
	var a := minf(_entra * 2.0, 1.0) * some
	modulate.a = a
	_caixa_adesivo(c, Vector2(LARGO, alt) * salto, -0.008, CREME)
	# retrato maior que o adesivo, saindo por cima dele
	var x := c.x - LARGO * 0.5
	var foto := _foto()
	if foto:
		var pe := c.y + alt * 0.5 - 4.0
		draw_texture_rect_region(foto, Rect2(x + 2.0, pe - FOTO, FOTO, FOTO), Rect2(28, 20, 214, 214))
	_caixa_adesivo(Vector2(x + FOTO + 38.0, c.y - alt * 0.5 - 2.0), Vector2(58, 22), -0.05, LARANJA, 2)
	draw_string(_fonte, Vector2(x + FOTO + 38.0 - _largura_texto("GATO", 13) * 0.5, c.y - alt * 0.5 + 3.0), "GATO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TINTA)
	var resta := int(_letras)
	var y := c.y - (_linhas_txt.size() - 1) * LINHA * 0.5 + 8.0
	for l in _linhas_txt:
		if resta <= 0:
			break
		draw_string(_fonte, Vector2(x + FOTO + 14.0, y), l.left(resta), HORIZONTAL_ALIGNMENT_LEFT, -1, TAM, TINTA)
		resta -= l.length() + 1
		y += LINHA
