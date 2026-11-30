# DrivingGameDemo

A physics-driven, arcade-tuned ATV controller for **Godot 4.7** (Jolt Physics).

Unlike most of my recent Godot projects, this is not based on my work on the LibreGames Game Template, as I want to try a few new things.

## Controls

| Input | Action |
|---|---|
| W / S | Throttle / brake (reverse when stopped) |
| A / D | Steer |
| Mouse | Orbit camera |
| Mouse wheel, `=` / `-` | Zoom camera |
| F3 | Toggle force debug arrows |

## How the vehicle works

The ATV is a single `RigidBody3D` (`VehicleController3D`) with four `RayCastWheel`s. Every physics step, each wheel:

1. **Suspension** - casts down, applies a spring + damper force at the wheel, and reports that force as the wheel's **load**.
2. **Longitudinal force** - drive (shaped by an acceleration curve over speed), braking, engine braking and rolling resistance. Resistive forces are capped so they stop the wheel rather than push it backwards.
3. **Lateral force** - cancels a fraction of the tire's sideslip each step.
4. **Grip budget (friction ellipse)** - both forces are limited by `tire_grip x load`. With `prioritize_cornering_grip` on, cornering claims its grip first and drive/brake get the remainder (traction-control style), so throttle never breaks the rear loose mid-corner. Turn it off for a driftier feel.

Stability comes from a low custom center of mass, speed-sensitive steering lock and an adjustable `roll_torque_reduction` (applies tire forces closer to CoM height).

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
  main/                 Entry point: spawns level + player on Play
  main_menu/            Main menu + settings (volume, fullscreen, vsync)
  vehicle_controller/   ATV scene, controller and chase camera
  proving_grounds/      Test level
scripts/
  autoload/utility/     Ref (node references), Bus (global signals)
  nodes/atv/            RayCastWheel
  nodes/debug/          DebugArrows3D
  nodes/component_base/ Base component classes
assets/dev_assets/      Kenney prototype textures (CC0)
```

## License

MIT - see [LICENSE](LICENSE). Prototype textures by [Kenney](https://kenney.nl) (CC0).
