# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Global signal bus for decoupled communication between systems.
extends Node

@warning_ignore("unused_signal") # Emitted by MainMenu, connected in Main.
signal on_play_button_pressed
