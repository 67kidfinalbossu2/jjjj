# Winter Soul validation — 2026-11-30

This is the first Monody migration for review and in-game testing, not a claim that every game-specific action is verified against a live Blox Fruits server.

## Completed

- Native Winter Soul interface, dark/light themes, supplied replacement artwork, horizontal tabs, search, compact controls, touch sliders, notifications, entrance replay, and upper-left snowflake launcher.
- Monody's 22-tab structure. Static extraction found 209 controls; expansion of its six-step macro produces 246 source definitions. Home and Themes use Winter Soul's own layout; Players and Keybinds have dedicated native controls. Community promotions, external script loaders, and unused legacy UI are excluded.
- Original callback closures and their local helper functions are collected from isolated page factories. Collecting callbacks creates no hidden Roblox UI. Modules compile/load only when an action needs them.
- Player avatar uses LocalPlayer.UserId in Roblox. Account stats listen for Data/leaderstats changes. The localhost avatar/art and numerical stats are preview fixtures, not a connection to your Roblox session.

## Measured locally

| Measure | Result |
|---|---:|
| Startup UI Instances, earlier eager six-tab demo | 398 |
| Startup UI Instances, current lazy 22-tab build | 210 |
| Tabs constructed at startup | 1 of 22 |
| Shared UI UserInputService subscriptions | 4 |
| UI frame polling loops | 0 |
| Initial entry/library/catalog/runtime source | about 129 KB |
| Supplied original monolithic script | 2,710,690 bytes |
| New three-photo PNG total | 1,503,148 bytes |

Instance and source counts come from the native headless runtime. They do not measure Roblox FPS, GPU memory, or active-feature costs. The photos, blur, and enabled game features still have a cost.

## Tests

- `tests/integration.luau`: 11 UI integration checks, including lazy pages, state/flags, slider quantization and touch input, dropdown creation, theme changes, late stat data, resize, minimization, reload, and teardown.
- `tests/monody.luau`: construction of all 22 tabs; callback capture for all 16 feature page factories; no hidden renderable UI during capture; movement-setting and skin-selection dispatch; repeated Dungeon start/stop leaves no workers; listener cleanup.
- `tests/features.luau`: reversible rendering profile, protection of character parts, event-based animation filtering, Action2/Action4 protection, fruit-attack loop gating, Right Control isolation, original-sky restoration, and final teardown.
- All 78 production Luau files compile.
- `tests/navigation.luau`: wheel, mouse drag, touch swipe, drag/click separation, bounds, automatic selected-tab reveal, entrance/minimize/reduced-motion interruption, and teardown.
- `tests/loader.luau`: lazy source downloads, image cache, asset-ID fallback, and cleanup.
- Offline font/geometry review covered 3,962 visible text bounds across 1440×960, 910×958, 390×844, 320×700, and 844×390. The one long JSON input intentionally scrolls horizontally inside a clipped field.
- Browser review: updated home artwork, desktop control grid, light theme, and mobile home layout were inspected. Browser control was intermittently delayed; native tests cover the remaining interactions.

## Important fixes

- The original button helper contained a WebSocket command listener, including execution of received code. That entrypoint is never run or included in the release.
- No old Delta executor UI, unused auto-bounty handoff, YouTube script loader, or cinematic remote hub handoff is executed.
- Fruit fast attack starts off, disconnects its Heartbeat when disabled, avoids duplicate tool hooks, and no longer shares Right Control with the UI. Attack packet ordering and configured delays are retained.
- Graphics changes use a batched initial pass and descendant events. They retain original values for restoration, skip characters and Winter Soul-owned effects, and report flag requests separately from read-back verification.
- Non-attack animation filtering uses AnimationPlayed events instead of a Stepped scan, protecting Action2/Action4 tracks and late-configured priorities.
- Sky changes use ClockTime events and restore the same original Sky instances.
- Dungeon workers use cancellation versions; invisible telemetry polling and duplicate delayed startup are removed.
- Dropdowns create at most seven option buttons and reuse them while scrolling.
- Touch sliders temporarily suspend their page's scrolling and restore it on release, focus loss, minimization, or destruction.

## Remaining live validation

