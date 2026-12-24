# Haveli Escape 3D

Godot 4.3+ procedural 3D first-person horror escape prototype, configured for the Compatibility renderer and Android landscape export.

## Open / run
1. Open `project.godot` in Godot 4.3 or newer.
2. Press Play (F6/F5). Desktop movement: WASD, mouse-look while left mouse is held, interact with the on-screen button.
3. Android: use the left-side touch region for movement and right-side drag for looking; tap the HUD action buttons.

## Escape
Find the Crowbar, Brass Padlock Key and Ancient Master Key. Look at the exit door and tap INTERACT to remove the barricade, padlock and final bolt in order. Avoid the Daayan; caught players restart in the bedroom, up to five days.

## Android export
Install Godot's Android export templates and configure the Android SDK/JDK in Editor Settings, then use Project > Export. `export_presets.cfg` contains a starter Android preset; signing credentials and local SDK paths must be configured in the build environment.

## Notes
The environment, furniture, props, enemy, materials and audio are generated or assembled locally at runtime. No third-party assets or network access are required. This is a procedural, mobile-oriented game build, not a claim of certification on every device. Run the headless smoke test and Android export on the target CI image before release.


## CI smoke-test fix (2026-12-24)
- Removed the malformed, empty `default_bus_layout.tres` reference. Godot now uses its built-in default audio bus layout.
- Changed the environment background to a Compatibility-safe solid dark color; fog and the atmospheric lighting remain enabled.
