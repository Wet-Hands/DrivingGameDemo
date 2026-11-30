# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Dust / mud spray kicked up at a wheel's contact patch. Fully procedural: no textures.
## Driven every physics step by the vehicle through update_dust().
class_name WheelDust
extends GPUParticles3D

var _process_material := ParticleProcessMaterial.new()


func _init() -> void:
	amount = 32
	lifetime = 0.9
	emitting = false
	local_coords = false # Particles stay where they were kicked up instead of following the car.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_process_material.direction = Vector3.UP
	_process_material.spread = 55.0
	_process_material.initial_velocity_min = 0.6
	_process_material.initial_velocity_max = 2.0
	_process_material.gravity = Vector3(0.0, -2.0, 0.0)
	_process_material.damping_min = 1.0
	_process_material.damping_max = 2.0
	_process_material.scale_min = 0.6
	_process_material.scale_max = 1.2
	_process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	_process_material.emission_sphere_radius = 0.15

	# Puffs grow and fade out over their life.
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.4))
	scale_curve.add_point(Vector2(1.0, 1.0))
	var scale_texture := CurveTexture.new()
	scale_texture.curve = scale_curve
	_process_material.scale_curve = scale_texture

	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	_process_material.color_ramp = fade_texture
	process_material = _process_material

	# Low-poly spheres read as soft puffs without needing a texture.
	var puff := SphereMesh.new()
	puff.radius = 0.14
	puff.height = 0.28
	puff.radial_segments = 8
	puff.rings = 4
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = material
	draw_pass_1 = puff


## intensity 0..1 scales how many particles spawn; 0 stops emitting.
func update_dust(contact : Vector3, intensity : float, color : Color) -> void:
	global_position = contact
	emitting = intensity > 0.05
	amount_ratio = clampf(intensity, 0.0, 1.0)
	_process_material.color = color
