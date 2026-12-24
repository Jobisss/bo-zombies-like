extends CanvasLayer
## Renderiza só o mundo em baixa resolução. O HUD continua no viewport principal.

## Altura (em pixels) em que o mundo é desenhado. 360 = PS1 de verdade; 0 = resolução cheia da tela.
## O jogador escolhe em F2 > Outros > Nitidez (main guarda em user://opcoes.cfg).
const ALTURAS := [360, 540, 720, 0]
const NOMES_ALTURA := ["PS1 (360 linhas)", "Média (540)", "HD (720)", "Cheia (tela toda)"]
static var altura := 720
const COR_PALETIZADA := """
shader_type canvas_item;
render_mode unshaded;

// Acabamento de cor: curva de contraste, cor mais viva, sombra puxada para o violeta e cantos da
// tela um pouco mais escuros. São só contas (nenhuma leitura de textura a mais).

vec3 acabar(vec3 c, vec2 uv) {
	float y = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 v = max(mix(vec3(y), c, 1.16), 0.0);
	v = mix(v, v * v * (3.0 - 2.0 * v), 0.35);
	v += vec3(0.020, 0.008, 0.042) * (1.0 - y) * (1.0 - y);
	vec2 d = uv - 0.5;
	// o que já é claro (luminária acesa no canto) quase não escurece
	v *= 1.0 - 0.34 * (1.0 - 0.7 * y) * smoothstep(0.18, 0.62, dot(d, d) * 1.25);
	return v;
}

void fragment() {
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 grade = mod(pixel, 2.0);
	float limiar = (2.0 * grade.x + 3.0 * grade.y - 4.0 * grade.x * grade.y) * 0.25 - 0.375;
	vec3 cor = acabar(texture(TEXTURE, UV).rgb, UV);
	COLOR = vec4(clamp(floor(cor * 31.0 + 0.5 + limiar), 0.0, 31.0) / 31.0, 1.0);
}
"""

var _visor: SubViewport
var _camera: Camera3D
var _origem: Camera3D
var _tela: TextureRect
var _visor_principal: Viewport
var _desabilitado_antes := false


func _ready() -> void:
	layer = -1
	process_priority = 100
	_visor_principal = get_viewport()
	_visor = SubViewport.new()
	_visor.name = "ViewportPS1"
	_visor.gui_disable_input = true
	_visor.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_visor)
	_camera = Camera3D.new()
	_visor.add_child(_camera)
	_tela = TextureRect.new()
	_tela.texture = _visor.get_texture()
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = COR_PALETIZADA
	var material := ShaderMaterial.new()
	material.shader = shader
	_tela.material = material
	add_child(_tela)
	_tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela.hide()
	_visor_principal.size_changed.connect(_redimensionar)
	if get_window() != _visor_principal:
		get_window().size_changed.connect(_redimensionar)
	set_process(false)


func ligar(camera_de_jogo: Camera3D) -> void:
	if _origem != null:
		return
	_origem = camera_de_jogo
	_desabilitado_antes = _visor_principal.disable_3d
	_visor.world_3d = _visor_principal.find_world_3d()
	_redimensionar()
	_camera.make_current()
	_visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_visor_principal.disable_3d = true
	_tela.show()
	_sincronizar_camera()
	set_process(true)


func desligar() -> void:
	if _origem == null:
		return
	_origem = null
	_visor_principal.disable_3d = _desabilitado_antes
	_visor.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_tela.hide()
	set_process(false)


func _exit_tree() -> void:
	if is_instance_valid(_visor_principal) and is_instance_valid(_origem):
		_visor_principal.disable_3d = _desabilitado_antes


func ativo() -> bool:
	return _origem != null


## Altura em pixels em que o mundo está sendo desenhado agora.
func altura_visor() -> int:
	return _visor.size.y


func definir_altura(a: int) -> void:
	altura = a
	_redimensionar()


func _redimensionar() -> void:
	# tamanho de verdade da janela em pixels (com stretch canvas_items o rect visível fica em 1280x720)
	var tamanho := Vector2(get_window().size)
	var rect := _visor_principal.get_visible_rect().size
	if rect.y > 0.0 and absf(tamanho.x / maxf(tamanho.y, 1.0) - rect.x / rect.y) > 0.01:
		tamanho = Vector2(tamanho.y * rect.x / rect.y, tamanho.y)
	var escala := 1.0 if altura <= 0 else minf(1.0, altura / maxf(1.0, tamanho.y))
	_visor.size = Vector2i((tamanho * escala).round()).max(Vector2i(2, 2))


func _process(_delta: float) -> void:
	_sincronizar_camera()


func _sincronizar_camera() -> void:
	if not is_instance_valid(_origem):
		return
	_camera.global_transform = _origem.global_transform
	_camera.fov = _origem.fov
	_camera.near = _origem.near
	_camera.far = _origem.far
