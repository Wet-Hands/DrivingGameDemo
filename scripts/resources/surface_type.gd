# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## How a ground material affects the tires. Tag a collider (or any ancestor of it)
## with metadata "surface" = a SurfaceType; untagged ground uses the vehicle's default.
class_name SurfaceType
extends Resource

const META_KEY := &"surface"

@export var display_name := "Dirt"
## Multiplies the vehicle's tire_grip.
@export var grip_multiplier := 1.0
## Multiplies the vehicle's rolling_resistance. High values bog the vehicle down (mud, sand).
@export var rolling_resistance_multiplier := 1.0
@export var dust_color := Color(0.55, 0.45, 0.33, 0.6)
## 0 = no particles kicked up, 1 = heavy spray.
@export_range(0.0, 1.0) var dust_amount := 0.5


## Finds the surface tagged on a collider or its nearest tagged ancestor, else null.
static func find_for(collider : Object) -> SurfaceType:
	var node := collider as Node
	while node:
		if node.has_meta(META_KEY):
			return node.get_meta(META_KEY) as SurfaceType
		node = node.get_parent()
	return null
