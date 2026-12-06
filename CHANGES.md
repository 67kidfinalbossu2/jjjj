# Farm hub and reliability follow-up — 2026-12-06

- Expanded Farm to 21 lazy pages with materials, bosses, mastery, raids, sea NPCs, fruit tools, fighting styles, stats, quest progress, inventory and activity; Tiki and Dungeons are near the end.
- Reused Dragon Fury's target-directed native M1 packet path for fruit attacks, added missing Dungeon Gun selection, and fixed Farm resetting its own switch during movement ownership. Main/floating Off and cancellation rollback now retain user intent.
- Added general native/public server discovery, population filters, recent-server avoidance, alternative candidates and cancellation; fixed discovery reset cancelling its own teleport.
- Restricted Kit's water correction to unsafe crossings instead of low solid-ground routes. The original tween is preserved; queued hops cancel on Off and receive a full attempt budget.

# Latest update — 2026-12-06

- Kit boat extraction is optional; server hopping defaults On. Added vertical water recovery and stronger upright boat holds while preserving the original Kit tween calculation. Failed pickups retry once then skip; recoverable errors keep scanning. Logs include phase and retry/recovery warnings.
- Removed HVH and HUD/Keybind pages from dedicated bounties; Fragments/Dungeons have no HUD. Startup cinematic plays once per script execution. Config can combine two remembered modes in one shared window with exclusive movement ownership.
- Added a Farm starter using current quest/NPC data and optional equipped-gun/NPC fruit support in Farm, Tiki and Dungeons, including the supplied GuitarShoot routing. The full legacy hubs are not executed.
- Added Hop Server for thirteen public event categories with decoded/validated results, filtering/caching, selection, bounded joins and failure restoration.

# Winter Soul — feature integration

- 23 lazy tabs. **Op Stuff** sits before Aimbot and contains Dragon poses, Dragon targeting/M1/Z, Gravity TP, Pain, and the relocated Kitsune sequence.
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
- Dragon target is a toggle opening an external player list, updated on join/leave.
- Settings now autosave with a short debounce, flush before re-execution, and automatically restore parameters and last enabled states after character readiness. Saves are read back to detect failed writes. Explicit teleport resume is applied after saved settings.
- Saved keybinds reconnect to their controls at startup.
- Flashstep also checks named native Soru action handlers, releases inputs on unload, and provides a status report. It still requires live testing on the affected phone.

## Desktop navigation

Desktop tabs now have native horizontal scrolling, direct tab input handling and an All tabs menu. Touch navigation and window dimensions are unchanged.

## Fruits and companion update — 2026-12-01

- **Fruits** combines temporary storage quantities, add-missing, equip, eat, selected/random gacha previews, and reset. The selected fruit and quantity use the existing automatic preferences.
- Storage uses the supplied ItemConfig/ItemReplicationService approach. A single cached catalog scan replaces repeated 3,000-item lookups. Reset restores originals while preserving observed newer replicated quantities; there is no idle storage polling.
- Equipping creates a local, script-free Tool with the replicated fruit geometry when available. A local grip animation lifts it to the mouth and fades it after a bite. Respawn, unequip, reset and unload cancel it. Real DevilFruit data, skills and inventory remotes are untouched. Missing replicated geometry uses a clearly reported generic prop.
- Gacha retains the supplied native `SpinGacha` payload and stages a sanitized original model so the game's own final reveal can run. If the native handler or model is unavailable, a bounded local reel and 3D reveal fit the current viewport. An active real spinner is never replaced. Actual native rendering and executor compatibility still need live testing.
- **Dragon target** matches the Dragon pose toggle/list pattern. The player list lives outside the main UI, updates on joins/departures, reuses buttons and migrates the old saved dropdown selection.
- The companion now uses a clipped CanvasGroup and proportional 4×4 atlas positioning instead of fixed pixel rectangles. This targets the reported neighboring-frame bleed when the runtime resizes the bitmap; existing expressions and rotations remain.
- Mobile window dimensions are unchanged. All 16 local suites pass, all 78 production files compile, and the ten supplied gameplay source proofs still match.

## Restore the full supplied fruit tools — 2026-12-01

The first Fruits integration reduced the supplied editors too far. **Fruit storage editor** and **Fruit gacha cards** now open complete, draggable Winter Soul panels; the quick controls and visual equip/eat additions remain.

- Storage restores search, All/Owned/Missing filters, icons, real-versus-shown quantities, per-fruit minus/plus/direct entry/reset/equip, Add Missing, All +N and Reset All. Direct/bulk quantities retain the original uncapped nonnegative integer behavior.
- Temporary quantity maintenance again reapplies overrides once per second while overrides exist, retaining observed newer server quantities for reset. It stops when overrides are cleared. Panel refresh runs every two seconds only while visible and expanded; focused number entries are preserved.
- Gacha restores searchable clickable cards, rarity labels, 3D badges, random selection, native spinner operation even without a model, the supplied firesignal alternative, local reveal sound/confetti, description and automatic dismissal. Missing-model native spins go directly to the final reveal instead of a second custom reel. The fallback uses the fruit's sprite when its original geometry is unavailable.
- Panels reuse their rows/cards, support minimize/close and remain inside desktop and phone viewports. The main UI dimensions and supplied combat algorithms are unchanged.

All 17 local suites pass and all 79 production Luau files compile. Native game compatibility remains subject to live Roblox testing.

## Organize tabs and return Fruits to the original logic — 2026-12-01

