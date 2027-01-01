# Street Football — Unreal Engine 5 migration

## Migration branch
This branch is the Unreal Engine 5 Android migration workspace. The original Godot project remains intact on `main`.

## Target
- Engine: Unreal Engine 5.7 project descriptor (update EngineAssociation to the installed UE5 version if needed).
- Platform: Android, landscape, ARM64.
- Match concept: 5v5 street football, no referee, skill moves and a skill-charged Gamebreaker.

## Reusable source assets
- Player meshes: `assets/players/player_a.glb` through `player_d.glb`.
- Player asset license: `assets/players/LICENSE-MakeHuman-CC0.md`.
- Font: `assets/fonts/DejaVuSans-Bold.ttf` and its license.
- Existing pitch references: `screenshots/iron_yard.jpg`, `old_alley.jpg`, `rooftop.jpg`, `surge.jpg`.
- Design reference: `DESIGN.md`.

## Rebuild required
Godot GDScript, scenes, shaders, input handling, AI, match flow, ball logic and UI are not executable in Unreal. Reimplement them as Unreal C++/Blueprint systems. GLB assets must be imported and checked for skeleton, materials, scale and animation compatibility before use.

## Milestones
1. Open this project in the installed Unreal Engine 5 version; generate IDE project files and compile the game/editor targets.
2. Import and validate one player mesh; create a playable third-person footballer with mobile controls.
3. Implement ball possession, dribble, pass and shot; validate touch responsiveness and physics.
4. Add AI teammates/opponents and 5v5 match flow.
5. Add skill meter/Gamebreaker, street courts, Arabic UI and Android packaging.
6. Profile on physical Android devices; tune quality, memory, thermal behavior and frame pacing.

## Current status
Scaffold only. This commit does not claim a complete port, imported assets, a successful Unreal build, or a working Android APK. The Unreal Editor, Android SDK/NDK and a physical-device build test are required to validate those steps.
