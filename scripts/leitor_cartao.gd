class_name LeitorCartao
extends Node3D
## Leitor ao lado do portão do Galpão. Sem cartão: apagado. Com o cartão do Encarregado: luz
## vermelha e quantas rodadas faltam. Liberou: verde. A frente é +Z.

const VERMELHO := Color("#E8505B")
const VERDE := Color("#7FE0B0")
const APAGADO := Color("#5A5068")
## Fenda por onde o cartão passa (para a mão mirar).
const FENDA := Vector3(0.115, 0.0, 0.07)

var _luz: MeshInstance3D
var _visor: Label3D


func _init(fonte: Font) -> void:
	name = "LeitorCartao"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tinta := Color("#2A1B2E")
	Chefes._caixa(st, Vector3(0, 0, 0.03), Vector3(0.36, 0.48, 0.06), tinta)
	Chefes._caixa(st, Vector3(-0.03, 0, 0.05), Vector3(0.26, 0.43, 0.07), Color("#F5C46B"))
	Chefes._caixa(st, Vector3(0.145, 0, 0.05), Vector3(0.05, 0.43, 0.07), Color("#C9773A"))
	Chefes._caixa(st, Vector3(-0.03, 0.09, 0.085), Vector3(0.21, 0.16, 0.012), tinta)
	Chefes._caixa(st, Vector3(-0.03, -0.13, 0.087), Vector3(0.13, 0.085, 0.008), Color("#F6EBDD"))
	Chefes._caixa(st, Vector3(-0.03, -0.108, 0.090), Vector3(0.13, 0.024, 0.008), Color("#F28C28"))
	add_child(Chefes.malha_de(st, "Corpo"))
	_luz = MeshInstance3D.new()
	_luz.name = "Luz"
	var m := SphereMesh.new()
	m.radius = 0.045
	m.height = 0.09
	m.radial_segments = 10
	m.rings = 5
	_luz.mesh = m
	_luz.position = Vector3(-0.03, 0.27, 0.05)
	_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_luz)
	_visor = Label3D.new()
	_visor.name = "Visor"
	_visor.font = fonte
	_visor.font_size = 64
	_visor.pixel_size = 0.0021
	_visor.outline_size = 0
	_visor.position = Vector3(-0.03, 0.09, 0.095)
	add_child(_visor)
	mostrar(-1)


## -1 = sem cartão; 0 = liberado; n = faltam n rodadas.
func mostrar(rodadas: int) -> void:
	var cor := APAGADO if rodadas < 0 else (VERDE if rodadas == 0 else VERMELHO)
	_luz.material_override = Catalogo.material(cor, rodadas >= 0)
	_visor.modulate = cor
	_visor.text = "--" if rodadas < 0 else ("OK" if rodadas == 0 else str(rodadas))
