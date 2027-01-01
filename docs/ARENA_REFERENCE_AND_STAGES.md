# Street Football — venue stages and visual reference

## Supplied reference target
The uploaded photograph is the visual target: a compact enclosed hard-court, elevated diagonal spectator view, tall close-bar metal fencing, packed multi-level stands, low sponsor boards, vertical event flags, strong night floodlights, deep shadows and a live tournament atmosphere. The intended player style is realistic human proportions and football kits, not cartoon styling. Use fictional sponsor and event identities rather than copying the original marks.

## Six playable venue configurations
1. IronYard — industrial cage.
2. OldAlley — warm worn urban alley.
3. CityRooftop — elevated blue/pink night court.
4. RigaArena — closest layout inspiration to the supplied image, with dark event palette, stands, alternating advertising-board blocks and flag placeholders.
5. WarehouseNight — industrial tournament venue with warm accent palette and event flags.
6. NeonCourt — cool neon night court.

The default venue is now RigaArena to match the supplied photo more closely. The venue can still be changed through the Venue property on AStreetFootballGameMode / AStreetPitch in Unreal Editor. A player-facing arena selection menu and save-selection flow are not implemented yet.

## What this code update actually adds
The venue enum has six choices. The procedural blockout adds palette variants, pitch-side advertising-board blocks and event-flag pole/banner placeholders. All remain basic Unreal cube geometry. This is not yet photorealistic art, cloth simulation, readable sponsor textures, crowd characters, smoke effects, PBR court materials or final stadium assets.

## Production work still required for photo-level fidelity
- Replace primitive court, fence and stands with modular meshes and PBR materials: painted concrete/asphalt, galvanized steel, scratched paint, rubber, fabric and plastic.
- Add realistic goals and net mesh, corner gates, fence mesh, bolts and welds.
- Create fictional sponsor textures and UV-mapped boards; cloth flags with wind.
- Populate stands with varied 3D spectator characters, clothing variation and animation loops; use instancing, LOD and distance-based animation budgets on Android.
- Add optional Niagara entrance smoke/confetti with performance scaling.
- Import player GLBs as Skeletal Mesh assets, then build animation blueprints for locomotion, foot planting, passes, shots, skills, tackles and goalkeeper saves.
- Add an elevated diagonal broadcast camera, crowd depth, exposure control and restrained bloom.
- Build arena-selection UI with preview cards and persistent selection.

## Android acceptance gates
Profile on the target phone. Provide High / Balanced / Performance tiers that scale shadow quality, crowd density, effects, materials and resolution. Verify stable frame pacing, no cage collision gaps, no player clipping, visible ball tracking and a full 5v5 match on each venue. Do not claim the photograph has been matched until screenshots from a running Android build are compared side by side with the supplied image.
