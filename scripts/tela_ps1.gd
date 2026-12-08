extends CanvasLayer
## Renderiza só o mundo em baixa resolução. O HUD continua no viewport principal.

const ALTURA := 360
const COR_PALETIZADA := """
shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 grade = mod(pixel, 2.0);
	float limiar = (2.0 * grade.x + 3.0 * grade.y - 4.0 * grade.x * grade.y) * 0.25 - 0.375;
	vec3 cor = texture(TEXTURE, UV).rgb;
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


func _redimensionar() -> void:
	var tamanho := _visor_principal.get_visible_rect().size
	var escala := minf(1.0, ALTURA / maxf(1.0, tamanho.y))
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
