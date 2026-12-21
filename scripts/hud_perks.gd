class_name HudPerks
extends "res://scripts/hud_combate.gd"
## Bolinhas das vantagens que o jogador tem, em cima do adesivo de vida (canto de baixo, à esquerda).

var perks: Node


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(perks) or perks.tem.is_empty():
		return
	var base := Vector2(MARGEM + 16, size.y - MARGEM - 104).round()
	for k in perks.tem.size():
		var nome: String = perks.tem[k]
		var d: Dictionary = perks.LISTA[nome]
		var c := base + Vector2(k * 38, 0)
		draw_circle(c, 17.0, CONTORNO)
		draw_circle(c, 14.0, Color(String(d["cor"])))
		draw_circle(c + Vector2(-5, -6), 3.0, Color(1, 1, 1, 0.55))
		var letra := String(d["letra"])
		var w := _largura_texto(letra, 18)
		draw_string(_fonte, c + Vector2(-w * 0.5, 7), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, TINTA)