Test actual combat, cooldowns, macros, Dungeon, executor hooks, audio permissions, and touch controls in Roblox. The local mock cannot validate remote acceptance, server anti-cheat behavior, physics, asset permissions, or device FPS. Original game-specific logic may need changes after those tests.

One replacement attachment was fully transparent and was not used. No supplied images were uploaded to an external service.

## Navigation and language update

Tab scrolling uses the existing four shared input listeners; no frame loop was added. The brief snowflake entrance stops on minimization and respects reduced motion. Imported FFlags labels and cinematic errors are in English, and the companion defaults to English. Desktop wheel and mouse-drag navigation were exercised in the localhost preview; Roblox touch input remains subject to live validation.

## Supplied-feature release

See CHANGES.md. New tests cover shared widgets, real keybind dispatch, Script Hub, Pain packet order/cooldown, Gravity hold/release/cooldown, Dragon pose generation and external override restoration, rebuilt visual startup/render/stop, and supplied Dungeon/Bounty/Tiki load/configuration/teardown. Ten critical algorithm spans match the supplied sources after documented ownership normalization. The three-second entrance completes at 3.0 seconds.

The browser preview connection was unavailable during this update; native phone/landscape render and geometry checks were used. This does not claim live Roblox or device testing.

`tests/revision.luau` covers fitted 853×393 touch landscape, fixed timing controls, Auto Bounty placement, untranslated labels, the external Dragon list, explicit configuration persistence, and native Soru handler dispatch. Native game behavior still requires live validation.

`tests/preferences.luau` covers automatic save, immediate rerun flush, callback-driven enabled-state restoration, lazy pages, live Dragon players and teleport-resume ordering. `tests/soru_action.luau` covers native action dispatch, immediate movement observation and exactly-once release. These mocked tests do not establish live phone compatibility.

`tests/desktop_tabs.luau` verifies desktop direct input when global cursor coordinates are unavailable, wheel deduplication, last-tab selection through All tabs, native scrollbar enablement and unchanged touch controls. The preferences and keybind tests also cover fresh-runtime restoration.

## Fruits and companion validation — 2026-12-01

All 16 suites pass: integration, monody, features, navigation, loader, widgets, feature_controls, supplied, automation, responsive, revision, preferences, soru_action, desktop_tabs, companion and fruits. The full catalog now has 23 lazy tabs; the 22-tab counts above describe the earlier measured baseline.

