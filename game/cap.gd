extends CompositorEffect

const MOST := 16.0
const CODE := "#version 450
layout(local_size_x = 8, local_size_y = 8) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D shot;
layout(push_constant) uniform Push { vec4 most; } push;
void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(at, imageSize(shot)))) {
		return;
	}
	vec4 seen = imageLoad(shot, at);
	if (!all(lessThanEqual(seen.rgb, push.most.xyz))) {
		imageStore(shot, at, vec4(mix(min(seen.rgb, push.most.xyz), vec3(0.0), isnan(seen.rgb)), seen.a));
	}
}"

var _device := RenderingServer.get_rendering_device()
var _shader: RID
var _pipe: RID


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	RenderingServer.call_on_render_thread(_build)


func _build() -> void:
	var source := RDShaderSource.new()
	source.source_compute = CODE
	_shader = _device.shader_create_from_spirv(_device.shader_compile_spirv_from_source(source))
	_pipe = _device.compute_pipeline_create(_shader)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _shader.is_valid():
		RenderingServer.free_rid(_shader)


func _render_callback(_type: int, data: RenderData) -> void:
	var buffers: RenderSceneBuffersRD = data.get_render_scene_buffers()
	var size := buffers.get_internal_size()
	var shot := RDUniform.new()
	shot.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	shot.add_id(buffers.get_color_layer(0))
	var push := PackedFloat32Array([MOST, MOST, MOST, 0.0]).to_byte_array()
	var list := _device.compute_list_begin()
	_device.compute_list_bind_compute_pipeline(list, _pipe)
	_device.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_shader, 0, [shot]), 0)
	_device.compute_list_set_push_constant(list, push, push.size())
	_device.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	_device.compute_list_end()
