# Winter Soul validation — 2026-12-05

## Current local checks

- 43 Luau suites pass. All 101 production Lua sources compile.
- `full_review.luau`: native Mouse aim with executor hook APIs absent, lock-only resolution, delayed setup idempotence, native-data preservation, camlock master/active separation, movement handoff, invalid activation preflight, callback rollback, Tiki V4 charge/retry/transformation/stop/restart and shared module restoration.
- `cinematic_intro.luau`: supplied 638-slot/60fps clip timing and audio start, transparent preparation, white borderless Skip, seven-sheet cap, cached replay, natural completion, skip during playback/preparation, minimize, reduced motion, unload, malformed media pack and preparation timeout without late writes/objects.
- `mobile_overlays.luau` and `original_fruits.luau`: portrait/landscape bounds, smaller floating lists, close placement, independent touch dragging, compact fruit geometry, original callbacks and teardown.
- `gravity_restart.luau` (supersedes the former keyboard-sequence fixture): exact supplied native activation/exit payloads, replicated InFlight exit, ignored-stop retries, outstanding-call coalescing, four-second recovery, manual player/island destinations, late responses after Off, mastery/native-remote preflight, error rollback and cleanup.
- `gravity_bounty.luau`: adjacent tabs, lazy/no-second-GUI embedding, native transfer-to-combat, equip-created native values/remotes, Gravity-only predictive orbit tracking, disappearance/detachment/reappearance and grace expiration, separate logs, death exclusion, nearby reacquisition, invalid preflight, movement ownership, V4 charge/immediate request/coalescing/transformation/off, fresh hop payloads and UI/session restoration, and reset/unload.
- `esp_coverage.luau`: 12,000-stud torso fallback, offscreen markers, independent highlights, range/zero-unlimited, character replacement, unavailable counts, nearest world-marker cap and refilling freed slots.
- `soru_action.luau`, `ken_state.luau`, `new_features.luau` and `new_protocols.luau` now cover selected-target native Mouse aim, camera restoration, missing-target rejection, exactly-once Soru input release, active-only Anti Seat with original-state restoration, privacy state restoration and guarded continuation cancellation.
- The other suites cover integration, all lazy tabs/callback factories, feature controls, FOV/tracers/ESP, loader/retries/cache, widgets/keybinds, supplied algorithms, automation/logs, responsive navigation, preferences/reset/reload, Soru dispatch, player inspection, companion, shop/visual payloads, pulse tracking, HUD loading, Ken state and timed UI effects.

The separate Gravity source package also passes 27 controller scenarios, seven server-hop scenarios, its native protocol/mouse tests and full standalone bundle integration. Hop fixtures exercise browser pagination, native false/slow joins, public API and matchmaking fallbacks, combat waiting, rejection/retry and cancellation. No new live hop or damage claim is made.

- `gravity_startup.luau`: no-character/no-fruit team selection, saved Marines choice, delayed spawn, single outstanding team request, cancellable/timeout startup, native Ken activation, Gravity-flight gate, toggle/Stop and team-only selection without starting farming.

## Source preservation

- `bounty_shared_core.py` verifies the exact current Kit core is embedded in both Gravity bundles, duplicate attack workers are gated off, and the original native Gravity transport appears unchanged in all three consumers. The included `standalone/gravity-source/build.py` reproduces those modules.


- `source_parity.py` checks ten sensitive supplied spans, including Kitsune/Pain packets, Dragon casts and Tiki attacks.
- `gravity_source_parity.py` checks the subsequently supplied RJR native payload shapes, InFlight gating, coalescing, recovery interval, widget lifecycle, and removal of synthetic F/position-jump behavior. The old keyboard-loop proof is historical and no longer describes the current module.
- `fruit_source_parity.py` checks both complete original fruit bodies after ownership/reopen normalization; their UI is handled separately.
- `intro_source_parity.py` checks SHA-256 and sizes for all 88 supplied JPEG sheets and the soundtrack, the binary pack layout, and the complete original frame map. It also checks loading removal and the transparent white Skip style. `SOURCE-MAP.json` records source, pack and final module hashes.

## Practical limits

These checks run in a local Roblox mock with real datatype values and controlled scheduling. The effects fixture advances tween goals over time, rather than only checking final values. It still does not render Roblox frames or measure actual phone FPS. The optional browser preview only represents UI layout.

No live Blox Fruits/Delta session was controlled for this revision. The checks do not establish server teleport or attack acceptance, live cooldowns, V4 eligibility, every native hook variant, external script availability, asset/audio permissions, or exact device rendering. See AUDIT.md for the reproduced findings and their scope.

## Latest regression checks

`rejoin.luau` covers one pending request, paused controls without saved-state loss, once-only guarded reload, acknowledgement, one matchmaking fallback, rollback, early unload and flight-cleanup timeout. `combat_hud.luau` checks V3 combat signal precedence, idle/off behavior and overlapping HUD visibility leases. `ken_state.luau` also checks bounty V3 combat-only/rate gates. `gravity_bounty.luau` exercises the replacement tracker, water floor, old mover cleanup, unacknowledged V4 coalescing and post-Start hop-setting changes. `cinematic_intro.luau` now tests team-menu/loading/spawn gates.

Source checks still pass for all nine protected attack blocks, native Gravity transport, both original fruit bodies, embedded Kit core and every packed intro JPEG/audio byte. Kit's TweenTo and mainLoop tracking spans are unchanged relative to the previous published revision.

