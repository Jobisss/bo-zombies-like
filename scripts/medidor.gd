extends Label
## Visível no Montador e opcional no teste (F3). Fica vermelho ao passar do orçamento da GT 710.

const MAX_TRIANGULOS := 120000
const MAX_DRAW_CALLS := 250

var _tempo := 0.0


func _ready() -> void:
	# no meio, em baixo (acima da linha de estado do Montador; não fica embaixo dos painéis)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -260.0
	offset_right = 260.0
	offset_top = -62.0
	offset_bottom = -38.0
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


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
