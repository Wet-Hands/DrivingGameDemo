# Driving Game Demo

A physics-driven ATV racing prototype built from scratch in **Godot 4.7** with GDScript and Jolt Physics.

You can race three laps of a dirt track against a ghost of your best lap, or try the vehicle's handling in a test area. It plays on keyboard, gamepad or touchscreen. The vehicle doesn't use Godot's built-in `VehicleBody3D`: suspension, tire grip, drivetrain, differential and air control are written by hand on a plain `RigidBody3D`. Every force acting on it can be drawn on screen and tuned from the Inspector.

<!-- TODO: replace with your demo video or a GIF -->
**Link to Playable Web Build:** https://portfolio.daybuilt.net/games.html#driving-game-demo

---

## Highlights

- **Racing.** A 374 m dirt loop with whoops, a tabletop jump, a mud pit and a sand trap. Laps are timed through 8 checkpoints that must be taken in order. Your best lap and best race are saved, and a **ghost of your best lap** races alongside you.
- **Hand-written vehicle physics.** Sphere-swept suspension, a per-tire grip budget, weight transfer, a locked or open rear differential, and speed-sensitive steering.
- **Surfaces.** Asphalt, dirt, grass, mud and sand each change grip, rolling resistance and dust color. Adding a surface means tagging a collider; no code changes.
- **Rider weight shift.** Leaning moves the center of mass. In the air it controls pitch, for backflips and frontflips.
- **Three input methods.** Keyboard and mouse, analog gamepad, and an on-screen touch layout that appears automatically on phones.
- **Debug view.** Press F3 to draw every force on the vehicle as a colored arrow.
- **Automated builds.** GitHub Actions exports Windows and Linux builds on every push to `main`.

## Controls

| Action | Keyboard / Mouse | Gamepad |
|---|---|---|
| Throttle / brake (reverses when stopped) | W / S | Right / left trigger (analog) |
| Steer (also leans the rider into the turn; no effect in the air) | A / D | Left stick X (analog) |
| Lean forward / back (shifts weight; pitches in the air) | Up / Down arrows | Left stick Y |
| Orbit camera | Mouse | Right stick |
| Zoom camera | Mouse wheel, `=` / `-` | D-pad up / down |
| Reset vehicle | R | Y / Triangle |
| Pause (restart, reset, settings, main menu) | Esc | Start |
| Toggle force debug arrows | F3 | Back / Select |

If the ATV ends up on its side or roof, it rights itself after 2.5 seconds, with an on-screen countdown.

### Touchscreen

On phones and tablets an on-screen layout appears automatically, with multi-touch support:

- **Bottom left:** an analog stick. Left and right steer; up and down lean the rider.
- **Bottom right:** **Gas** and **Brake** buttons.
- **Top right:** **Forces**, **Reset** and **Pause**.
- **Empty screen:** drag to orbit the camera.

The Android back button works like Esc. The layout respects notches and safe areas, and the HUD moves the speedometer out from under the Gas button.

To try the touch layout on desktop, tick `force_visible` on `Hud/TouchControls` and enable *Project Settings > Input Devices > Pointing > Emulate Touch From Mouse*.

## Game modes

- **Race** (`scenes/dirt_track/`): 3 laps of the dirt loop. The HUD shows speed, current surface, lap count, and last and best lap times. Records and the ghost are saved to `user://race_records.cfg`, separately for each track.
- **Free Roam** (`scenes/proving_grounds/`): a test area with one station per behavior. It has a drag strip with distance gates, a tabletop jump into a wall of physics boxes, a slalom, a skid pad, washboard, moguls, a hill climb, kicker ramps, and asphalt, grass, mud and sand test lanes.

## Running the project

