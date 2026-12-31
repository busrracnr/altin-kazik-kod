class_name Karanlik
extends CanvasLayer
## Odayı karartır; ışık halkası ya kamın çevresindedir ya da haritada sabit bir yerdedir (Celbegen'in
## ay ışığı). hedef 0–1 arası koyuluktur.

const GOLGE := """
shader_type canvas_item;
uniform vec2 merkez;
uniform float yaricap = 100.0;
uniform float koyuluk = 0.0;
uniform vec4 renk : source_color = vec4(0.02, 0.02, 0.07, 1.0);
varying vec2 yer;
void vertex() { yer = VERTEX; }
void fragment() {
	vec2 f = yer - merkez;
	f.y /= 0.7;
	float d = floor(length(f) / 6.0) * 6.0;
	COLOR = vec4(renk.rgb, koyuluk * smoothstep(yaricap * 0.72, yaricap * 1.15, d));
}
"""

var kam: Node2D
var hedef := 0.0
var yaricap := 100.0
## Sonsuz: ışık kamı izler.
var merkez := Vector2.INF
var _koyuluk := 0.0
var _yaricap := 100.0
var _perde: ColorRect


func _ready() -> void:
	layer = 4
	_perde = ColorRect.new()
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	var golge := Shader.new()
	golge.code = GOLGE
	var m := ShaderMaterial.new()
	m.shader = golge
	_perde.material = m
	_perde.visible = false
	add_child(_perde)


func _process(delta: float) -> void:
	_koyuluk = move_toward(_koyuluk, hedef, delta * 1.4)
	_yaricap = move_toward(_yaricap, yaricap, delta * 220.0)
	_perde.visible = _koyuluk > 0.01
	if not _perde.visible:
		return
	var yer := merkez
	if not yer.is_finite():
		yer = kam.global_position + Vector2(0, -20) if is_instance_valid(kam) else Vector2.ZERO
	var m := _perde.material as ShaderMaterial
	m.set_shader_parameter("merkez", get_viewport().get_canvas_transform() * yer)
	m.set_shader_parameter("yaricap", _yaricap)
	m.set_shader_parameter("koyuluk", _koyuluk)
