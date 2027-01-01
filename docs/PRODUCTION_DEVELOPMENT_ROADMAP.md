# Street Football — Production Development Roadmap (UE 5)

This roadmap turns the requested feature brief into staged, testable production work. It is not a claim that the features are already complete.

## Current baseline verified in this branch
- The project contains an early C++ match loop, character movement, AI, ball possession, shooting, a small skill set, a greybox arena and four raw GLB source models.
- The current crowd is made from low-detail instanced primitive silhouettes. It is not a realistic animated crowd.
- The GLB files have not yet been confirmed as imported Unreal Skeletal Mesh assets; no finished Animation Blueprint or Android package is verified.
- The current pass system selected a teammate mostly by direction and distance. The first pass-system iteration now adds receiver leading, lane obstruction scoring, pressure scoring and three pass profiles. It still needs in-editor tuning and match tests.
- Online multiplayer, lobby/invite flow, replicated ball authority, player selection UI, full mobile touch controls and final production art are not complete.

## Production order and acceptance gates

### Phase 0 — Build integrity and source preservation
1. Keep the Godot original on `main`; make all UE work on `unreal5-android-migration`.
2. Open with the target UE version, compile Editor and Android targets, fix all errors and warnings that affect runtime.
3. Record a known-good baseline and capture genuine in-engine screenshots.
**Gate:** clean compile and a complete local 5v5 match can be played from start to finish.

### Phase 1 — Core football feel
1. Tune acceleration, braking, turning, ball trapping and player/ball contact.
2. Add ground, lofted and through-pass profiles; expose power/lead/accuracy tuning and add pass target indicators only where useful.
3. Improve receiver selection using lane obstruction, defender pressure, forward space and receiver movement.
4. Add controlled first touch, one-touch passing, pass reception and contextual ball control.
5. Replace random skill triggering with explicit skill commands and animation-driven windows.
**Gate:** repeatable passing tests at short, medium and long range; no teleport-like ball movement; skill actions do not break possession or overlap.

### Phase 2 — Human player assets and animation
1. Import the four GLB sources as skeletal assets; validate scale, skeleton, materials and licensing.
2. Create a consistent retargetable skeleton and Animation Blueprint.
3. Add locomotion blend spaces, start/stop, turns, ball carry, receive, pass, shot, tackle, fall, recover, celebration and keeper actions.
4. Create additional varied players using licensed models and distinct face/body/hair/kit material variants.
5. Drive shirt number, name and player attributes from roster data.
**Gate:** every roster entry renders as a rigged human character and completes a match animation checklist without visible foot sliding or broken transitions.

### Phase 3 — Skill system
1. Add contextual skill actions: feint, step-over, body swerve, drag-back, roulette, elastico, nutmeg and rainbow flick.
2. Map each move to input direction, timing, player ability, stamina and nearby defender context.
3. Use animation notifies / root-motion policy consistently; keep ball contact synchronized with animation.
4. Add cooldowns and defensive counterplay.
**Gate:** each move is visibly distinct, repeatable, cancellable where appropriate and does not detach the ball incorrectly.

### Phase 4 — Living crowd and event arena
1. Replace primitive silhouettes with varied, licensed low-to-mid poly spectator characters and clothing palettes.
2. Use instancing/LOD and animation budgeting; animate visible groups with idle, clap, cheer, stand, jump and flag-wave loops.
3. Trigger crowd reactions from match events (near miss, goal, tackle, final whistle) with audio layers and spatial attenuation.
4. Finish modular stands, cage mesh, goal/net, sponsor boards, flags/cloth, PBR materials, lighting and night atmosphere.
5. Keep fictional sponsor identities unless written permission exists for real marks.
**Gate:** close and wide camera shots show a varied human crowd; crowd reactions respond to match events; performance budgets remain within target-device limits.

### Phase 5 — Mobile UX and Android performance
1. Build touch joystick and context-sensitive pass, shoot, skill, sprint and tackle controls.
2. Add adjustable button layout/scale, safe-area handling, haptics and clear feedback.
3. Provide Performance/Balanced/High profiles with scalable crowd, shadows, effects, resolution and material features.
4. Profile on the actual target Android device; check thermal throttling, memory, frame pacing and loading.
**Gate:** full match playable by touch on target Android hardware with stable frame pacing and no blocking crashes.

### Phase 6 — Online multiplayer
1. Start with private 1v1 rooms and invite/join codes; expand to 2v2 only after network validation.
2. Use server-authoritative match state and ball ownership/physics. Replicate compact player input/state and interpolate remote actors.
3. Add reconnect handling, ready state, match start, score/time synchronization, disconnect policy and basic abuse validation.
4. Test latency, packet loss, host/server failure and Android background/resume.
5. Do not market online play until real two-device tests pass.
**Gate:** two separate Android devices can join a private room and finish a match with consistent score, ball state and player control.

## Required test evidence for each milestone
- Commit SHA and list of changed files.
- UE compile result and any unresolved warnings.
- Genuine in-editor or Android gameplay screenshots/video.
- Test matrix for controls, ball, AI, crowd, network and performance as applicable.
- Known limitations and next milestone.

## Important constraints
- Do not label greybox geometry as final art or static silhouettes as a realistic crowd.
- Do not claim UE builds, APKs, multiplayer or device performance without actually running those tests.
- Prefer staged, testable delivery over adding many unfinished systems at once.
