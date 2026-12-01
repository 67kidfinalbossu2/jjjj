# Winter Soul — feature integration

- 22 lazy tabs. **Op Stuff** sits before Aimbot and contains Dragon poses, Dragon targeting/M1/Z, Gravity TP, Pain, and the relocated Kitsune sequence.
- **Auto Bounty** uses the self-contained engine from the supplied `Sweet-Bounty-fixed.lua`; its start control requires Kitsune. Its timings, target checks, retreat, and attack loops remain in the supplied core. The old standalone interface is excluded.
- **Tiki Kaitun** uses the supplied controller, including its combat, arena, safety, reconnect, and reporting logic. **Dungeon** uses the newly supplied targeting, boss-room, attack, and room-transition helpers.
- **Skins** includes the supplied Buddha rainbow behavior and restoration. Its older duplicate in Visuals is removed.
- Shared themed floating controls support one-tap actions and on/off state. Add them from **Keybinds**; existing combat widgets, tracker, sword action, Gravity and flashstep use the same style. The flashstep button calls the game's native R binding for its own sound and animation.
- English-only interface, simpler labels, searchable built-in Script Hub shortcuts, smaller mobile margins, scrollable pages, and a three-second snowflake entrance with reduced-motion support.
- FOV and tracers were rebuilt. ESP uses cached players, 30 Hz geometry and 4 Hz text updates. Static FOV uses event-based positioning; tracer/ESP rendering stops when disabled.
- Custom flag JSON distinguishes accepted requests from verified read-back. Rendering/effects profiles restore saved values. Unsupported flag operations are reported.
- New 16-frame companion artwork is a separate PNG loaded only when requested. It replaces the embedded image blob. Frame layout and generation notes are in `assets/companion-winter.json`.

## Preservation and necessary integration changes

`SOURCE-MAP.json` records supplied-file hashes and final module hashes. `tests/source-proofs.json` records ten critical source spans, compared against the supplied algorithms by `tests/source_parity.py`. Signal ownership, a held-input cleanup registration, and whitespace are normalized for those comparisons; attack vectors, packet order and timing constants remain checked.

Only UI/lifecycle boundaries were adapted: old interfaces and default automatic starts were removed, signal/task/tween ownership was added, Dungeon workers have cancellation generations, and teleport queues return through Winter Soul's loader. Movement automations hand off instead of running simultaneously. Dragon module/mouse overrides are restored before their private environment is cleared.

The supplied Gravity config referenced `PostTpLockDuration` without defining it. That missing value now equals its existing `PostTpHoldTime` (0.08 seconds), preventing an error before F release. The supplied hold sequence is unchanged.

## Validation limits

Local runtime tests validate construction, callbacks, packet arguments/order, scheduling, cancellation and cleanup. They cannot verify server acceptance, live game cooldowns, anti-cheat responses, avatar/audio permissions or actual phone FPS. Test these in Roblox before treating this as a verified gameplay release.

## Follow-up fixes

- Removed editable Op Stuff timings and moved Auto Bounty directly after PvP.
- Dragon pose opens a draggable list outside the main window; closing it disables the pose toggle.
- Short landscape screens now fit a full desktop composition below the Roblox top controls.
- Disabled automatic localization on native and imported UI objects.
- Flashstep tries the game’s Soru input handler or native mobile button before keyboard fallback. This still needs live phone testing.
- Config now has explicit per-account/game Save and Load buttons. Autosave and startup restoration are now enabled, including saved active toggles.

## Automatic preferences update

- Window dimensions remain unchanged as requested.
- Dragon target is a live player dropdown, updated on join/leave.
- Settings now autosave with a short debounce, flush before re-execution, and automatically restore parameters and last enabled states after character readiness. Saves are read back to detect failed writes. Explicit teleport resume is applied after saved settings.
- Saved keybinds reconnect to their controls at startup.
- Flashstep also checks named native Soru action handlers, releases inputs on unload, and provides a status report. It still requires live testing on the affected phone.

## Desktop navigation

Desktop tabs now have native horizontal scrolling, direct tab input handling and an All tabs menu. Touch navigation and window dimensions are unchanged.
