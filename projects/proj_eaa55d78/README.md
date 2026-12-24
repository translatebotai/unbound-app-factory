# Haveli Escape V2

Godot 4.3+ procedural 3D first-person horror escape prototype for Android.

## Gameplay
- Explore the two-level haveli, find the Study Key, then the Master Key and Crowbar.
- Interact with the main gate to unlock it, then interact again to escape.
- Avoid the patrolling spirit. Running footsteps attract it; crouching is slower and quieter.
- Desktop: WASD, mouse look, E interact, C crouch, F flashlight, Esc pause.
- Android: left 35% drag joystick; right 65% drag free-look; on-screen Interact/Crouch/Flashlight.

## Build
Open `project.godot` in Godot 4.3+, allow import, then select Android export preset.
The project uses procedural mesh fallbacks so it runs even when optional remote GLB fetching is unavailable.
