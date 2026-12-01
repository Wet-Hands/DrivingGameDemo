# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## CenterContainer that draws its children larger (or smaller) around their center.
## Scales everything uniformly (text, buttons, toggles, sliders), so the default theme
## keeps its proportions. Clicks and focus follow the scaled controls automatically.
class_name ScaledCenterContainer
extends CenterContainer

@export var content_scale := 1.45:
	set(value):
		content_scale = value
		queue_sort()


func _notification(what : int) -> void:
	# Runs after CenterContainer has sized and centered each child.
	if what == NOTIFICATION_SORT_CHILDREN:
		for child in get_children():
			if child is Control:
				var control := child as Control
				control.pivot_offset = control.size * 0.5
				control.scale = Vector2.ONE * content_scale
