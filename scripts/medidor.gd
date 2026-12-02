extends Label
## Medidor de desempenho sempre visível. Fica vermelho quando passa do orçamento da GT 710.

const MAX_TRIANGULOS := 120000
const MAX_DRAW_CALLS := 250

var _tempo := 0.0


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -440.0
	offset_right = -8.0
	offset_top = 8.0
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo < 0.25:
		return
	_tempo = 0.0
	var fps := Engine.get_frames_per_second()
	var tris := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var chamadas := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	text = "FPS %d | triângulos %d / %d | draw calls %d / %d" % [
		fps, tris, MAX_TRIANGULOS, chamadas, MAX_DRAW_CALLS]
	var estourou := tris > MAX_TRIANGULOS or chamadas > MAX_DRAW_CALLS or fps < 55
	add_theme_color_override("font_color", Color(0.85, 0.15, 0.2) if estourou else Color(0.15, 0.17, 0.22))
