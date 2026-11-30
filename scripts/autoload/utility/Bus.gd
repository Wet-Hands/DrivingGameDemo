# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Global signal bus for decoupled communication between systems.
## Signals are emitted from other scripts, so Godot can't see them used here.
extends Node

@warning_ignore_start("unused_signal")

## MainMenu -> Main: start driving. mode is &"race" or &"free_roam".
signal on_play_button_pressed(mode : StringName)
## PauseMenu -> Main: reload the current level from scratch.
signal on_restart_requested
## PauseMenu -> Main: leave the level and return to the main menu.
signal on_main_menu_requested
