# Winter Soul validation — 2026-12-06

## Current local checks

- 58 Luau suites pass. All 133 production Lua sources compile.
- `full_review.luau`: native Mouse aim with executor hook APIs absent, lock-only resolution, delayed setup idempotence, native-data preservation, camlock master/active separation, movement handoff, invalid activation preflight, callback rollback, Tiki V4 charge/retry/transformation/stop/restart and shared module restoration.
- `cinematic_intro.luau`: supplied 265-frame/29fps MOV timing and audio start, transparent preparation, white borderless Skip, seven-sheet cap, cached replay, natural completion, skip during playback/preparation, minimize, reduced motion, unload, malformed media pack and preparation timeout without late writes/objects.
- `mobile_overlays.luau` and `original_fruits.luau`: portrait/landscape bounds, smaller floating lists, close placement, independent touch dragging, compact fruit geometry, original callbacks and teardown.
- `gravity_restart.luau` (supersedes the former keyboard-sequence fixture): exact supplied native activation/exit payloads, replicated InFlight exit, ignored-stop retries, outstanding-call coalescing, four-second recovery, manual player/island destinations, late responses after Off, mastery/native-remote preflight, error rollback and cleanup.
- `gravity_bounty.luau`: adjacent tabs, lazy/no-second-GUI embedding, native transfer-to-combat, equip-created native values/remotes, Gravity-only predictive orbit tracking, disappearance/detachment/reappearance and grace expiration, separate logs, death exclusion, nearby reacquisition, invalid preflight, movement ownership, V4 charge/immediate request/coalescing/transformation/off, fresh hop payloads and UI/session restoration, and reset/unload.
- `esp_coverage.luau`: 12,000-stud torso fallback, offscreen markers, independent highlights, range/zero-unlimited, character replacement, unavailable counts, nearest world-marker cap and refilling freed slots.
- `soru_action.luau`, `ken_state.luau`, `new_features.luau` and `new_protocols.luau` now cover selected-target native Mouse aim, camera restoration, missing-target rejection, exactly-once Soru input release, active-only Anti Seat with original-state restoration, privacy state restoration and guarded continuation cancellation.
- The other suites cover integration, all lazy tabs/callback factories, feature controls, FOV/tracers/ESP, loader/retries/cache, widgets/keybinds, supplied algorithms, automation/logs, responsive navigation, preferences/reset/reload, Soru dispatch, player inspection, companion, shop/visual payloads, pulse tracking, HUD loading, Ken state and timed UI effects.

The separate Gravity source package also passes 27 controller scenarios, seven server-hop scenarios, its native protocol/mouse tests and full standalone bundle integration. Hop fixtures exercise browser pagination, native false/slow joins, public API and matchmaking fallbacks, combat waiting, rejection/retry and cancellation. No new live hop or damage claim is made.

- `gravity_startup.luau`: no-character/no-fruit team selection, saved Marines choice, delayed spawn, single outstanding team request, cancellable/timeout startup, native Ken activation, Gravity-flight gate, toggle/Stop and team-only selection without starting farming.

## Source preservation

- `bounty_shared_core.py` verifies the reviewed separate Gravity hunt core is embedded in both Gravity bundles, duplicate attack workers are gated off, and the original native Gravity transport appears unchanged in all three consumers. The included `standalone/gravity-source/build.py` reproduces those modules.


- `source_parity.py` checks nine sensitive supplied spans, including Kitsune/Pain packets, Dragon casts and Tiki attacks.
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

## Optional Kit boats, mode composition, Farm and Hop Server — 2026-12-06

Boat extraction is now opt-in; fresh Server hop defaults On. Kit's protected original movement/combat spans and default-off trace comparison still pass. The optional water guard corrects vertical height without cancelling/replacing the original tween. Boat upright/water holds refresh before physics, while expensive water lookup is cached. Failed captures get one retry then a 60-second player skip; exhaustion and unexpected errors keep the controller enabled. Empty hops remain bounded and retry after a failed acknowledgement.

`kit_boat.luau` now checks default boat/hop values, water recovery, two attempts per failed target, continued scanning, respawn/Haki/Ken, Off and exhausted hop. `mode_launcher.luau` checks removal of HVH, active Farm/Hop entries, automation HUD/Keybind filters, suppressed switch intros, fresh-execution intro, separate composite profiles and the native Hop UI result callback. `farm_support.luau` covers the supplied Guitar routing/coalescing, generic gun position/head arguments, live quest data, one remaining NPC, pending confirmation, team/one-time-quest handling, death/resume, group suffixes, damage watchdog, NPC-only fruit/gun support, busy gates, reset and Farm/Tiki movement handoff.

`event_servers.luau` checks a real encoded report, UTC conversion, malformed/stale/full/current/wrong-sea rejection, response caching, one outstanding request, cancellation generations, reset and selection. `rejoin.luau` additionally validates event destinations before pausing, two selected-instance attempts, saved wanted controls and failure rollback. Captured responses from all thirteen supplied endpoints were checked: every public job ID decoded successfully. Native preview snapshots render the new modes at 390×844.

Validation: **55 local Luau suites**, **128 production Lua files compiled**, **seven source-preservation checks**. Live game damage, remote acceptance, NPC quest metadata, executor behavior and boat/network ownership still need in-game testing.

## Farm hub, native fruit targeting and general hop follow-up — 2026-12-06

`fruit_npc.luau` rejects the former character-facing vector: its NPC fixture takes damage only when the directed native click points at the target. It covers the real PvP fruit module, Fury-shaped registration, ClickRemote fallback, numeric-zero Busy, Busy/Stun suppression and Off. This is a contract fixture, not proof of live server damage.

`farm_hub.luau` builds all 21 Farm pages, verifies late Tiki/Dungeons, repeated main/floating On-Off, automatic weapon selection, actual material/boss selection, HP-based mastery finishing, inactive-raid exclusion, one summon after travel, physical storage, exact native raid/style/stat packets, disabled workers and legacy single-tab profile migration. `server_hop_general.luau` covers native/public discovery, cursor pagination, population/recent/current/full filters, cancellation, late responses and the real bridge's pause/reset/teleport path with wanted settings preserved. `rejoin.luau` adds alternate destination rejection and excluded-control cancellation. Kit boat tests now cover low solid-ground preservation and cancelling queued automatic hopping.

Validation: **58 Luau suites**, **133 compiled production Lua sources**, **seven source checks**. Native mobile Farm rendering at 390×844 and in-app navigation to Materials were checked. Live server correction, event persistence, enemy immunity and remote acceptance remain outside these local checks.
