# Verification and release gates

Development baseline: Godot 4.7.2 standard, Windows x64, Compatibility/OpenGL 3.3, AMD Radeon(TM) 680M.

## Acrobatic aerial mastery, Silk Phantom runner, The Weaver's Chronicles, and comfort update — 2026-11-15

- Added **Acrobatic Aerial Mastery & Style Combo System**:
  - *Silk Dive-Bombing* (`reel_out` / `C` / `Ctrl` / Gamepad B in midair unattached): Tucks the avatar into a streamlined dive with increased downward gravity and reduced drag, culminating in a **Dive Slingshot** on pullout that converts downward velocity into horizontal surge.
  - *Apex Somersault Flip* (`jump` / Space in midair unattached): Executes an acrobatic 360° pitch tuck roll at the apex of an upward arc, granting forward and vertical momentum impulse.
  - *Centrifugal Loop-the-Loop*: Reeling upward around an anchor at speeds above 14 m/s whips the player over the anchor in a full 360° vertical loop.
  - *Architectural Graze*: Carving within 2.4m of building walls at $> 16$ m/s triggers near-miss graze rewards.
  - *Style Combo Multipliers*: Landing consecutive tricks in midair stacks a multiplier from 1x up to 8x. Safe rooftop landings bank total style points, while crashes or timeouts reset the combo meter.
  - Dynamic HUD trick toast banner `✦ TRICK NAME · Nx (+PTS) ✦` with animated fadeout.
  - Procedural sound effects for `dive`, `trick`, `loop`, `graze`, and `slingshot`.

- Added **The Holographic Silk Phantom Runner & Author Pace Ghosts**:
  - Implemented `SilkPhantom` runner class featuring humanoid silhouette geometry, luminous halo ring, articulated limbs, trailing ethereal ribbon (`trail_mesh`), and dynamic phantom silk thread (`rope_mesh`).
  - *Checkpoint Mode Ghost Upgrade*: Replays the player's personal best (cyan) or races against author-calibrated target pace ghosts (Gold, Silver, Bronze) with monotonic waypoint catenary arcs, displaying real-time split comparisons (`+/-` seconds) on the HUD.
  - *Free Roam Silk Echo Companion*: An interactive ambient runner patrolling scenic multi-district skyline circuits in Free Roam, toggleable from the Pause menu.

- Added **The Weaver's Chronicles (Hall of Records)**:
  - Accessible from both Main Menu and Pause Menu with 4 comprehensive tabs:
    - *Courses Tab*: All 6 courses with personal best times, Gold/Silver/Bronze medal badges, author targets, and instant launch button.
    - *Missions Tab*: All 12 delivery and rescue missions with completion status and details.
    - *Sentinel Chase Tab*: All 6 chases with restoration tracking.
    - *Style & Mastery Tab*: City restoration progress (60 Lost Threads, 24 patterns, 3 districts), cumulative banked style points, peak combo multiplier, total tricks landed, and an active Ghost Runner selector.

- Added **Enhanced Accessibility & Comfort Settings**:
  - 5 Reticle Styles: Dynamic (expanding arc), Dot (minimal focal point), Crosshair (precision ticks), Diamond (weaver icon), Brackets (viewfinder corners).
  - High Contrast HUD text outlines for razor-sharp readability against bright skies or neon signs.
  - Motion comfort toggles: High-speed wind lines, Landing camera dip, and Velocity dynamic FOV pulse.

