# DrivingGameDemo

A physics-driven, arcade-tuned ATV controller for **Godot 4.7** (Jolt Physics).

Unlike most of my recent Godot projects, this is not based on my work on the LibreGames Game Template, as I want to try a few new things.

## Controls

| Action | Keyboard / Mouse | Gamepad |
|---|---|---|
| Throttle / brake (reverse when stopped) | W / S | Right / left trigger (analog) |
| Steer (also leans the rider into the turn; no effect in the air) | A / D | Left stick X (analog) |
| Lean forward / back (shifts weight; pitches in the air) | Up / Down arrows | Left stick Y |
| Orbit camera | Mouse | Right stick |
| Zoom camera | Mouse wheel, `=` / `-` | D-pad up / down |
| Reset vehicle | R | Y / Triangle |
| Pause (restart, reset, settings, main menu) | Esc | Start |
| Toggle force debug arrows | F3 | Back / Select |

The car also rights itself automatically after sitting flipped for 2.5 s (with an on-screen countdown).

## Mobile (Android / iOS)

On touchscreens an on-screen layout appears automatically (multi-touch, default theme look):
a **stick** bottom-left (steer on X, rider lean on Y, analog), **Gas** and **Brake** bottom-right,
and **Forces / Reset / Pause** top-right. Drag on empty screen to orbit the camera. The Android
back button acts like Esc (back out of menus, pause while driving, quit from the main menu).

Project setup for mobile: landscape (sensor) orientation, ETC2/ASTC texture compression enabled,
Mobile renderer with automatic OpenGL fallback, SSAO switched off outside Forward+, safe-area
insets for notches, and Fullscreen/VSync settings hidden on phones.

To test the touch layout on desktop, tick `force_visible` on `Hud/TouchControls` and enable
*Project Settings > Input Devices > Pointing > Emulate Touch From Mouse*.

## Game modes

- **Race** - a 374 m dirt loop (`scenes/dirt_track/`): 3 laps through 8 ordered checkpoints, with whoops, a tabletop jump, a mud pit and a sand trap. Grass off the track is slow. Best lap, best race and a **ghost of your best lap** are saved to `user://race_records.cfg`; the ghost replays alongside you on later laps.
- **Free Roam** - the Proving Grounds test area, now with asphalt / grass / mud / sand test lanes.

## How the vehicle works

The ATV is a single `RigidBody3D` (`VehicleController3D`) with four `ShapeCastWheel`s. Each wheel sweeps a wheel-sized sphere down its suspension travel instead of casting a single ray, so the tire has real size: it meets steps, ramp lips and logs with its leading edge and bridges gaps a ray would drop into. The spring can lean toward the contact normal (`contact_normal_influence`), so bumps push the ATV back like a real tire. The original `RayCastWheel` is kept for comparison. Every physics step, each wheel:

1. **Suspension** - sweeps down, applies a spring + damper force at the wheel, and reports that force as the wheel's **load**.
2. **Longitudinal force** - drive (shaped by an acceleration curve over speed), braking, engine braking and rolling resistance. Resistive forces are capped so they stop the wheel rather than push it backwards.
3. **Lateral force** - cancels a fraction of the tire's sideslip each step.
4. **Grip budget (friction ellipse)** - both forces are limited by `tire_grip x load`. With `prioritize_cornering_grip` on, cornering claims its grip first and drive/brake get the remainder (traction-control style), so throttle never breaks the rear loose mid-corner. Turn it off for a driftier feel.

Stability comes from a low custom center of mass, speed-sensitive steering lock and an adjustable `roll_torque_reduction` (applies tire forces closer to CoM height).

**Surfaces.** A `SurfaceType` resource (`assets/surfaces/*.tres`) scales grip and rolling resistance and sets the dust color. Tag any collider (or an ancestor, e.g. a `CSGCombiner3D`) with metadata `surface`; untagged ground uses the vehicle's `default_surface`. Measured top speeds on the race track: dirt 20.3 m/s, grass 14.4, mud 13-15. Sand is tuned like ice (grip x0.15, almost no drag): the ATV slides straight on when steered at speed.

**Weight transfer.** Wheels run in two passes: suspension first (giving each wheel's real load), then tire forces. Cornering force uses the mass each tire actually carries, so braking, cornering and the rider's lean move grip between tires.

**Rider weight shift and air control.** Leaning moves the center of mass (forward/back and into turns). In the air, forward/back lean pitches the ATV (backflips/frontflips); steering does nothing, so line up before takeoff. With no lean input, pitch eases to match the flight path and roll always self-levels, so jumps land cleanly by default. A simple primitive rider leans to show the shift.

**Differential.** `LOCKED` (default, like a real ATV solid rear axle) forces both rear wheels toward the same speed: drives through a lifted wheel but scrubs in tight turns. `OPEN` splits drive equally, so the wheel with least grip limits both. In a full-lock test at 60% throttle: locked 4.3 m/s on a 3.0 m radius vs open 7.3 m/s on 3.6 m.

Wheels are configured per node: `is_motor` (receives drive) and `is_steering` (turned by input), so drivetrain layouts are data, not code.

## Camera

`CameraSpringArm` is `top_level`: it follows the car's position and *flattened* heading only, so the view never rolls with the body. Heading tracking pauses while the car is on its side or upside down, and position/heading/zoom are all smoothed.

## Debugging

`DebugArrows3D` draws every applied force in world space (F3):

| Color | Force |
|---|---|
| Green | Suspension |
| Blue | Drive / brake / rolling resistance |
| Red | Cornering grip |
| Yellow | Tire at its grip limit (sliding) |
| Purple | Air drag |
| Black | Weight (from the center of mass) |
| White | Velocity |

## Proving Grounds

The test level (`scenes/proving_grounds/`) is built from CSG with Kenney prototype textures, with one station per behaviour: drag strip with distance gates, tabletop jump into a physics box wall, slalom, skid pad, washboard, moguls, hill climb and kicker ramps.

## Project layout

```
scenes/
  main/                 Entry point: spawns level + player, restart / main menu
  dirt_track/           Race level
  hud/ pause_menu/ settings_panel/
  main_menu/            Main menu + settings (volume, fullscreen, vsync)
  vehicle_controller/   ATV scene, controller and chase camera
  proving_grounds/      Test level
scripts/
  autoload/utility/     Ref (node references), Bus (global signals)
  nodes/atv/            ShapeCastWheel (in use), RayCastWheel, WheelDust, RiderVisual
  nodes/user_interface/touch/  TouchInput, TouchButton, TouchJoystick, TouchControls
  nodes/race/           Checkpoint, RaceTrack (laps, timing, records, ghost)
  resources/            SurfaceType
  nodes/debug/          DebugArrows3D
  nodes/component_base/ Base component classes
assets/dev_assets/      Kenney prototype textures (CC0)
```

## License

MIT - see [LICENSE](LICENSE). Prototype textures by [Kenney](https://kenney.nl) (CC0).