- Fruits now runs the two supplied original script bodies. The equip/eat additions, custom replacement logic and fruit browser are removed. Storage and gacha retain their original algorithms, controls and reveal. Adapters only own resources, permit reopening the window and restore/stop resources on unload.
- Order: Home, Op Stuff, Aimbot, Soru, ESP, PvP, Auto Bounty, Macro, Player List, Tiki Kaitun, Dungeons, Teleport, FFlags, Skins, Fruits, Visuals, Companion, Script Hub, Keybinds, HUD, Music, Config, Themes. ESP appears once; the omitted Macro tab remains with combat tools.
- Player List has a searchable reusable roster and selected-player profile with a full-body view, available health, level, bounty/honor, team, fruit, sword, melee, gun, equipped tool and race. It defaults to the local player. Data and equipment update through signals. A static, script-free character clone is used when available; the Roblox avatar thumbnail is the fallback. Hidden server information is labeled Not replicated. Spectate and blacklist remain.
- Character copies are reused during equipment changes; roster rows are reused on departures/joins. Subscriptions to the previous selected player are disconnected. No player-inspector frame polling is added.
- Ghost Ship, Buddha rainbow and Sky Changer live in Visuals. Graphics controls live in FFlags; duplicate Config and obsolete Home definitions are removed. Aim tracers are labeled as target tracers, separate from ESP player tracers. Bounty ESP is labeled as a bounty target marker.
- Seven real palettes: Dark, Light, Obsidian, Midnight, Rose, Frost and Latte. Theme save/load supports every palette. Moved settings and old Players/Dungeon page names are migrated or aliased.

This supersedes the previous fruit integration and its equip/eat behavior. Original gameplay source proofs remain unchanged. Live rendering and available opponent data still depend on Roblox/game replication.

## Fruit presentation, automation logs and Home portrait — 2026-12-01

- Both original fruit tools now receive a Winter Soul presentation adapter: rounded glass surfaces, the same fonts/palettes, snowflake header, compact uniform actions, centered quantities, larger fruit icons and readable gacha cards. Responsive layouts keep their list and footer separate; minimize, drag, close/reopen and entrance motion remain usable. Geometry is cached so dragging does not repeatedly lay out every fruit row.
- The adapter runs after the complete original bodies. Storage quantities, filters, native gacha protocol, reveal, timing and callbacks are unchanged. No equip/eat additions return.
- Tiki Kaitun, Dungeons and Auto Bounty have timestamped activity panels with Copy/Clear, duplicate folding and a 100-entry limit per controller. Display refresh is limited to five times per second and pauses for inactive/minimized pages while collection continues. URL/token strings are redacted from diagnostic text.
- Bounty forwards its existing OnLog stream; Tiki forwards its existing UI notification hook. Tiki and Dungeon sample read-only progress once per second while enabled, and report changed phases, rooms, targets, recovery and errors. Existing scoped worker failures are recorded. Stopping or handing off cancels the corresponding monitor. The Bounty handoff now uses its actual Start/Stop API.
- The supplied monochrome portrait replaces only the lower-right Home card. Existing Rain/Room/Night assets remain in their other positions. The new image has its own optional HomePortrait asset override and release-specific local cache.

All 19 local Luau suites pass; all 80 production files compile. Both complete original fruit bodies and the ten supplied gameplay proofs still match after the documented ownership normalization. Live Roblox rendering remains a separate validation step.

## Streaming, ESP, Race V4, boats, Shop and NPC Magnet — 2026-12-01

- Added **Streaming Mode** after Player List and **Shop** after Fruits, bringing the catalog to 25 lazy tabs.
- Consolidated the three supplied privacy variants into self/all-player settings with UI identity/avatar covers, truncated-name matching, overhead hiding, optional player-list/chat hiding, status and teleport continuation. GUI changes use events instead of repeated Heartbeat scans. Covers and tracked properties restore on disable/unload; identity tags also handle Winter Soul CDN thumbnails and avatar viewports. Protected surfaces can remain unavailable to a runtime; this is local masking, not a guarantee about every recording source.
- A standalone teleport bootstrap carries privacy settings without launching a duplicate full hub. Scope connection pruning is amortized rather than scanning the entire active list on every subscription.
- Player ESP adds full boxes, skeletons, minimal tags, overhead labels, team colors/filtering, range, head markers and highlight depth. Separate world markers cover enemy NPCs, identified bosses, chests and dropped fruits, with native BillboardGui placement and a capped cache. World text updates at 4 Hz while enabled; initial discovery is batched and subsequent changes are event indexed.
- Imported the supplied seven-race V4 visual sequence into Visuals without Rayfield or automatic startup. Controls retain full/fast transformation, permanent aura, models, HUD, sound, custom color, scale and race-skill previews. Meshes use SpecialMesh parts instead of assigning the read-only MeshPart.MeshId property. Wing motion animates a relative weld; cancellation generations, owned cleanup, animation/tween stopping and camera restoration prevent old previews from attaching to a new one. Real Race/RaceEnergy/RaceTransformed data is not spoofed. Optional skill movement is separate and defaults off.
- Added the supplied Dragon M1 visual payload, with its original hold parameters and explicit cleanup. It invokes a local effect; no attack remote or cancelled LinearVelocity boost is added.
- Combined boat size/paint scripts under Visuals. Detection prefers the occupied seat and boat folders, then the supplied nearby-seat approach. Scale is relative to the model's captured original; reset restores actual original colors/materials/transparency. Cached paint parts and a 10 Hz rainbow replace per-frame full descendant repainting. Scale maintenance stops when inactive.
- Added source-backed Shop requests, executed only from button clicks. Cyborg/Ghoul/stat/race requests follow the local shop source; Draco uses the local Dragon Wizard dialogue's `InteractDragonQuest` payload. Server requirements and responses are retained.
- Added NPC Magnet from Project Spooky without its unrelated features, preserving range, destination offset and cadence. It stops scheduling when disabled.