`loader.luau` also covers the Config startup-animation toggle, active-intro cancellation, independent UI motion, saved Off before auto-config/spawn, no packed-media fetch while Off, and re-enabling. All 36 suites pass after this change.

## Original Kit restoration

`kit_original.luau` runs the supplied original and production Kit through an identical timeline, comparing movement/state snapshots and every fruit/melee packet: normal M1/melee, next target, temporary disappearance/reappearance, retreat/recovery, stop/restart and optional one-shot. `gravity_bounty.luau` verifies original Kit configuration survives initialization and appears in the UI. `kit_original_parity.py` checks the original digest, full deterministic build and seven byte-identical targeting/movement/attack/hop/retreat spans. `bounty_shared_core.py` now checks the separate frozen Gravity hunt core. Both generated Gravity bundles are unchanged by this release. All 37 Luau suites pass; 96 production Lua files compile.

The Kit comparison fixture uses the requested 0.25s melee interval in both runs. Its additional policy tests fire the target death event, verify no hop before ten seconds, verify a hop is queued after the deadline, and verify a newly eligible player cancels the deadline. The original-span check excludes only the explicitly marked post-kill wrapper block. Movement-control tests verify all four sliders update the engine and persist to the original profile.

## Current media/startup/protection regression checks

- `gravity_attack_gates.luau` first reproduced the safe-zone/no-damage false skip, then checks protection lasting beyond the watchdog timeout, retained target, resumed attacks, native zone geometry/exit, PvP and bounty exclusions, delayed Buso without blocking Auto PvP, pending-request coalescing and all-Off combat diagnostics.
- `startup_resume.luau` covers saved Kit/Gravity mode/team before spawn, one pending team RPC, readiness, cancellation and explicit hop-team precedence. `resume_loader.luau` runs the complete pinned Loader with a saved active profile through the team menu to combat in both modes.
- `cinematic_intro.luau` now asserts that Winter's ScreenGui and Main remain hidden during preparation, team selection and playback, then reveal on finish/Skip. It covers the replacement 265-frame/29fps clip and all prior cleanup paths. `intro_source_parity.py` checks every generated full-resolution sheet/audio chunk and the complete MOV frame map.

The old 638-slot/88-sheet byte-preservation checks described earlier belong to the superseded clip. The current manifest records the supplied MOV digest and the new encoded media chunks. The replacement requires executor JPEG/audio asset support; playback still needs live-device verification.

## Compact controls and Gravity recovery — 2026-12-05

- Dragon pose retains every original shape and now exposes the original Size (10–500) and Spin speed (0–5) ranges in Op Stuff and a compact 268×448 desktop panel, constrained to smaller phone viewports. Closing the pose list disables it.
- Fruit storage and gacha use 320px desktop / at most 288px phone panels with compact rows, headers and independent touch dragging. Original quantity/replication/gacha bodies remain protected; no equip/eat behavior was added. Destroying panels removes their theme bindings and active tweens.
- Remember fake fruits saves per-user visual overrides and panel visibility with a 0.4-second debounce, flushes on unload, rereads real quantities through the original tool, and reopens panels after the intro. Its toggle prevents automatic restoration; Reset Config clears the stored overrides. Missing executor file APIs prevent cross-session persistence.
- Soru, PvP and ESP are grouped by purpose. Silent Aim Lock, its widget and Saishi Sword are removed from the interface, including old saved-control restoration. Remaining aim features are unchanged.
- Config adds UI width/height, Reset UI size and Close Winter Soul. Dimensions restore before initial layout and clamp to available viewport space. Eight new palettes bring Themes to 15.
- Developers adds explicit launchers for the unmodified supplied XAVI Copy UI Tool, Dex, Cobalt and Infinite Yield. Cobalt uses the current GitLab release rather than its unavailable former GitHub URL. Tool authors retain their credits; external tools own their lifecycle.
- Boat contact requires the local player to pilot a boat and a selected living target within 300 studs. The contact attempt lasts at most 0.55 seconds, restores the owned boat on stop/unload and never directly writes the target's position. Whether server physics move another player remains unverified.
- Gravity Start clears expired target/progress timers, fixing the reproduced immediate-skip-after-restart stall. Action/flight blockers now report status, and an expired flight-exit recovery faults visibly. Driver errors stop with diagnostics. Native transport, cooldown gates and attack sequences are preserved. Kit files and behavior are unchanged.

Local verification: 43 Luau suites, all 101 production Lua files compiled, nine protected supplied blocks, original Kit comparison/build, native Gravity transport, complete original fruit bodies and packed intro media checks. The localhost browser preview could not be restarted because this session blocks socket creation; responsive geometry was checked by the native mock, not visually in a live Roblox session.

Additional regression coverage:

- `compact_refinement.luau`: original pose size and frozen/running spin, compact slider input, removed catalog controls, 27 tabs, early saved dimensions/reset/viewport limits, explicit-only developer launches.
- `fruit_preferences.luau`: coalesced writes, per-user restoration, intro ordering, Remember Off and reset. `original_fruits.luau` also validates restored overrides reset to the fresh real baseline and destroyed panels release theme bindings.
- `boat_contact.luau`: valid driver/boat ownership, unavailable target/seat rejection, bounded impulse and lifetime, target isolation, restore on timeout/unload.
- `gravity_attack_gates.luau`: stop, 95-second delay and restart retain the target instead of immediately expiring its old timer.
