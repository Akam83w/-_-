# Visual target — reference-matched street football

This document is the visual acceptance brief for the Unreal Engine 5 version. The supplied night-cage reference is the target for composition, venue dressing, player presentation, crowd density and lighting. It is an art-direction target, not a claim that the current build already matches it.

## Non-negotiable visual direction

- A compact, fully enclosed urban cage court at night.
- Tall steel perimeter fencing with visible posts, cross rails and believable mesh.
- Spectator terraces tight to the touchlines; crowd should read as a dense, varied human audience, not repeated low-detail props.
- Five-a-side players with human proportions, realistic skin and fabric materials, individualized faces, hair, boots and kits.
- Broadcast-quality football animation: locomotion blends, acceleration/deceleration, planted turns, body lean, foot-to-ball contact, tackles, falls, celebrations and goalkeeper saves.
- Large stadium-style floodlights, motivated light beams, grounded contact shadows and controlled highlights.
- Worn court surface, painted markings, goals/nets, perimeter branding, banners and ad boards.
- Camera framing that keeps the full small-sided court readable while preserving player scale and crowd atmosphere.

## Work added in this branch

`AStreetPitch` now generates an enclosed steel-cage structure, three stepped terrace rows on both long sides, court markings and four floodlight positions with spot beams. These are structural/procedural greybox elements made from engine primitives. They are not final photorealistic assets, and the terraces are not a 3D crowd.

## Required art-production stages

1. Import the four source GLB characters into Unreal as skeletal assets; verify skeleton, scale, materials and orientation.
2. Create or license a coherent realistic character set and unique team kits. The existing GLBs are starting assets, not proof of finished realistic player presentation.
3. Build a reusable Animation Blueprint with locomotion state machine, turn-in-place, directional starts/stops, ball possession, pass, shot, skill, tackle, recovery and keeper states. Use retargeted motion-capture-quality clips where available.
4. Create crowd characters with varied body types, clothing colours and idle/cheer/celebration loops. Populate terrace seats with instancing/LOD and distance-based animation reduction.
5. Replace primitive court parts with authored PBR materials and modular mesh assets: galvanized steel cage, netting, painted concrete/asphalt, worn lines, goal net, seats, banners and LED boards.
6. Add a post-process volume and exposure/colour grading tuned to the reference. Validate real shadow quality and volumetric/fog effects on the target Android hardware; do not assume desktop cinematic settings are mobile-safe.
7. Create a cinematic replay/gamebreaker camera and broadcast match camera while retaining responsive player control.

## Android performance tiers

- High: full crowd LOD range, dynamic shadows on key lights, higher material and texture quality.
- Balanced: crowd animation throttled by distance, fewer shadow-casting lights, reduced effects and texture pool.
- Performance: simplified distant crowd, baked/static venue lighting where practical, minimal translucent effects and lower shadow cost.

Use scalable settings and test on actual Android devices. Vulkan/ES3.1 support in project settings alone does not demonstrate that the scene runs well.

## Acceptance checklist

- [ ] Unreal Editor imports and compiles the project without errors.
- [ ] All 10 match players display imported skeletal meshes and correct kits.
- [ ] Player movement and ball interactions are animation-driven and visually grounded.
- [ ] A varied, animated crowd fills the visible terraces.
- [ ] Court, cage, goals, materials, ads and floodlighting match the reference composition.
- [ ] Full 5v5 gameplay is readable from the match camera.
- [ ] Stable frame pacing is measured on the intended Android device.
- [ ] Screenshots and gameplay capture are compared against the supplied reference before calling the visual target complete.