All 21 local Luau suites pass; 88 production files compile. Native game effects, asset availability, server acceptance and actual capture/privacy coverage still require live Roblox testing. Existing critical gameplay and complete fruit-body proofs remain intact.


## Pulse tracker, fruit previews and HUD loading

- Added a separate Pulse tracker with a shared floating toggle, fixed 0.4-second follow/release phases, retained target lock, blacklist/range/life checks, bounded phase subscriptions and immediate cancellation. Normal and pulse tracking hand off movement; both restore captured collision settings when stopping.
- Added five source-backed native fruit-effect previews under Visuals. Game clock fields and native payload geometry follow the supplied local effect source. Repeated clicks are guarded; preview anchors are owned and cleaned. Existing Dragon M1 and attack algorithms are unchanged.
- Removed the added V4 status HUD and its infinite vignette tween. Reduced supplemental aura particle size/rate/lifetime, glow and sound volume; kept the working transformation sequence. NPC Magnet is first in PvP.
- Verified every production file from the previous pinned release is present in GitHub's tree, including both HUD files. HUD controls now use the direct native bridge, minimize the main window during editing, restore it when done, and render above it. Touch dragging uses the input position. Discard restores the latest edit snapshot, Reset closes overlays, and saved layouts load before editing, preserving default positions for Reset.
- The loader retries failed/empty HTTP responses and retains the source path in errors. A failed lazy module download rolls back its toggle and remains retryable.

Validation: 23 local Luau suites; 90 production files compile; all ten critical source proofs and both complete original Fruits-body proofs pass. Native effect appearance, physics and accepted hit rates still require Roblox testing.


## Configuration, movement and interface revision

Fixed feature initialization copying runtime defaults over saved controls. Native player ESP now synchronizes its component flags before starting. Reset reconciles loaded effects even when a control already shows Off, clears world/player overlays, cancels previews, stops music, and persists disabled states without loading unused features. Configuration applies dependent parameters in registration order.

Gravity retains the exact supplied F sequence with native main/floating controls, selected players, all three supplied island catalogs and a single island trip. Soru recognizes the game's actual handleAction name and BoundActionSoru action. Script Hub restores ten external Monody launchers and runs none automatically. Tracker phase timing is adjustable from 0.05 to 2 seconds.

Added an amplitude-driven music bar panel with no idle render subscription, body outlines for world ESP, longer configurable fruit preview sessions and explicit Stop. Fruit roots stay hidden until styled; both original windows have compact phone/short-screen layouts and larger touch drag handles. The main phone UI is slightly narrower and higher. V4 previews/controls are removed, and automatic V4 requests are disabled.

Validation: 24 local Luau suites and 91 production sources compile. Ten sensitive algorithm checks and both complete original fruit-body checks still match. Tests cover fresh-runtime settings, full reset, Gravity timing/player/island travel, music state/cleanup, Script Hub click-only execution and touch dragging. Live Roblox VFX, physics and executor behavior are not established by these mocks.

Floating Flashstep and shared widgets also recreate correctly after Reset or Remove floating controls. The regression test resets a live Flashstep widget and activates it again.


## Gravity restart, circular controls and fruit window access

- Fixed old delayed F-up callbacks releasing a newly started Gravity attempt. Cancellation and release callbacks are now token-owned. The supplied F hold durations and TP operations are preserved.
- Added error finalization and bounded stalled-attempt recovery so a failed equip cannot leave Gravity permanently busy. Repeated enable calls preserve the current attempt; island completion synchronizes actual control and saved values.
- Narrowed the main window and shared control cards. Shared switches and floating controls are circular; floating labels appear on hover/touch and circles wrap into columns on short screens.
- Fruit storage/gacha now use a display layer above the main UI and full-viewport coordinates. A full-header drag handle tracks one touch, panels start higher on phones and orientation changes refit them.
- Simplified FOV to one white outline and removed the color/rainbow choice. No FOV animation loop remains.

25 local suites pass; 91 production sources compile. Native teleport acceptance and actual F cooldown still need in-game validation.


## Original Gravity restoration, HUD styling, Ken and snow

Restored Gravity directly from the supplied source, replacing only its standalone UI/startup graphics, defaulting the switch off, and supplying the missing PostTpLockDuration entry. Removed custom destination modes, automatic one-trip shutdown, watchdog and sequence wrappers. The original continuous loop remains On until switched Off. A full-core source proof now covers the helpers and entire movement/target/hop loop.

Restored the previous inside sliding switches while retaining the approved window size and circular floating controls. HUD now saves floating size and shape choices and applies them to existing/new widgets, including readable ON/OFF states. Added bounded native snowfall behind the interface, disabled by reduced motion, minimizing, unload or its Themes toggle. The exact title asset's public PNG thumbnail is exported separately.

Fixed the Auto Bounty Ken helper running while bounty was off. Auto Ken is now explicit, defaults off, and only maintains Ken during active bounty. Disable Ken is an explicit native off action. Combat attack sequences remain unchanged.

