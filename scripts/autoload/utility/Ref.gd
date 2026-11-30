# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Global references to the main scene's root nodes. Filled in by Main on startup.
extends Node

var level_root : Node3D
var entity_root : Node3D

var hud_root : MenuRoot
var main_menu_root : MenuRoot
var pause_root : MenuRoot
var debug_root : MenuRoot

## The vehicle being driven, or null while in the main menu.
var player : VehicleController3D
## The active race, or null in free roam / menus. Set by RaceTrack itself.
var race : RaceTrack
