class_name HudArmas
extends "res://scripts/hud_combate.gd"
## Fileira das minhas armas, embaixo no meio: aparece ao trocar de arma, mostra o número de cada uma
## (a tecla que a escolhe) e some sozinha. Nada fica na tela enquanto se atira.

const DURACAO := 1.8
const SOME := 0.35
const MAX := 9
const CAIXA := Vector2(82, 42)
const ATUAL := Color("#F7D154")
const OUTRA := Color("#FFF0CF")

var atirador: Atirador
var _t := 0.0


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func ligar(p: Atirador) -> void:
	atirador = p
	atirador.arma_trocada.connect(mostrar)


func mostrar() -> void:
	# com a roda de armas aberta ela já mostra tudo
	if is_instance_valid(atirador) and atirador.donas().size() >= 2:
		_t = DURACAO
		queue_redraw()


## O desenho da arma (o do 2º turbo, se ela chegou nele), ou null se ainda não tem.
static func icone(arma: Dictionary) -> Texture2D:
	var id: String = arma["id"]
	return HudTiro.ICONES_TURBO[id] if HudTiro.ICONES_TURBO.has(id) and Turbo.no_maximo(arma) else HudTiro.ICONES.get(id)


func mostrando() -> bool:
	return _t > 0.0


func _process(delta: float) -> void:
	if _t <= 0.0:
		return
	_t = maxf(_t - delta, 0.0)
	queue_redraw()


## As armas que cabem na fileira: todas, ou MAX em volta da atual. [[número da tecla, índice]]
func vagas() -> Array:
	var donas := atirador.donas()
	var aqui := maxi(donas.find(atirador.indice), 0)
	var de := clampi(aqui - MAX / 2, 0, maxi(donas.size() - MAX, 0))
	var l: Array = []
	for k in range(de, mini(de + MAX, donas.size())):
		l.append([k + 1, donas[k]])
	return l


func _draw() -> void:
	if _t <= 0.0 or not is_instance_valid(atirador):
		return
	modulate.a = clampf(_t / SOME, 0.0, 1.0)
	var lista := vagas()
	var passo := CAIXA.x + 8.0
	var x := size.x * 0.5 - passo * (lista.size() - 1) * 0.5
	for v: Array in lista:
		var arma: Dictionary = atirador.armas[v[1]]
		var atual: bool = v[1] == atirador.indice
		var c := Vector2(x, size.y - 44.0 - (6.0 if atual else 0.0)).round()
		var tam := CAIXA * (1.12 if atual else 1.0)
		_caixa_adesivo(c, tam, 0.0, ATUAL if atual else OUTRA)
		var desenho := icone(arma)
		if desenho:
			var t := HudTiro.TAMANHO_ICONE * (0.95 if atual else 0.85)
			draw_texture_rect(desenho, Rect2(c - t * 0.5 + Vector2(5, 3), t), false)
		else:
			var nome := _cabe(String(arma["nome"]), 11, tam.x - 24.0)
			draw_string(_fonte, c + Vector2(-_largura_texto(nome, 11) * 0.5 + 6, 8), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TINTA)
		if v[0] <= 10:
			var n := str(v[0] % 10)
			var q := c - tam * 0.5 + Vector2(6, 6)
			draw_circle(q, 10.0, TINTA)
			draw_string(_fonte, q + Vector2(-_largura_texto(n, 13) * 0.5, 5), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, BRANCO_HUD)
		x += passo