26 local suites pass; 90 production sources compile. Original Gravity full-core, ten sensitive source spans and both original fruit-body proofs pass. Live game teleport/asset behavior still needs Roblox testing.


## Gravity destinations, tighter controls and account identity

Added Automatic / Player / Island destination controls around the original Gravity core. The latest supplied script has the same SHA-256 as the earlier source. The original helpers, F key sequence, timing constants, movement and Heartbeat loop still pass the complete-core proof. Explicit destinations use a small selection adapter; island positions come from the original Teleport catalog, without tweening. Selection changes wait for an active F sequence to finish, and explicit destinations do not trigger automatic server hopping. The main and floating controls remain persistent On/Off switches.

Paired compact cards now sit 10 pixels apart instead of being centered within oversized columns; vertical spacing is 8 pixels. Approved window sizes and inside sliding switches are unchanged. Home and the header use the actual Roblox display name, and the account card shows the username beneath it.

26 local suites pass; 91 production sources compile. Added checks for destination changes during F, repeated island attempts, saved sea/island/player mode ordering, actual card gaps and account identity. Live Roblox teleport acceptance remains unverified.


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


## Full audit and new repository — 2026-12-04

Reviewed aim setup/lock state, shared toggles/actions, movement ownership, Bounty activation, Tiki V4 and mobile auxiliary UI. Added native Mouse aim capability handling, idempotent adaptation and restoration, separate camlock master/acquire behavior, honest failed-control state, finite Gravity orientation, native cooldown gating and tracker/automation handoff. Invalid starts preserve the current movement owner. Supplied attack/cast spans remain checked.

Restored farming-owned Tiki Auto V4 with charge/transformation checks and bounded retries. Exposed Dragon Z hold. Reduced mobile pose/player/fruit overlays and corrected the missing expand icon. Integrated the provided nine-second anime scene without loading caption/progress and with a transparent white Skip button; completion, skip, minimize, reduced motion and unload own all temporary work.

Production entry and teleport continuations now target 67kidfinalbossu2/jjjj. Current documentation is rewritten around the actual implementation and validation limits. 30 local suites pass and 92 production sources compile. See AUDIT.md and VALIDATION.md.

## Native Gravity, restored snowflake entrance and narrower windows

Replaced the previous Gravity key-hold/local-position-jump path using the subsequently supplied RJR source. The controller uses the tool InFlight BoolValue and the native activation/stop payloads; repeated early stops are coalesced while a call is pending. Off destroys its floating control immediately and continues only cleanup of an already-owned flight. Player and island choices remain supported. The original snowflake entrance is again the default, with the anime cinematic retained as an optional startup configuration. Desktop width is 800px, landscape reference width is 920px, and auxiliary player/pose/fruit windows are narrower. Fruit quantity controls reflow inside the reduced width.

Added separate Gravity Bounty and Dragon Anchor experiment scripts. Local protocol/controller/integration checks pass; live server acceptance and in-game visuals remain unverified.


## Gravity Bounty integration, targeting, overlays and cleanup — 2026-12-04

Added adjacent Auto Bounty kit / Auto Bounty Gravity tabs, separate logs and movement ownership. The confirmed-working Gravity transport is unchanged. The surrounding bounty engine now tracks target deaths across respawns, promptly selects another eligible player, ascends while scanning, abandons stalled attacks and supports native/public/matchmaking server-hop fallbacks with combat waiting, acknowledgments and retries. Resume queues use cancellable intent files.

Removed duplicate ESP label styles and map-wide X-Ray. Player coverage now supports a 30,000-stud default, zero/unlimited range, edge markers, partial-rig roots, character replacement and independent highlights. World marker budgets prioritize the nearest event-indexed candidates and refill freed slots. Soru's button now establishes native Mouse aim and a temporary aimed camera/input position. Kitsune Anti Seat no longer disables sitting while farming is off. Streamer Off restores owned UI state and invalidates the new teleport continuation; added Restore original UI.

33 Winter mock suites, four source-preservation checks and all 95 production Lua compilations pass. The separate Gravity engine also passes 27 controller scenarios, seven hop scenarios, native-protocol/mouse tests and its bundled integration test. These are local checks; live hop acceptance, actual Soru displacement/damage and executor-specific behavior still require in-game validation.


## Shared Kitsune lifecycle for Gravity — 2026-12-04

Gravity Bounty now uses the actual Kitsune core for target scanning, hunting, hopping and nearby TweenTo movement, with Kitsune's attack workers disabled. Gravity transport and fair skill rotation remain separate. The hybrid uses private globals/config paths, so loading or stopping one mode cannot invalidate the other's session token. Its alternate hop worker is not started. Included the modular Gravity sources and a reproducible build script.

Both bounty modes hold temporarily missing/protected targets for ten seconds, then resume normal scanning without marking absence as a death or applying a manual skip penalty. Returning players remain eligible. Confirmed deaths select another eligible player promptly; new targets cancel pending automatic hops before a join request is sent. Gravity equips from the backpack before waiting for equip-created native values/remotes.

Restored bounty-specific Auto V4 toggles and readiness diagnostics. V4 attempts are full-charge, transformation, running-state and retry gated; the hybrid also waits for Gravity flight exit. Existing attack packet spans and the native Gravity transport remain preserved.

Regression coverage includes delayed equip-created remotes, missing/detached/returning targets inside and beyond the grace window, same-core nearby tween calls, kill-to-next-target continuity, namespace isolation and V4 low-charge/active/off behavior. Live Portal X replication, hop acceptance and actual damage still need in-game validation.