- **Empirical Verification Results**:
  - **Integration Tests**: **277 passed, 0 failed** across all math, save serialization, catalog, streaming, mode lifecycles, collision, traversal, parkour, gamepad, audio, telemetry, photo mode, acrobatics, phantom, and records test suites.
  - **Trajectory Determinism**: 10-second controller sequences at 30, 60, and 144 rendered FPS agree within **0.0149 units** at 120 physics ticks/sec (well within the strict $< 0.02$ unit threshold).
  - **Ten-Minute Automated Soak Test**: 72,000 physics ticks, 300 relocations, 25 chunks max (budget $\le 25$), 2,334 peak nodes, static memory: 48.2 MB initial, 61.2 MB peak, 53.2 MB final. Zero non-finite coordinates, zero memory leaks.
  - **1080p Rendered Traversal Benchmark** (AMD Radeon 680M integrated graphics, 900 samples): **98.6 average FPS**; p50 9.75 ms, p95 15.12 ms, p99 20.30 ms; 298 draw calls, 73.8 MB peak static memory.
  - **Standalone Windows Export**: Packaged executable [`build/windows/Arachne.exe`](file:///d:/Projects/Arachne/build/windows/Arachne.exe) (SHA256 `8179EC91DBCF8F0F4473A2CD3C06AD471ED57940FB1CD6D046F68890D557599B`) smoke-tested and verified with clean exit code 0 across all 6 modes (`tutorial`, `practice`, `checkpoint`, `missions`, `freeroam`, `chase`).

## Interactive photo mode, free-cam observation, and atmospheric sky update — 2026-11-15

- Added **Interactive Photo Mode & 6-DOF Free-Cam Observation System**:
  - Hotkey `F2` (or button in Pause menu) pauses gameplay physics simulation and seamlessly detaches the camera into a full 6-DOF observation free-cam.
  - Smooth camera translation: `WASD` for forward/strafe, `Space`/`Ctrl` or `Q`/`E` for vertical elevation/descent, `Shift` for high-speed fly, and `Alt` for slow precision framing. Full analog stick and shoulder bumper support on controllers.
  - Optical Zoom / FOV adjustment smoothly scaling from 18° telephoto portrait lens to 110° panoramic wide angle (`Z`/`C`, mouse wheel, or gamepad D-pad Up/Down).
  - Cinematic camera roll / Dutch angles (`R`/`T` or gamepad D-pad Left/Right, reset with `G`).
  - Golden Rule-of-Thirds composition grid overlay toggle (`X`) with intersection alignment pips.
  - Hide UI toggle (`H` or gamepad `Y`) for unobstructed shot framing.
  - Snapshot capture (`Enter`/`Space`, gamepad `A`, or clicking "CAPTURE PHOTO") saving timestamped PNG snapshots to the photos directory, accompanied by a procedural mechanical camera shutter click and white screen flash.
  - Seamless exit (`F2`, `Escape`, or gamepad `B`) restoring camera orbit and resuming gameplay.
- Added **Dynamic Day/Night & Celestial Atmosphere System**:
  - Implemented 4 authored celestial presets:
    - *Dawn*: Peach/coral sunrise horizon, low morning sun radiance, long soft shadows, and misty purple fog.
    - *Noon*: Crisp Mediterranean azure sky, radiant high sun, and clean distant visibility.
    - *Dusk (Golden Hour)*: Amber/crimson twilight, glowing silk and golden needles, and deep violet upper sky.
    - *Night (Starlight)*: Deep indigo nocturnal sky, cool silvery moonlight, and mystical nocturnal fog.
  - Added atmosphere cycle option to Settings (`profile.settings.sky_atmosphere`: `DYNAMIC`, `DAWN`, `NOON`, `DUSK`, `NIGHT`).
  - Added real-time quick-switching (`1`..`4` hotkeys or UI button) in Photo Mode for immediate lighting experimentation.
- Added **Procedural Audio Camera Shutter**: Synthesized a realistic two-stage mechanical camera shutter click (`sounds["shutter"]`) in `ArachneSoundscape`.
- 211 integration checks pass. Trajectories at 30, 60, and 144 rendered FPS agree within 0.0149 units (tolerance: 0.02). Windows standalone export smoke tests verified across all 6 modes with clean exit code 0.

## Input and interface update

- Added persistent arrow-key alternatives to WASD and protected them from conflicting remaps.
- Routed captured mouse input before GUI handling, used unscaled screen deltas for look, and prevented repeated attach/break cycles while holding a blocked thread. Camera smoothing now checks its final position against walls.
- Rebuilt menu choices as titled cards with secondary descriptions, refreshed shared typography and panel styling, added an animated woven emblem, and added contextual casting/releasing guidance beside the reticle. Reviewed normal and 130% menu layouts and the gameplay HUD.
- Arrow/mouse regressions also pass with the actual rendered window and captured cursor. Fixed jumping while already attached to silk; added a rooftop takeoff regression. The updated suite has 86 integration checks. Movement version is now `silk-2`, so previous ghosts/records are ignored as incompatible; collections and other progress remain.

## Spatial navigation, HUD compass ribbon, and interactive atlas update — 2026-11-15

- Added **HUD Compass Ribbon & Landmark Orientation**:
  - Implemented a sleek horizontal 180° compass tape at the top center of the HUD in `LoomOverlayArt`, showing cardinal (`N`, `E`, `S`, `W`) and ordinal (`NE`, `SE`, `SW`, `NW`) bearings with 15° tick marks.
  - Dynamically projects relative bearings for the active course/mission objective (`◆` diamond with real-time distance), the 3 district landmark shrines (`○` pips), and custom pinned waypoints (`⚑`). Off-screen objectives clamp with directional indicators (`«` / `»`).
  - Added compass HUD toggle in Settings (`profile.settings.compass_hud`).
- Added **Interactive City Atlas with Custom Pinning & District Filters**:
  - Upgraded the 2D City Atlas (`Tab`) into a fully interactive cartographic tool with real-time crosshair navigation and cursor coordinates.
  - Added custom waypoint pinning via `LMB` or gamepad `A`, allowing players to mark any rooftop destination across the 768m city; right-click / `B` clears the pin.
  - Added filter cycling via `F` or `MMB` to switch between `ALL`, `LOST SILK ONLY` (pulsing uncollected thread rings), and `SHRINES ONLY`.
  - Added hover inspection card showing district name, world coordinate, elevation, and nearby landmarks.
- Added **In-World 3D Celestial Light Pillar Beacon**:
  - Setting a custom waypoint drops a soaring 140m luminous light pillar with concentric rooftop rings in the 3D world.
  - Reaching within 8 metres of the waypoint automatically chimes and clears the beacon.
- 176 integration checks pass. Windows standalone export smoke tests verified across all 6 modes with clean exit code 0.

## Visual effects, speed feedback, and skyline life update — 2026-11-15

- Added **Dynamic Catenary Silk Physics & Visuals**:
  - Upgraded the straight silk cylinder into a dynamic 10-segment `ImmediateMesh` catenary curve that sags under gravity when slack, snaps razor-taut under swing load, and exhibits subtle micro-vibrations when under extreme pendulum tension.
  - Added luminous anchor pulse flare scaling on attachment (`anchor_pulse = 1.0` decaying smoothly over time).
- Added **High-Speed Radial Windlines**:
  - Implemented procedural radial speed streaks in `LoomOverlayArt` when traversing at high speeds (22 m/s to 60 m/s), providing immediate visual feedback of dive and swing momentum.
  - Fully integrated with the `reduced_motion` accessibility setting.
- Added **Multi-Segment Flowing Cloth Scarf**:
  - Upgraded the player avatar's static scarf into an active 7-node Verlet-damped ribbon that streams behind the player in world space with aerodynamic drag, gravity, and high-speed air flutter.
  - Inherits equipped cosmetic thread palettes dynamically.
- Added **Skyline Life (Roosting Birds & Rooftop Wind Pennants)**:
  - Procedurally spawned roosting white swift birds on rooftop cornices across city chunks that startle into flight with animated wing flapping and spiral upward when the player swings within 16 metres.
  - Added district-themed rooftop silk wind pennants that flutter with the prevailing atmospheric wind direction.
- 163 integration checks pass. Windows standalone export smoke tests verified across all 6 modes with clean exit code 0.

## Visual distinction and environmental polish update — 2026-11-15

- Added **District Architectural Differentiation**:
  - *Loom Quarter*: Industrial masonry brick chimney ventilation towers and rooftop textile weave drying lines/banners.
  - *Canal Ward*: Stone waterfront quay platforms, mooring fender bollards along the canal, and classical stone balustrades on canal bridge road crossings.
  - *Crown Heights*: Stepped marble pedestals, classical roof balustrades, and iconic 9-metre golden needle spires with gleaming tips soaring above the skyline.
- Added **Canal Waterway Enhancements**: Upgraded the central canal with a high-specular gloss water bed, translucent surface ripple sheets, and continuous stone embankment retaining quay walls framing both banks.
- Added **Dynamic Atmospheric Lighting**: Real-time smooth interpolation of sun color/energy, ambient lighting, and distance fog tints when traversing between districts (terracotta amber in Loom Quarter, cool misty aquamarine in Canal Ward, and crisp azure radiance in Crown Heights).
- 146 integration checks pass. Windows standalone export smoke tests verified across all 6 modes with clean exit code 0.

## Route calibration and telemetry tools update — 2026-11-15

- Added **Live Traversal Telemetry HUD**: Toggleable in-game telemetry overlay (`F4` hotkey or Settings toggle) displaying:
  - Total speed, horizontal speed, vertical ascent/descent rate, and session peak speed.
  - Altitude above ground/sea level.
  - Apparent G-force acceleration.
  - Dynamic rope stretch tension percentage and real-time Apex Release Boost sweet-spot indicator (`[BOOST READY]`).
  - Total distance traversed, silk attachments, rooftop vaults, and wall kicks.
- Added **Checkpoint Gate Splits & Real-time Delta Tracking**: Checkpoint courses now track gate split times. Crossing subsequent gates compares against the player's personal best ghost (or target medal pace if no ghost exists), displaying live $+/-$ split deltas in mint (ahead) or coral (behind) on the HUD.
- Added **End-of-Run Telemetry & Split Analytics**: Results screen now renders detailed route analytics (peak speed, total distance, acrobatics count, and gate split timestamps) for route calibration.
- 139 integration checks pass. Windows standalone export smoke tests verified across all 6 modes with clean exit code 0.

## Dynamic procedural audio and music stems update — 2026-11-15

- Added **Multi-Stem Adaptive Music System**: Synthesized 5 synchronized procedural PCM audio stems on the `"Music"` bus:
  - *Harmonic Pad Bed*: Continuous warm choral/pad chord progression underpinning all traversal.
  - *Loom Quarter Stem*: Clockwork, mechanical 8th-note minor pentatonic plucks reflecting industrious weaving workshops.
  - *Canal Ward Stem*: Fluid, rippling resonant bell arpeggios evocative of sunlight sparkling across water canals.
  - *Crown Heights Stem*: Soaring celestial high-octave flute/bell melodies with gentle vibrato over open city skies.
  - *Momentum Rush Stem*: Dynamic 16th-note sub-bass pulse and silk sizzle groove that surges in above 20 m/s up to 60 m/s for exhilarating high-speed swing feedback.
- Added **Dynamic Ambience & Environmental Audio**: Speed-proportional wind roar with altitude pitch scaling, low-frequency canal water lap wash when traveling near waterways, and high-altitude ethereal breeze when soaring aloft above 50 metres.
- Added **Synthesized Procedural Sound Effects**: Added `boost` (resonant upward chord whoosh for apex swing releases) and `water_splash` (low filtered plunge tone for canal water contact/recoveries).
- 128 integration checks pass. Windows standalone export smoke tests verified across all 6 modes with clean exit code 0.

## Gamepad and haptics update — 2026-11-15

- Added **Full Gamepad / Controller Mapping**: Left analog stick and D-pad for omnidirectional movement, right analog stick for camera orbit with deadzone filtering, right trigger (RT) / right bumper (RB) for silk grappling, left trigger (LT) / left bumper (LB) for reeling in, face buttons (A: Jump/Mantle/Wall-kick, Y: Recovery zip, X: Interact/Cargo, B: Reel out), Start for Pause, Back/Select for City Atlas, and Right Stick click (R3) for quick restart.
- Added **Dual-Motor Gamepad Haptics**: Implemented low and high frequency vibration pulses for silk attachments, rope tension snaps, launch boosts, wall kicks, and velocity-dependent hard landings. Safe headless fallbacks prevent platform crashes.
- Added **Controller Settings & UI Auto-Focus**: Added controller sensitivity slider and gamepad vibration toggle to Settings. Configured UI auto-focus on the first actionable element across all menu, map, wardrobe, and settings screens for seamless couch-and-controller navigation without a mouse.
- 117 integration checks pass. Windows standalone export smoke tests verified across all 6 modes with clean exit code 0.

## Traversal polish and parkour update — 2026-11-15

- Added **Ledge Mantling / Vaulting**: airborne players approaching or contacting a building wall near roof height (within 0.35m to 2.5m) automatically or via Jump vault smoothly up and over the ledge onto the roof. Recharges recovery, updates safe checkpoint position, and transitions seamlessly into running momentum without requiring an emergency recovery zip.
- Added **Wall Kick**: mid-air contact against sheer walls (below ledge mantle reach) allows kicking outward and upward by pressing Jump, enabling acrobatic wall-to-wall bouncing and rapid alleyway repositioning.
- Added **Luminous Silk Anchor Nodes**: attaching silk now renders a luminous anchor contact indicator matching the equipped thread cosmetic tint at the exact attach point.
- Added **Landing & Speed Impact Juice**: high-velocity landings trigger a subtle tactile camera impact dip (respecting the `reduced_motion` accessibility setting), and synthesized procedural sound effects for `mantle` and `wall_kick` were added to the audio soundscape.
- Movement version bumped to `silk-3`. 108 integration checks pass. Trajectories at 30, 60, and 144 rendered FPS agree within tolerance. Windows standalone export smoke tests verified across all modes with clean exit code 0.

## Completed verification

### Swing Garden — 2026-11-01

- Optional introduction offers guided lessons, free practice, or direct city entry. All modes are accessible without mandatory tutorial completion.
- Three elevated terraces have native collision, overhead grapple crossbars, readable labels, and no-penalty fall recovery. Temporary assisted anchors are removed on exit.
- Nine guided stages check movement, jump, attach, horizontal airborne travel while attached, actual rope shortening, airborne release, a different second anchor, detached recovery, and grounded arrival at the final terrace. Prompts adapt to grapple toggle and mapped keyboard controls.
- 101 integration checks pass, including lesson ordering, rejecting the same anchor for the linking lesson, final grounded completion, free practice, safe reset, and anchor cleanup. Reviewed the rendered garden and HUD. End-to-end human lesson completion remains a playtest gate.

### Building detail and swing validation — 2026-10-31

- Added deterministic facade color variation, four-sided window bays, dark reveals, lintels, entrances, layered cornices, and flush roof inlays. Main collision volumes, safe rooftops, and authored routes retain their geometry. Detail remains batched per chunk.
- 95 integration checks pass. New city checks target real rooftop posts in each district, exercise swing/reeling near roof geometry, and verify release boosts stay bounded and cannot stack. 30/60/144 FPS movement sequences remain identical within the existing tolerance.
- Updated 1080p benchmark on Radeon 680M: 97.1 average FPS, p50 9.91 ms, p95 14.93 ms, p99 23.96 ms; peak static memory 67.9 MB. This replaces the simpler city's earlier rendering baseline for the current visual detail. Reviewed the rendered checkpoint view.
- Automated swinging checks do not establish that all human routes feel satisfying. The sustained hands-on movement and route calibration gates below remain open.
- Repeated ten simulated minutes with the updated city: 72,000 physics ticks, 300 relocations, finite movement throughout, at most 25 chunks and 1,680 nodes, peak static memory 53.1 MB. Godot reported 11 ObjectDB instances remaining at shutdown; this cleanup warning remains to investigate and is not evidence of growing memory during play.

- Standalone Windows release exported with embedded game data. Tutorial and all four modes launch and run in the packaged executable from its own directory, with exit code zero and no script errors. This smoke check does not replace completing activities interactively in the export.
- Export keeps text resources and GDScript sources in the embedded pack. Binary conversion produced empty packed route arrays in the initial release build; preserving text resolved this. Automated export launches now validate loaded content before entering a mode and log the active objective.
- Engine imports all GDScript, scenes, and authored Resources without parse errors.
- 77 headless integration checks cover rope math and swept gate crossing, valid/corrupt/failed saves, ghost and record compatibility, activity counts, seeded layouts, streaming, every activity's completion lifecycle, all collectible persistence, wardrobe reset, rescue failure, pursuit/escape meters, wall reeling and rooftop recovery, player collision, pause, keyboard atlas opening, focus loss, key rebinding, and mode cleanup.
- Ten-second controller sequences at 30/60/144 rendered FPS produced identical final position and velocity at 120 physics ticks/sec. Maximum measured rope length error was approximately 0.015 m, below the 0.1 m test tolerance.
- Ten simulated minutes: 72,000 physics ticks, 300 relocations, finite position/velocity throughout, at most 25 resident chunks and 1,756 nodes. Static memory: 42.2 MB initial, 53.0 MB peak, 48.2 MB final. This exercises streaming and controller stability, not human skill.
- 1080p rendered traversal benchmark, 900 samples after warm-up: approximately 165 average FPS; p50 5.64 ms, p95 10.25 ms, p99 13.16 ms; peak static allocation 65.4 MB. This is a short local baseline, not a guarantee for all hardware or worst-case scenes. Other development checks briefly overlapped this run.
- Actual OpenGL screenshots reviewed for menu, checkpoint HUD, atlas, settings, mission browser, wardrobe, chase, and results. Lighting exposure and HUD contrast were corrected after review. Native window interaction confirmed the tutorial responds to grapple input.

Machine-readable results and logs are in ignored `artifacts/`: `test-results.json`, `trajectory-*.json`, `soak.json`, `benchmark.json`, and preview PNGs. Reports are regenerated by the supplied tools.

## Remaining human acceptance gates

- Ten uninterrupted minutes of actual swinging with mouse and keyboard, including narrow gaps, rooftop recovery, reeling, and release timing. Confirm movement is enjoyable and camera motion comfortable.
- Complete every course and mission without synthetic positioning. Calibrate all medal thresholds from measured runs, and verify the skill progression between districts.
- Confirm each collectible's intended route and each sentinel route feel fair. Validate default and rebound controls with a fresh player.
- Listen to the full audio mix and test UI scaling/fullscreen on additional displays.
- Test the exported build on a second Windows PC without the editor installed.

## Scope intentionally deferred

Online leaderboards, multiplayer, combat, endless generation, voiced narrative, photo mode, public route editing, and additional cities. Current geometry and animation are deliberately simple; a final bespoke art pass remains separate from functional completion.
