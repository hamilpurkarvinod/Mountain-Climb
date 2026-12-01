# Controls and architecture

## Driving and menus

| Action | Keyboard | Controller | Touch |
| --- | --- | --- | --- |
| Accelerate | W or Up | Right trigger | Drive |
| Brake or reverse | S or Down | Left trigger | Brake |
| Steer | A/D or Left/Right | Left stick | Left/right pads |
| Recover | R | Y / top face button | Recover |
| Boost / air pitch modifier | Shift | Right shoulder | Boost |
| Pause | Esc | Start | Pause |
| Navigate menus | Tab and arrows, Enter/Space to select | D-pad and confirm button | Tap or scroll |

Mouse users can click all menu controls. Desktop driving uses keyboard or controller. Settings can remap physical driving keys, reset the defaults, mirror touch controls, enable or hide the touch pads, set interface size, adjust master volume, and cycle Low, Medium, and High graphics. The FPS overlay is on by default in debug builds and can be toggled in Settings. Low is the automatic default on Web and mobile. Desktop uses Medium or High based on available CPU threads. Existing binary graphics preferences migrate to Low or High.

Recover returns the vehicle to the most recent checkpoint and adds 2.5 seconds. Five recoveries are available per run. The timeout is at least 150 seconds and scales with later medal targets. A timed finish earns bronze, silver permits one recovery, and gold requires a clean run. Each finish unlocks the next stage, including the first stage of the next world. Coins are banked on completion with a medal bonus. Each stage stores its fastest ghost, best medal, and best coin haul. Returning players reopen their last completed stage.

Clean landings and controlled drifts earn stunt points and boost charge. Each run starts with 20% charge. Hold Boost for a burst of acceleration on the ground. In the air, hold Boost with Drive or Brake to pitch more aggressively. Air pitch spends no charge. Complete another stunt within six seconds to raise the multiplier, up to ×4. Recovery cancels an unfinished stunt, breaks the chain, and halves the remaining charge. Finish the stage to save an independent stunt record. Every 120 stunt points add one coin to the finish reward, up to ten coins.

| Setting | 3D buffer | Camera range | Visual budget |
| --- | ---: | ---: | --- |
| Low | 68% per axis | 255 m | Flat water and lava colors, sparse foliage and clouds, no dynamic shadows, tire particles, or mark pool. |
| Medium | 84% per axis | 375 m | Short-range shadows, light fog, 12 trail particles, subtle water and lava highlights, and skid marks. |
| High | 100% | 510 m | Longer shadows, denser foliage and clouds, 28 trail particles, brighter surface highlights, and glossier vehicle paint. |

Low is the performance mode. High is the quality mode. The overlay stays at full UI resolution. Geometry uses shared meshes for distant scenery, distance-culls foliage and landmarks, and uses fewer faces in Low. Water and lava use an animated highlight shader in Medium and High. Vehicle reflectivity uses material roughness and metallic values with sky lighting. The game uses the Compatibility renderer with procedural geometry and small textures. During a pause, resolution and shadows update immediately. Scenery and effects budgets apply on the next stage load.

The campaign menu sits beside the vehicle and course preview on wider views. Cream cards, teal stage selection, and a gold Drive button highlight the main actions. The driving HUD pairs checkpoint progress with a digital speed readout and boost meter. Color-coded touch pads give press feedback. The default Trail camera follows the road from the side to show suspension and climbs in profile. Switch to Chase in Settings, including from the pause menu, for a view from behind. Chase subtly widens as speed increases. The cliff shader draws original bands and flecks in world coordinates, and coin faces turn toward the camera for readability.

## Source map

- `game.gd` coordinates game state, the fixed-tick run clock, gate checks, checkpoint respawns, final results, and the follow camera.
- `campaign.gd` holds 30 authored stage routes, medal targets, checkpoint positions, surfaces, shortcuts, and hazard locations. `course.gd` builds campaign and training routes. `track_features.gd` defines deterministic hazard timing and surface multipliers, and `skid_marks.gd` recycles a small batched mark pool.
- `vehicle.gd` uses four suspension rays and applies spring, damping, traction, drive, and brake forces to a rigid body. Vehicle weight, spring travel, available torque, and lateral grip vary across the garage. Air control acts on body axes.
- `controls.gd` maps physical keys, controller axes, and tracked touch fingers to unified inputs. `menu.gd` handles focus, presentation, pause, settings, course selection, and the garage.
- `rules.gd` enforces ordered gates, medal thresholds, and upgrade costs. `stunts.gd` evaluates wheel contact, sustained drifts, rotation, landing stability, combos, and boost charge on physics ticks. `profile.gd` manages the offline wallet, upgrades, settings, and records under `user://profile.json`. Saves stage a temporary file and retain a backup.
- `ghost.gd` samples transforms every six physics ticks and interpolates between saved poses. Playback uses the recorded poses because physics re-simulation across devices can diverge.
- `drive_audio.gd` synthesizes a motor loop and short cue waveforms. Godot's Compatibility renderer is used on all targets. The low setting reduces decor and disables shadows and fog.

## Optional service boundaries

The local profile is the source of truth and the core contains no service SDK. A future cloud adapter can consume a versioned snapshot of profile data and import a snapshot after a user-confirmed merge. A leaderboard adapter should accept a completion summary and use separate verification on its own backend rather than treating a local ghost as proof. Analytics, advertising, and storefront code can attach at the UI or run-completion boundary after consent. Each provider needs a game-owned configuration, independent credentials, and tests for unavailability. No provider, account, ad unit, entitlement, or remote schema ships with this slice.

## Workspace inspection

Sudoku Global uses Flutter and a Dart Pub cache. Its UI, persistence plugin, Firebase configuration, and app-specific Gradle wrapper cannot be used directly by GDScript. The shared Android SDK and JDK are toolchain-level dependencies and were reused for export. No Sudoku code, assets, credentials, or production configuration were imported or changed for this game.