## Supplied sprite intro — 2026-12-04

Replaced the previous procedural cinematic with the newly supplied 10.63-second sprite clip as the default remote/local entrance. Preserved all 88 JPEG sheets, the soundtrack, 524 unique frames and complete 638-slot/60fps display map. Extracted Base64 offline into a single pinned binary pack, retaining the supplied JPEG/audio nonce format during asset registration.

Removed loading text/progress entirely; preparation remains transparent. Skip is white, medium-weight text without a background or border and has a 44px touch target. Kept a seven-sheet warm window with the current sheet above prefetched sheets, bounded preparation and cleanup for finish, Skip, replay, minimize, reduced motion and unload. The snowflake entrance remains available with CinematicIntro=false.

Updated mock playback/lifecycle and loader tests and added byte-level checks of the packed media. Native executor JPEG/audio registration and actual playback in Roblox still require in-game testing.


## Gravity Auto Ken and team-first startup — 2026-12-04

Gravity no longer forces the shared Auto Instinct setting Off. Added saved Gravity Auto Ken and Gravity join team controls, plus corresponding standalone settings. Ken maintenance starts with farming, respects Gravity-flight ownership, and stops on Off/Stop.

Startup can begin at the team menu without a character or fruit Tool. It selects the saved Pirates/Marines team, waits for spawn/backpack readiness, then equips and validates Gravity. Pending startup keeps the switch active, coalesces repeated Start/team requests, supports cancellation, and reports a bounded 20-second timeout. Selecting a team independently does not activate farming or Ken. The shared core no longer forces its default team while the Gravity mode is idle. Existing active-character invalid-fruit preflight remains protected.

34 Winter mock suites pass, including new menu-start, delayed/slow team request, saved-team, cancellation/timeout and native Ken lifecycle coverage. Live team selection and observation availability still depend on the game session and executor.

## Gravity tracking and lifecycle reliability — 2026-12-04

- Gravity-only RJR-style sampled prediction (0.162 lead, 0.08s sample), 10-stud orbit refreshed every 0.7s, bounded frame movement and pullback correction. Reuses one cursor/connection with cleanup before flight, target replacement, idle, retreat and stop. Kit tracking functions remain unchanged.
- Water-safe chase floor and cleanup of stale corpse-following movement before ascent.
- Combat-only Auto V3 for both bounty modes and generic PvP; bounded requests and Gravity/V4 action gates. Charge-change V4 priority with one request awaiting confirmation rather than overlapping cinematics.
- Fresh Gravity hop snapshots and explicit configuration/session restoration in Winter before Start. Corrected stale Tiki/Kit resume intent and failed-start invalidation.
- Rejoin saves desired settings, pauses automation, waits for Gravity cleanup, prevents double teleports, makes one public fallback and restores switches on failure. Queued loaders reuse an existing active window.
- Intro waits for loaded game, living character and completed team selection. Optional cinematic HUD ownership is reference counted, including unload/error cleanup. HUD has a native recovery action.

36 Luau mock suites pass; 96 production Lua sources compile. These checks cannot establish live server acceptance or device performance.

## Saved startup-animation setting — 2026-12-04

Config now has a Startup animation toggle. Off cancels the active intro and prevents both the cinematic and snowflake entrance on subsequent runs. Its saved account/game preference is read before playback or media-pack download, without disabling normal interface motion. Re-enabling restores entrance playback. Loader tests cover immediate cancellation, persisted Off before spawn, no media download, and re-enabling. All 36 Luau suites pass.

## Restore original Kit algorithms — 2026-12-04

Rebuilt Kit directly from the supplied Sweet-Bounty-fixed.lua engine. Restored original target validation, scan cadence, no-target/post-kill behavior, hunt/tween, retreat and hop sections, as well as both original attack modes. Removed the added target suspension and Gravity driver branches from Kit. Kept optional combat-only V3, charge-gated V4, active-only Ken/Anti Seat, owned cleanup and Winter's guarded reload destination.

Winter no longer replaces loaded original Kit settings with its UI defaults when initializing the backend. Added original-profile/UI reconciliation coverage. Gravity builds now read their own frozen reviewed hunt core; both generated Gravity bundles remain byte-identical to the previous release.

37 Luau suites pass, including side-by-side supplied/production gameplay and packet traces. Seven complete original algorithm spans and the deterministic original-source build are checked separately. Live server behavior still needs verification in Roblox.

The subsequent requested exceptions are explicit adapters: Kit's melee interval is 0.25s even when an older original profile contains 0.1s. A confirmed target death starts a ten-second search; neither the original immediate-exhaustion branch nor its old no-target timeout can bypass that wait. A new eligible target cancels the deadline. The original hop routine still handles the actual teleport and combat-risk wait. Added saved Approach speed, Close-range speed and Target range sliders beside Travel speed.

## MOV intro, resumed startup and Gravity attack gates — 2026-12-04

- Replaced the old clip with Winter Soul copy.mov: all 265 source frames at 29fps, native 734×480 frames, 133 two-frame JPEG sheets and the soundtrack. White Skip remains; no loading captions. Winter's ScreenGui and blur stay hidden during preparation/playback and restore after completion/skip. Off, reduced motion, failure and minimize retain cleanup.
- Added saved-active-mode startup before profile restoration: choose the saved team once, wait for a live spawned character, then resume the selected bounty. Explicit hop payload team overrides older general profiles. Kit queues refresh their native profile and carry the current team; its initial team is installed before the original idle team helper runs.
- Reproduced and fixed Gravity's no-damage watchdog skipping a target while the local player was protected. Protection now pauses that watchdog, and only actual combat requests start it. Native live zones and temporary protection are recognized; search/status distinguishes exclusions. Protected targets do not occupy the Portal/streaming grace window.
- Auto PvP can run independently of a delayed Buso RPC, with one pending request per support action. V4 readiness checks no longer clear attacks while merely waiting on busy/stun. All-Off combat categories give a clear activation message.

