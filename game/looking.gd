extends "res://reflection.gd"

const FACE := Vector2(5.7, 4.5)
const THICK := 0.06


func _ready() -> void:
	super()
	size = Vector2i(646, 510)
	msaa_3d = Viewport.MSAA_2X
	set_process(false)


func look(sheet: Transform3D, eye: Camera3D, wanted: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if wanted else SubViewport.UPDATE_DISABLED
	if not wanted:
		return
	_match(eye.get_world_3d().environment)
	var from := eye.get_global_transform_interpolated().origin
	var turned := sheet.orthonormalized()
	if (turned.affine_inverse() * from).z < 0.0:
		turned = turned * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	turned = turned.translated_local(Vector3(0, 0, THICK))
	var p := turned.affine_inverse() * from
	_lens.global_transform = turned * Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(p.x, p.y, -p.z))
	_lens.set_frustum(FACE.y, Vector2(p.x, -p.y), maxf(p.z, 0.05), p.z + FAR)
