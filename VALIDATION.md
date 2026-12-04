# Winter Soul validation — 2026-12-04

## Current local checks

- 30 Luau suites pass. All 92 production Lua sources compile.
- `full_review.luau`: native Mouse aim with executor hook APIs absent, lock-only resolution, delayed setup idempotence, native-data preservation, camlock master/active separation, movement handoff, invalid activation preflight, callback rollback, Tiki V4 charge/retry/transformation/stop/restart and shared module restoration.
- `cinematic_intro.luau`: supplied timeline through completion, no loading caption, transparent white Skip, skip/minimize/reduced-motion/rerun/unload cancellation and zero remaining render/input listeners.
- `mobile_overlays.luau` and `original_fruits.luau`: portrait/landscape bounds, smaller floating lists, close placement, independent touch dragging, compact fruit geometry, original callbacks and teardown.
- `gravity_restart.luau` (supersedes the former keyboard-sequence fixture): exact supplied native activation/exit payloads, replicated InFlight exit, ignored-stop retries, outstanding-call coalescing, four-second recovery, manual player/island destinations, late responses after Off, mastery/native-remote preflight, error rollback and cleanup.
- The other 25 suites cover integration, all lazy tabs/callback factories, feature controls, FOV/tracers/ESP, loader/retries/cache, widgets/keybinds, supplied algorithms, automation/logs, responsive navigation, preferences/reset/reload, Soru dispatch, player inspection, companion, shop/visual payloads, pulse tracking, HUD loading, Ken state and timed UI effects.

## Source preservation

- `source_parity.py` checks ten sensitive supplied spans, including Kitsune/Pain packets, Dragon casts and Tiki attacks.
- `gravity_source_parity.py` checks the subsequently supplied RJR native payload shapes, InFlight gating, coalescing, recovery interval, widget lifecycle, and removal of synthetic F/position-jump behavior. The old keyboard-loop proof is historical and no longer describes the current module.
- `fruit_source_parity.py` checks both complete original fruit bodies after ownership/reopen normalization; their UI is handled separately.
- `intro_source_parity.py` checks supplied geometry, eye cut-in, timeline after authorized loading removal, and the frame update after progress removal/lifecycle normalization. `SOURCE-MAP.json` records source and final module hashes.

## Practical limits

These checks run in a local Roblox mock with real datatype values and controlled scheduling. The effects fixture advances tween goals over time, rather than only checking final values. It still does not render Roblox frames or measure actual phone FPS. The optional browser preview only represents UI layout.

No live Blox Fruits/Delta session was controlled for this revision. The checks do not establish server teleport or attack acceptance, live cooldowns, V4 eligibility, every native hook variant, external script availability, asset/audio permissions, or exact device rendering. See AUDIT.md for the reproduced findings and their scope.