40 Luau suites and all 97 production Lua files pass local checks. The full Loader test covers saved Kit and Gravity modes from a characterless team menu through selection, spawn and resumed combat. Live server acceptance remains to be checked in Roblox.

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

## Native V4, transient targets and boat workflow — 2026-12-05

- PvP adds **Auto V4**, watching native charge/transformation values and using ActivateRaceV4 with the supplied CommE fallback. Kit's two original V4 request blocks are restored byte-for-byte, including its two-second gate and desktop fallback. Original attack packets, movement/tween, retreat and hop spans remain protected.
- Kit retains a living target for up to ten seconds through missing character/root/TempSafeZone states, pauses attacks during that transient interval, then resumes on return. This is an explicit wrapper around its original hunt/scan functions. A missing root is not recorded as a kill. Confirmed deaths and normal validation still use the original behavior.
- Gravity adapts RJR's confirmed-current-engagement zone exception and friendly arena exclusion, plus its temporary-state grace. The exception requires the same target/own characters, local combat, and nearby target combat or observed health loss; merely seeing the combat HUD is insufficient. Disabled PvP and spawn protection remain exclusions. Native Gravity transport is unchanged.
- Dragon pose/target pickers hide independently of the active effect or chosen username. **Show pose picker** and **Dragon target** reopen the existing panels.
- PvP **Auto Dragon fury** selects living NPCs, equips Dragon, uses segmented tweens/close-range TP, optional NPC-only fruit aura requests, next-target selection and a no-damage watchdog. It does not edit fury values or count requests as damage. Real fury gain requires live validation.
- Fly switches its movers between the character and a piloted boat. Native boat buoyancy/steering movers are temporarily neutralized and restored on exit/Off/unload. The driver stays seated; leaving the driver seat resumes character flight.
- Visuals has four local category switches for fruit/melee/sword/gun models, including recognized back models. Parts/effects are hidden reversibly, Tools and welds remain intact, and the latest native visual values are restored.
- Reorganized sections are contiguous, isolated single-control sections merge into nearby groups, and NPC farming stays near the top of PvP.

### Boat run

Darling's supplied Downloads/message.txt was reviewed as a reference. The old hull-contact buttons are replaced by **Boat model**, **Boat route**, **Boat target**, **Start boat run**, **Stop boat run** and **Boat run status**. A live, event-driven status paragraph appears in PvP.

A run reaches the nearest loaded compatible dealer, requests the selected boat once, boards its driver seat, selects the most populated detected live safe zone (or your selected player), aligns free passenger seats under candidates and waits for observed seat attachment. Available seats can collect several confirmed passengers before one finite trip outside the zone. Completion counts observed player positions outside live zones, not CFrame requests. A sitting flag alone is not accepted as attachment. Stop/reset/unload cancel movement and restore owned boat collision/buoyancy modifiers. Existing piloted/owned boats can be reused. Purchases use the supplied native Dinghy/Miracle or team-specific Sloop/Brigade/GrandBrigade IDs. No purchase or route starts from merely loading saved settings.

The upstream Rayfield loader, extreme void coordinates, direct writes to another player's root and automatic bounty activation are excluded. Bounty stays manual for this stage, as requested. Passenger attachment and transport replication depend on the live game/executor; local fixtures cannot establish that they will succeed in Roblox.

Verification: 47 local Luau suites, 105 production Lua sources compiled, all source-preservation checks. New fixtures cover charge/retries/off, hidden-model restoration, boat/character flight and native buoyancy restoration, picker independence, NPC farming/cancellation, dealer/purchase/boarding, density selection, one/two passenger handshakes, observed exits, rejected sitting-only captures and cancelled delayed purchases. Kit's production-only transient tests complement its original normal-combat trace comparison. Gravity checks current-engagement zone entry/reset and friendly arena exclusion.

## Boat dealer travel and noclip — 2026-12-05

Starting a boat run no longer requires a nearby/loaded dealer or already-visible safe-zone players. It tweens to the nearest observed compatible dealer, or scouts a nearby known coastal/dock point when that NPC is streamed out. After arrival it requests bounded streaming, discovers the live NPC and makes the final approach to its actual position before buying. Missing NPCs cause another dock to be checked; purchase is not attempted against a guessed NPC position. All six supported sea place IDs are covered. Stop ignores late streaming results and restores the temporary travel hold/collisions.

Boat travel noclip now includes the driver seat, passenger seats, hull details, driver character and confirmed passengers. Only the active capture seat temporarily enables contact. Cached part lists and descendant-added listeners include newly loaded parts; a scoped physics callback reapplies the travel policy when native scripts reset collisions. Stop/reset/unload restore each original collision/touch value. Fly applies the corresponding boat/driver noclip while piloting and restores it on unseating or Off. The working purchase, seat confirmation and zone-exit sequence is preserved.

Reference for the exact Tiki and Sea 2 dock coordinates: https://github.com/black73634/BLACK-HUB/blob/main/README.md. Other coastal scouting points come from Winter's existing Teleport catalog and are loading hints, not assertions about exact dealer placement. No external script is executed.