- `tests/fruits.luau` executes the real module with mocked game services: one cached ItemConfig scan, temporary quantity restoration (including absent originals and newer replication), original mesh selection, script/remote removal, local hand grip and bite, duplicate-action guard, tap-to-eat, respawn cancellation, fallback reel/winner/viewport resize, equip from reveal, native payload/model staging, thread-identity restoration and teardown. The real DevilFruit value stays unchanged throughout.
- `tests/companion.luau` spawns the actual companion and exercises expression frames, resize, proportional sampling at 512/1024/1254 texture sizes, and cleanup. CanvasGroup retains clipping during the existing rotations. See [Roblox frame documentation](https://create.roblox.com/docs/ui/frames).
- `tests/preferences.luau` additionally covers Dragon's external toggle/list, row reuse, joins/departures, backend selection, close behavior and migration of the old string selection.

The native game spinner, held-prop alignment across actual avatar rigs and the reported companion appearance need a live Roblox check. These local tests do not measure GPU behavior or prove parity with every current game animation. Localhost displays the Fruits controls; its game actions remain preview-only.

## Full fruit-tool restoration

`tests/fruit_browser.luau` drives the actual storage and gacha panel: per-fruit +/-/direct input/reset/equip, ownership filters, search, Add Missing, All +N, Reset All, active-edit protection, gacha card selection, random, badges, minimize/close, row reuse and bounds at 320×700, 390×844, 853×393 and 1440×960. It uses fixture fruit data, not a live account.

`tests/fruits.luau` additionally verifies maintained overrides after replication, preservation of the latest real amount, individually resetting one fruit, uncapped bulk counts and stopped idle writes. It exercises native spinning without a 3D model and checks that its fallback goes straight to the reveal without playing another reel. All 17 suites pass; all 79 production files compile. The earlier no-polling storage design is superseded by the supplied original's one-second maintenance, gated to active overrides.

## Organization, original Fruits and Player List

18 local Luau suites pass; 79 production files compile. `tests/organization.luau` checks the exact 23-tab order, one ESP tab, original-only fruit actions, visual/graphics placement, migrated flags, compatibility page aliases and all seven saved palettes. `tests/player_inspector.luau` checks full-body rendering, script removal, replicated gear/stats, event updates, unknown fields, detached subscriptions, reused roster buttons and responsive sizes. The preview uses [Roblox avatar thumbnails](https://create.roblox.com/docs/reference/engine/classes/Players#GetUserThumbnailAsync) when character geometry is unavailable.

`tests/original_fruits.luau` exercises the supplied storage maintenance/reset and close/reopen, original native gacha payload, supplied fallback reveal, teardown and absence of equip props. `tests/fruit_source_parity.py` compares **both complete script bodies** to their supplied originals after ownership and reopen normalization. The earlier custom fruit module and browser tests are removed with that implementation. The original ten gameplay proofs still match.

These checks use mocked services. They do not establish live device performance or access to inventory that the server does not replicate. Full-body view, native original fruit windows and opponent fields still need an in-game check. Main mobile window dimensions remain unchanged.

## Fruit presentation and automation logs

19 Luau suites pass and 80 production files compile. The fruit-body parity check still compares both complete original bodies; styling is appended outside those bodies.

- `tests/original_fruits.luau` also verifies the redesigned original windows at 320×700, 390×844, 853×393 and 1440×960, centered quantities, footer clearance, native minimize/reopen, palettes and original plus-button callbacks.
- `tests/automation_logs.luau` checks native panel rendering, changed-phase/target/room reporting, controller handoff/stop, duplicate folding, bounded history, worker errors, URL redaction and Clear. `tests/automation.luau` verifies forwarding from the actual extracted Bounty notification/log source.
- `tests/loader.luau` checks the fourth photo's cache, correct lower-right assignment, unchanged Rain usage and the existing asset-ID-only fallback.

The supplied Home portrait was copied byte-for-byte. No new raster image was generated. These are local mocked runtime/geometry checks, not screenshots from a live Roblox session.

## Streaming and visual expansion

21 local suites pass; 88 production Luau files compile. The catalog contains 25 tabs, with one page built at startup and no new feature eagerly enabled.

- `tests/new_features.luau`: self/all identity covers, images, truncated text, tagged full-body view, overhead/player-list restoration, boat seat detection, relative scale and color/rainbow reset, Project Spooky magnet geometry/cadence, world NPC labels, V4 accessories/sequence cancellation and unchanged real race.
- `tests/new_protocols.luau`: source-verified stat/race/Cyborg/Ghoul/Draco payloads, no requests on module load, the supplied Dragon visual payload and hold release, absence of the cancelled LinearVelocity boost, two consecutive standalone privacy teleport continuations and cleanup.
- Existing automation checks exercise every new player ESP style and head marker. Organization/loader tests cover the 25-tab order and lazy startup. All prior source parity checks continue to pass.

The source-derived Draco request comes from the local `ReplicatedStorage.DialoguesList.NPCs.DragonWizard` dump; no guessed endpoint is used. Shop tests call mocked remotes and make no live purchase. Tests do not establish account eligibility, mesh/audio permissions, native VFX correctness or protection of every streaming overlay.


## Pulse tracking, fruit skills and remote HUD loading

23 local suites pass; 90 production files compile. All critical source and complete original Fruits-body parity proofs remain unchanged.

- `tests/pulse_visuals.luau` exercises exact 0.4-second phases, the native main/floating toggle, target lock and blacklist checks, root collision restoration, respawn, normal-tracker handoff, 120 phase changes with bounded subscriptions, five native effect payloads/clock/geometry, duplicate-preview rejection, temporary-anchor cleanup and the removed V4 HUD. These tests do not simulate server hit acceptance.
- `tests/hud_loader.luau` uses the actual Loader and default compiler/environment path with a controlled HTTP fixture. It exercises two failed requests followed by success, a complete failed download and retry, lazy source fetching, editor DisplayOrder, main-window minimize/restore, touch dragging, saved edit snapshots, reset, widget locking, closing during a pending download and listener cleanup.
- GitHub's public tree for the previous pinned runtime contained every one of its 88 production sources, including `factories/HUD.lua` and `modules/ui/controls_hud.lua`; both public HUD files matched the local bytes. The user's device-specific download failure has not been reproduced against a live Roblox executor. Retries and explicit path errors improve recovery and diagnosis.
- Fruit schemas were checked against the user's local game-source dump: `Effect.Container.FlameEruption`, `FlameExplosionMesh`, `IceRockExplosion`, `LightArrow` and `MagmaC`. No source dump is bundled. Local previews call the native effect player, use the native MasterClock where required, and never write fruit ownership or send attack requests. Native game-owned effect particles finish their existing lifetimes; the wrapper only owns its temporary Magma anchor.

V4 transformation logic remains unchanged following the user's correction that its animation works. Supplemental aura reductions and HUD removal are code-verified; their appearance still needs a live in-game check. No screenshot or live Roblox performance claim is implied.


## Movement, configuration and interface revision

24 local suites pass; 91 production sources compile. `tests/user_revision.luau` checks exact original Gravity pre/post holds, its floating toggle, manual player and island destinations, one-trip completion, pulse interval changes, native ESP flag synchronization, world outlines, reset with a deliberately mismatched switch/backend, fresh-runtime disabled restoration, dependent dropdown ordering, external script execution only on click and amplitude bars during visible playback/pause/resume.

`tests/original_fruits.luau` also asserts the supplied root is hidden until styled, tests upward touch dragging and compact bounds, and includes a narrow short-screen case. `tests/soru_action.luau` exercises the source-backed handleAction/BoundActionSoru signature. The available Sweet Exploit UI source contains no working Soru implementation to copy; native game source was used to correct dispatch. `tests/pulse_visuals.luau` covers longer fruit sessions and cleanup. Existing source proofs remain unchanged.

V4 presentation is removed and controller activation defaults/calls are disabled. The audio display follows real amplitude, not an FFT or invented frequency measurements. Its render subscription stops on hidden/paused states. No new feature runs at startup, and external Script Hub scripts were tested through a controlled fixture rather than fetched or executed against the user's game.

The reset regression additionally verifies that the floating Flashstep action can be recreated after all widgets are cleared. Shared floating widgets use the same destroyed-instance guard.


## Gravity lifecycle and compact interface

25 local suites pass; 91 production sources compile. `tests/gravity_restart.luau` checks successful attempts followed by immediate off/on restarts after cooldown, stale delayed releases, injected equip exceptions, a hung equip with watchdog recovery, three consecutive island trips, switch synchronization, circular control geometry, bounded card width and a single permanently white FOV stroke.

`tests/original_fruits.luau` now drags the real full-header handle and verifies the panels' screen order is above the main UI, in addition to phone geometry and ownership checks. Navigation/responsive suites still cover every tab. The Gravity source proof explicitly normalizes the new cancellation/error wrapper and token arguments; every supplied hold duration and TP operation remains covered by the original hash. Both full original fruit bodies remain unchanged.

These tests use controlled services and fault injection. They do not prove the game's live cooldown duration, server teleport acceptance, native UI hit testing or device rendering.


## Original Gravity, outside-control styling, Ken and snowfall

26 local suites pass; 90 production sources compile. `tests/gravity_source_parity.py` checks the complete supplied Gravity helpers and original target, F, hop and Heartbeat core using recorded source hashes; only signal ownership is normalized. The old watchdog/token-wrapper normalization has been removed from `tests/source_parity.py`. Gravity's missing PostTpLockDuration configuration entry is 0.08 seconds; no hold duration is changed.

`tests/gravity_restart.luau` now verifies the requested original persistent On/Off behavior, multiple attempts, restored inside pill geometry, outside size/shape application, snowfall pause/resume and white FOV. Its old fault-recovery/island cases were removed with those superseded features. `tests/user_revision.luau` verifies fresh-runtime HUD style persistence and reset. `tests/ken_state.luau` verifies no idle Ken request, active-bounty-only maintenance, stopped maintenance and explicit native disable.

Snowfall uses at most twelve desktop/eight touch image instances and owned native repeating tweens, with no Lua frame callback or scheduling loop. The browser preview uses a lightweight CSS approximation. The icon PNG was downloaded from the public Roblox thumbnail endpoint for asset 101235206534566 and visually checked; it was not generated or redrawn.


## Current destination and layout revision

26 local suites pass and all 91 production Luau files compile. The newest Gravity attachment is byte-identical to the prior supplied script (17,158 bytes; SHA-256 `2a4d354a16fb07d68f56d9ca2db26d6886cbc55fe0c113792cdf1a362e0b992f`). The full original core still matches its preservation proof; new player/island selection is implemented after that core. No F timing or attack sequence was changed.

`tests/gravity_restart.luau` covers persistent manual player/island modes, repeated F attempts, deferring destination changes until F completes, 10px paired-card gutters, 8px row gaps and actual display-name/username rendering. `tests/user_revision.luau` covers dependent sea/island restoration and prevents a saved player parameter from overwriting Island mode. Existing configuration, source, lifecycle and loader checks pass. These are local mock-runtime checks, not live server or phone performance measurements.


## Floating actions, Gravity cleanup and window motion

Fixed a Lua conditional in the shared floating-widget adapter that attached an enable toggle to Sanguine and Super Jump action buttons. Tapping those actions now runs the action instead of calling the enable callback with no value. Audited all eight shared mappings and tested repeated actions plus the six persistent toggle mappings.

Gravity settings no longer create a floating control while the feature is Off. Switching Gravity Off destroys its floating control immediately; switching On recreates it. A missing Gravity tool produces a visible error. A failed scoped F task releases the busy state for later attempts, and delayed stop releases check their sequence token so an earlier Off cannot interrupt a new F hold. The supplied F sequence, its durations and the target loop remain unchanged. The source proof explicitly normalizes the two guarded stop callbacks; it does not treat those cleanup edits as original source.

Snowflakes are larger, higher contrast and drawn above opaque cards, still using at most twelve desktop/eight touch particles and owned native tweens. Minimize shrinks and fades the window; reopening recenters it and uses a short upward fade/scale transition. Reduced motion, interruption, unload and minimized snowfall cleanup remain supported.

26 local suites pass; all 91 production sources compile. Regressions cover live-adapter Sanguine impulses and repeat taps, Super Jump dispatch, all shared toggle mappings, Gravity removal/recreation, stale stop callbacks, injected equip failure/retry and restoring the window center. Live Gravity teleport acceptance remains unverified.


## Saved effects state and Gravity input diagnostics

Found a reproducible shared cause for absent snowfall and window transitions: Reset Configuration set every constructed toggle Off, including Animations, and saved ReducedMotion=true. Appearance switches are now excluded from feature reset. An EffectsVersion marker repairs older profiles once by enabling the requested snow/motion preferences; subsequent explicit Off choices remain persistent. Snow has its own saved state, and explicitly enabling snow enables motion rather than leaving its switch ineffective.

The loader and local entry now use the separately cached snowflake PNG for particles when local assets are available. Config shows the runtime build. The final launch URL includes a release query to request a fresh Loader instead of reusing an unchanged main URL; no client caching failure was reproduced locally.

Manual Gravity travel now accepts a living selected player even when hunting protection flags are present. Automatic targeting retains the supplied protection filters. The input adapter releases focused text fields before F, reports rejected native key calls, and disables/reconciles the feature before it can teleport without a working F press. Gravity status reports the current local input phase or error. The supplied F sequence, hold durations and Heartbeat body still pass the original-source checks; manual filtering and input diagnostics are integration adaptations, not claims of identical overall behavior.

27 local suites pass and 91 production sources compile. The added effects_state fixture advances tween goals over time and checks intermediate minimize/restore opacity and scale, repeating particle movement, interrupted transitions, old-profile repair, reset isolation and new explicit Off persistence. Gravity checks cover protected manual travel versus automatic filtering, releasing UI focus and rejected F input without bare movement. Public native teleport acceptance remains unverified. The sandbox denied creating a listening socket, and the browser reported connection refused at 127.0.0.1:8768; no browser screenshot or live visual verification is claimed for this revision.