1. Install [Godot 4.7](https://godotengine.org/download) (standard build; no C# needed).
2. Clone the repository:
   ```bash
   git clone https://github.com/Wet-Hands/DrivingGameDemo.git
   ```
3. In the Godot Project Manager, choose **Import** and select `project.godot`.
4. Press **F5**, then choose **Race** or **Free Roam**.

Ready-made Windows and Linux builds are attached to each run in the repository's **Actions** tab.

## How the vehicle works

The ATV is a single `RigidBody3D` (`VehicleController3D`) with four `ShapeCastWheel`s. Each wheel sweeps a wheel-sized sphere down its suspension travel instead of casting a single ray. That gives the tire real size: it hits steps, ramp lips and logs with its leading edge, and it rolls over gaps a ray would drop into.

Every physics step runs in two passes. Suspension runs first for all four wheels, so each tire knows its actual load before any tire forces are worked out. Then, for each wheel:

1. **Suspension.** A spring and damper push the wheel against the ground. That force is the wheel's **load**. The spring can tilt toward the contact normal, so a bump pushes the ATV back as a real tire would.
2. **Forward and back.** Drive force follows an acceleration curve over speed. Braking, engine braking and rolling resistance always oppose motion, and they're capped so they stop the wheel instead of pushing it backwards.
3. **Sideways.** A cornering force cancels part of the tire's sideways slip.
4. **Grip budget.** The combined force is limited to `tire_grip × load`. With `prioritize_cornering_grip` on, cornering takes its share of grip first and drive or braking gets what's left, a form of traction control. Throttle then can't break the rear loose mid-corner. Turn it off for a driftier feel.

Because grip comes from each tire's real load, braking, cornering and rider lean all move grip between tires.

**Differential.** `LOCKED` is the default, like a real ATV's solid rear axle: both rear wheels are pushed toward the same speed. It keeps driving with one wheel in the air but scrubs in tight turns. `OPEN` splits drive equally, so the wheel with the least grip limits both. In a full-lock test at 60% throttle, the locked diff held 4.3 m/s on a 3.0 m radius; the open diff held 7.3 m/s on a 3.6 m radius.

**Surfaces.** A `SurfaceType` resource (`assets/surfaces/*.tres`) scales grip and rolling resistance and sets dust color and amount. To use one, give a collider (or a parent node such as a `CSGCombiner3D`) a `surface` metadata entry. Untagged ground uses the vehicle's `default_surface`. Measured top speeds on the race track: dirt 20.3 m/s, grass 14.4, mud 13–15. Sand has very low grip, so the ATV keeps sliding straight when steered at speed.

**Air control.** In the air, steering does nothing, so line up before takeoff. Forward and back lean pitches the ATV. With no lean input, pitch eases to match the flight path and roll levels itself, so jumps land cleanly by default.

**Stability.** A low custom center of mass, speed-sensitive steering lock (25° at a standstill down to 8° at top speed), and an adjustable `roll_torque_reduction` that applies tire forces closer to center-of-mass height.

**Data-driven layout.** Each wheel has `is_motor` (receives drive) and `is_steering` (turned by input) flags, so drivetrain layout is set in the scene, not in code.

### Camera

`CameraSpringArm` follows the ATV's position and its heading flattened onto the ground, so the view never rolls with the body. It stops following heading while the ATV is on its side or upside down. Position, heading and zoom are all smoothed.

### Force debug arrows

`DebugArrows3D` draws every force applied to the vehicle (F3 to toggle):

| Color | Force |
|---|---|
| Green | Suspension |
| Blue | Drive, brake and rolling resistance |
| Red | Cornering grip |
| Yellow | Tire at its grip limit (sliding) |
| Purple | Air drag |
| Black | Weight (from the center of mass) |
| White | Velocity |

### Tuning

Every value is exposed in the Inspector, grouped:

| Group | Key settings |
|---|---|
| Engine | `acceleration`, `max_speed`, `max_reverse_speed`, `acceleration_curve`, `differential` |
| Brakes & Resistance | `brake_deceleration`, `rolling_resistance`, `engine_braking_deceleration`, `air_drag`, `hold_when_stopped` |
| Steering | `tire_turn_speed`, `tire_max_turn_degrees`, `tire_max_turn_degrees_at_speed` |
| Stability | `center_of_mass_offset`, `tire_grip`, `prioritize_cornering_grip`, `roll_torque_reduction`, `default_surface` |
| Rider | `lean_shift_lateral`, `lean_shift_longitudinal`, `air_pitch_rate`, `air_auto_level` |
| Reset | `auto_reset_delay`, `flipped_threshold` |

## Project structure

```
scenes/
  main/                 Entry point: loads the level and player, handles restart and main menu
  main_menu/            Main menu and settings (volume, fullscreen, vsync)
  dirt_track/           Race level
  proving_grounds/      Free Roam test level
  hud/ pause_menu/ settings_panel/
  vehicle_controller/   ATV scene, physics controller and chase camera
scripts/
  autoload/utility/     Ref (node references) and Bus (global signals)
  nodes/atv/            ShapeCastWheel (in use), RayCastWheel (original, kept for comparison), WheelDust
  nodes/race/           Checkpoint and RaceTrack (laps, timing, records, ghost)
  nodes/user_interface/touch/  TouchInput, TouchButton, TouchJoystick, TouchControls
  nodes/debug/          DebugArrows3D
  resources/            SurfaceType
  nodes/component_base/ Shared base classes
assets/
  surfaces/             Surface presets: asphalt, dirt, grass, mud, sand
  dev_assets/           Kenney prototype textures (CC0)
.github/workflows/      Windows and Linux export on every push to main
```

## Built with

- [Godot 4.7](https://godotengine.org/) and GDScript
- Jolt Physics (Godot's built-in 3D physics option)
- GitHub Actions for automated builds
- Git, with [Conventional Commits](https://www.conventionalcommits.org/)