Validation: 48 local Luau suites and all 105 production Lua files compile. `boat_dealer_travel.luau` covers unloaded dealers in all six sea place IDs, tween/stream/final NPC approach, one purchase and cancelled late streaming. Boat workflow and flight tests now check seats/riders, native collision resets, new parts and exact restoration (including originally noncollidable details). Actual game/executor replication remains subject to live testing.

## Gravity priority/pulse/return, PC persistence and boat groups — 2026-12-05

- Gravity's former 0.25-second V4 preference is replaced by an owned activation reservation. Full charge releases held skills before waiting for Busy to clear, cancels an unsent F preparation safely, and pauses attacks/tracking through transformation confirmation. Existing flights finish their native cleanup first. A request which remains unconfirmed for six seconds gets a two-second combat/retry window instead of creating permanent idle. Off, transformation, respawn and Stop release the hold. Kit's own V4/attack/tween sources are untouched by this revision.
- Gravity close pursuit now uses Darling's direct follow/release pulse at **0.3 seconds on, 0.3 seconds off**, replacing its prior orbit/stride tracker. Long-distance native F transport, targeting/protection checks and the water floor remain. V4, healing retreat and flights exclude pulse movement.
- Healing retreat now retains its fixed height goal instead of clearing it every aim reset. After recovery, a position at least 150 studs above the target requests the existing native Gravity TP even below the normal 600-stud long-distance threshold. F cooldown and flight exit still gate the return.
- PC preference hardening reads the actual JSON even if isfile reports false, tolerates makefolder errors, falls back to a flat per-user/game JSON file if nested writes fail, selects the newest valid profile by timestamp/revision, and saves bounty active/team changes immediately. Startup reads the same profile before selecting the saved team. Gravity hop queues now recognize queueonteleport and Fluxus aliases as Kit already did. This addresses reproduced API differences; no live Potassium session was controlled.
- PvP adds **Find and extract players**, which sets automatic target search without a username, and **Leviathan boat test**, which selects Beast Hunter and the same automatic route. An owned Beast Hunter is preferred over a different boat; if absent the selected boat is requested through BuyBoat and must actually appear before boarding. The experimental option does not bypass craft/unlock/ownership or server purchase checks.
- Boat selection/rechecks exclude PvP-disabled players. Multi-passenger capture preserves boat heading, slows subsequent pickup/transport, requires a stable seat/occupant relationship, and extends the exit by the separation between seats. A run completes only when every confirmed passenger is observed outside the zone; capacity remains the real number of available passenger seats. Passenger character changes, loss or PvP disabling stop movement with a report. Bounty activation remains manual.

Validation: **50 local Luau suites**, **105 production Lua files** compiled, unchanged protected Kit blocks and native Gravity protocol. `gravity_priority_return.luau` verifies input release while Busy, priority beyond 0.25 seconds, acknowledgement/retry, F cooldown on healed return and exact 0.3-second tracking phases. `pc_bounty_preferences.luau` reproduces stale presence checks, folder errors, nested-write failure, newer fallback profiles and both saved-team/active-mode resumes. Boat tests cover PvP exclusion, 120-stud seat separation, whole-group exit, experimental boat selection and existing cancellation/restoration. Live damage, passenger replication and PC executor behavior still require in-game testing.

## Dealer seating, Beast Hunter passengers and 700-stud exits — 2026-12-05

Dealer travel temporarily disables local Seated state and releases unrelated seats before moving. The original state is restored on Stop, and boat boarding enables seating before the native driver handshake. Safe-zone pickup keeps its existing movement and contact sequence. Passenger discovery now includes extra VehicleSeats (excluding the driver), temporarily enables a selected disabled seat and restores its original state afterward. Native attachment to a different free boat seat is recognized. A confirmed attachment no longer triggers repeated alignment during the stabilization wait. Failed later pickups try remaining eligible players before departure. PvP checks and confirmed-attachment requirements remain.

The exit point includes **700 studs beyond the safe-zone radius**, plus the separation between passenger seats. Completion requires every passenger's observed horizontal position to clear that margin. Deadline scales with the actual distance and loaded-boat speed.

Validation: 50 local Luau suites; 105 production Lua sources compile. Updated fixtures cover café seating before dealer travel, state restoration, Beast Hunter with a disabled extra VehicleSeat, two passengers, a failed second pickup followed by a successful third, and both passengers reaching the 700-stud margin. These are simulated checks; live passenger replication still needs in-game testing.

## Kit bounty + boat test and pickup collision fix — 2026-12-05

PvP → **Start Kit bounty + boat** runs a separate experimental coordinator. It uses the original Kit engine against eligible players outside safe-zone geometry first. After outside targets are exhausted, it prefers an owned/requested **Miracle**, falling back to **Dinghy** when Miracle cannot be prepared or has no usable passenger seat. The selected-player boat route takes only one PvP-enabled player per trip, 700 studs beyond the zone. It releases the driver seat and waits for native PvP/protection eligibility before resuming Kit, then repeats for the next eligible player. Ordinary boat runs remain transport-only. The duplicate **Find and extract players** button is removed; Start boat run, Stop, status and the Leviathan test remain.

The archived Kit core, movement and attack functions remain unchanged. A documented optional target-policy adapter can only narrow original validation, never admit a target rejected by it. A read-only boarding check reuses the core's level/bounty/team/range helpers while permitting transport from safe-zone geometry. The adapter is inactive outside the combined test; original normal-combat traces and packet comparisons still pass.

All boat parts, including the active pickup seat, now keep CanCollide=false while touch remains enabled for the selected seat. The policy runs before physics and restores original values on Stop. This removes a remaining physical wall blocker without direct writes to another player's root. Server ownership/replication can still reject movement; five seconds without observed movement stops the run with a report.

Combined-test safeguards: single movement owner; attacks stopped during boat travel; repeated PvP and protection checks; low-health/character-loss stop; bounded phase deadlines; three consecutive failed pickups stop; no overlapping purchases; bounded Miracle fallback; no automatic server hop during the experiment; settings, filters, collisions and connections restored on Stop/reset/unload. A cleanup error cannot skip the remaining restoration steps. The regular Kit engine's own retreat and combat logic remain in charge during hunting.

Validation: **51 local Luau suites**, **106 production Lua files** compiled and all six source-preservation checks. The new real-engine fixture covers outside-first attacks, geometry filtering, Miracle purchase rejection → Dinghy, owned Miracle reuse, single-passenger extraction, 700-stud arrival, native protection wait, original attack handoff, the next pickup, PvP disabling, Off, low health, character loss, injected cleanup failure and the consecutive-failure circuit breaker. Live game damage and passenger/network ownership still require in-game testing.

Boat water guard: an owned zero-velocity hold prevents gravity drift during pickup/transport. Alignment and pre-physics checks keep the driver and every participating seat at least four studs above the observed WaterBase-Plane (zero-height fallback). A driver falling 25 studs below that guard stops the run. Stop destroys the temporary hold and restores native boat forces. The group fixture injects a 100-stud downward correction and verifies the boat, driver and both passengers recover together, then checks hold cleanup.

## Kit tab integration and free boat default — 2026-12-05

Auto Bounty kit now runs the boat coordinator through its existing Auto bounty toggle, preserving the original attack engine. Bounty boat defaults to the free Dinghy; Miracle remains selectable and falls back to Dinghy if unavailable. Outside players are hunted before protected-zone transport. Exhaustion waits ten seconds without buying or wandering, then invokes the original Kit hop/queue/resume flow. A new eligible target cancels the wait. Boat availability is checked only at extraction, so absent/unloaded dealers cannot prevent normal Kit hunting or saved-mode startup. Explicit purchase denial is reported immediately rather than waiting for a spawn which cannot occur. Separate PvP boat controls provide only boat selection, player selection, Start, Stop and status, with no bounty or automatic population route; invalid/dead/PvP-disabled/out-of-zone selections are rejected before purchase.

Validation retains 51 Luau suites and 106 compiled Lua files. Added integrated exhaustion checks verify no purchases with no eligible player, no early hop, one hop request, and restored resume/hop settings at handoff. Full Loader saved-team/Kit combat and Kit↔Gravity ownership fixtures include the newly lazy-loaded boat dependencies and pass.

## Separate Winter Soul modes, respawn and full-path water protection — 2026-12-05

- Loader opens the shared Winter selector only when no remembered/explicit/resumed mode exists. PvP, Kit Bounty, Gravity Bounty, Fragments, HVH and Dungeons have separate editable entries and direct script URLs. Farm is Soon and disabled. HVH has only Home/Config/Themes, with no gameplay controls. Each mode filters its pages, lazily loads its features and saves to its own per-account/game profile. Config can stop the current runtime and reopen selection. The localhost preview mirrors this selector and mode switching.
- The linked ProjectSpooky Tiki source is archived. Eight complete functions (targeting, attack, protection, fight, maintenance, pot scan/attack and skills) match the integrated Fragments controller byte-for-byte. Winter's UI replaces its original interface.
- Kit pauses in Respawn/Recover instead of clearing the enabled toggle. It drops stale boat/character ownership, waits for a stable healthy character, reapplies native Haki/Ken/PvP support and chooses a fresh target. Explicit Off cancels the waiting state. Passive ownership is scoped to the coordinator, so attacks remain stopped during boat travel and V3/V4 keep their existing combat gates.
- A flat per-user Kit resume profile preserves active intent even while the original Kit engine is temporarily stopped for boat travel or respawn. Queued callbacks read the latest profile and honor Off. Both bounty adapters flush the current mode's general profile before preparing their hop snapshot. A snapshot can override the saved enabled flag without silently changing a live UI toggle.
- Boat protection now starts before boarding. Dealer/root destinations stay above the water plane; boarding keeps the character hold until the native driver handshake succeeds. Boat motion stays upright regardless of target tilt and computes water clearance from predicted rigid-transformed seat positions. Position/orientation holds and cached native-force suppression cover the entire run. Physics corrections raise the whole group. Broken driver replication recovers the local character above water and aborts that trip. Native force/collision/seat state and watchers restore on Stop.

Validation: **53 local Luau suites**, **122 production Lua files compiled**, **seven source-preservation checks**. New fixtures cover the first-run picker, disabled Soon choice, mobile card bounds, isolated page sets, empty HVH, persisted mode/theme/config and Config switching. Boat safety covers a submerged tilted craft before boarding, a tilted pickup target, native downward-force resets and deep rotated corrections. The real Kit/boat fixture covers new-character respawn, Haki/Ken requests, portable intent during transport, executable queued callbacks and Off cancellation. Full Loader Kit/Gravity saved-team/combat resume remains covered. Live game/network damage behavior is not established by local fixtures.
