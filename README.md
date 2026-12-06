# Winter Soul — by Darling

A native Roblox interface and modular Blox Fruits project. The repository is [67kidfinalbossu2/jjjj](https://github.com/67kidfinalbossu2/jjjj).

## Choose a Winter Soul mode

The first run opens the Winter Soul selector. It remembers the selected mode for your account and game; later runs open it directly. Use **Config → Change Winter Soul mode** to return to selection. Each mode has its own saved settings and uses Winter's existing UI. Only its features load. Legacy preferences are imported without overwriting the old profile.

| Mode | Editable mode entry | Direct script entry |
| --- | --- | --- |
| Winter Soul (PvP) | `modes/pvp.lua` | `entries/pvp.lua` |
| Winter Soul (Kit Bounty) | `modes/kit.lua` | `entries/kit.lua` |
| Winter Soul (Gravity Bounty) | `modes/gravity.lua` | `entries/gravity.lua` |
| Winter Soul (Fragments) | `modes/fragments.lua` | `entries/fragments.lua` |
| Winter Soul (Dungeons) | `modes/dungeons.lua` | `entries/dungeons.lua` |
| Winter Soul (Farm) | `modes/farm.lua` | `entries/farm.lua` |
| Winter Soul (Hop Server) | `modes/hop.lua` | `entries/hop.lua` |

HVH has been removed. Farm has 21 lazy pages: Level Farm, Combat, Materials, Bosses, Mastery, Raids, Sea Events, Fruit Tools, Fighting Styles, Stats, Quest Progress, Inventory and Activity, plus Home, Teleport, Hop Server, FFlags, Tiki, Dungeons, Config and Themes. Tiki and Dungeons are near the end. Hop Server searches the thirteen supplied public event feeds. PvP retains the full combat/utilities UI. Dedicated bounties have no HUD or Keybinds; Fragments and Dungeons have no HUD.

**Config → Second mode → Apply second mode** combines two modes in one window and remembers both. Each pair has its own profile, seeded from the current settings on first use. Newly added controls start with their defaults; existing pair profiles restore their saved values. Only one movement automation runs at a time: starting Farm, Tiki, Dungeon or a bounty hands movement over. PvP utilities can remain available beside an automation. Pick None to remove the second mode. Direct entries and `WinterSoulConfig.Mode` open a single explicit mode. The startup cinematic runs once per Loader execution, rather than on every mode switch.

Fragments adapts the supplied [Tiki Kaitun source](https://raw.githubusercontent.com/ProjectSpooky/67kaitunbydarling/main/tiki_kaitun.lua.txt) to Winter controls. Eight farming/attack/protection/maintenance functions are compared byte-for-byte with the archived reference by `tests/fragments_reference.py`. The source's external interface is not opened.

Kit bounty keeps its toggle enabled through death, waits for a healthy spawned character and resumes with Haki/Ken. Low-health boat travel pauses for recovery. Kit and Gravity each preserve their enabled state/settings for their selected mode; they remain exclusive movement owners. Automatic reload requires the executor's teleport-queue/file capabilities.

## Launch

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua"))()
```

Loader.lua pins the production modules and assets to one release. Config → Build shows that runtime revision. Its downloads are cached within the run and retried on transient failure. Feature modules load only when used. The supplied Winter Soul copy.mov is the default entrance (9.14s, 265 frames at 29fps, native 734×480 resolution and soundtrack). Winter controls appear after completion or Skip. Set `WinterSoulConfig.CinematicIntro = false` before loading to use the snowflake entrance instead.

For a local installation, extract the ZIP so the files are under `WinterSoul/` in the executor workspace, then run:

```lua
loadstring(readfile("WinterSoul/Run.lua"))()
```

The executor needs `loadstring`, HTTP support for remote loading, and compatible local-image APIs or supplied Roblox image IDs. Native game functions and aim/input capabilities vary by executor. Unsupported activation paths report an error and roll back their switch rather than pretending to be active.

## Current behavior

- 23 pages in PvP and 21 in Farm, with dedicated smaller mode layouts, English text, account avatar/stats, horizontal tab scrolling, saved settings, 15 themes and touch dragging. Config includes UI width/height, automatic size reset and Close Winter Soul.
- The supplied 9.14-second clip retains its full-resolution frames and soundtrack. Its loading caption and progress bar are removed. Skip is white and transparent with a 44px touch target. Preparation stays transparent; at most seven sheet labels are kept alive. Skip, replay, minimize, reduced motion, unload and bounded preparation failure clean up owned work.
- Shared inside switches use a compact 52×28 track with a 64×44 hit area. Floating actions and persistent On/Off controls have separate behavior. A failed synchronous callback restores the previous value.
- Mobile pose/player lists use a smaller floating panel. Fruit storage and gacha have compact header/content layouts and independent touch dragging; their original quantity, replication and gacha logic is preserved.
- Dragon poses retain the original shapes and expose Size (10–500) and Spin speed (0–5) both in Op Stuff and in the compact pose panel. Fruit windows are 320px wide on desktop and at most 288px on phones. Remember fake fruits restores visual quantity overrides and the last open panels after the intro; turn it Off to prevent automatic restoration. This needs executor readfile/writefile support and does not change real inventory.
- Soru, PvP and ESP controls are grouped by purpose. Silent Aim Lock, its widget and Saishi Sword are removed from the interface. Kit retains its original attack/tween blocks; its original V4 request path is restored, with a bounded Portal/streaming recovery wrapper around hunt/scan.
- Developers provides explicit launch buttons for the supplied Copy UI Tool, Dex, Cobalt and Infinite Yield. External tools manage their own interfaces and lifecycle; they never auto-launch from saved profiles.
- PvP → Boat contact provides Boat model, Boat route, Boat target and Start/Stop boat run. Start tweens to a compatible dealer, scouting/streaming a known dock area first when the NPC is not loaded, then requests a boat once, boards the driver seat, chooses the most populated detected safe zone (or your selected player), waits for passenger-seat confirmation, fills available seats, then transports confirmed passengers outside that zone. Boat run reports only observed zone exits and never starts bounty automatically. Dock/purchase/seat replication still needs live testing.
- Silent aim can use the game's Mouse module without requiring executor metatable APIs. It preserves native Mouse values when disabled, installs that adapter once, and restores shared module state on unload. Camlock's master switch and its target-acquisition widget are separate.
- Gravity now follows the subsequently supplied RJR native activation/exit protocol: it reads `tool.InFlight`, sends the target CFrame through the native skill remote, retries ignored early exit requests, and uses a four-second recovery interval. Player/island travel, persistent On/Off and status reporting remain available. Starting a tracker and starting movement automation hand off ownership instead of moving the character simultaneously.
- **Auto Bounty kit** retains the supplied Kitsune attack/one-shot core. **Auto Bounty Gravity**, immediately beside it, embeds the standalone native Gravity engine with separate controls, status and logs. The two modes hand off movement ownership. Invalid activation preserves the current working mode.
- Gravity Bounty keeps its reviewed adapted hunt/scan/hop core separate from original Kit; Gravity alone uses its RJR-derived predictive orbit tracker; the duplicated Kitsune attack workers are disabled. Gravity owns long-distance teleporting and skill rotation. Temporary target absence gets a ten-second grace, followed by normal rescanning without a defeat mark or 60-second skip. Deaths move the hunt to the next eligible player; an unsent automatic hop can be cancelled by a new target. Automatic reload requires queue and filesystem support; Pause invalidates the queued resume intent.
- Player ESP defaults to 30,000 studs and supports offscreen markers, partial-rig roots, character replacement and independent highlights. Zero range means unlimited client-visible range. World markers prioritize the nearest indexed objects within the cap. Coverage reports characters unavailable to the client. Duplicate label styles and the map-wide X-Ray control are removed.
- Soru button aim supplies the selected target to the native Mouse adapter and input/camera paths before dispatch. Anti Seat applies only while bounty farming runs. Gravity startup selects the saved Pirates/Marines team before waiting for character/backpack readiness, then equips the fruit before checking native values/remotes. Startup can be cancelled and times out after 20 seconds. Gravity Auto Ken defaults On and uses the native observation helper only during farming, outside Gravity flight. Both bounty tabs expose separate Auto V4 preferences and readiness status; activation requires full charge, stops when transformed/off and waits for Gravity flight exit. Streamer Off restores owned covers, overheads and CoreGui state and cancels the new teleport continuation; Streaming Mode also has a Restore original UI action.
- Tiki Kaitun starts its Auto V4 helper while farming, waits for full charge, avoids repeated requests while transformed and stops its worker with farming. Tiki Auto V4 can be disabled separately.
- Dragon pose, selected-player targeting, straight/stealth behavior, M1/Z and Z hold duration are available. The supplied skill casting spans are preserved.

Settings save automatically when the environment supports files. Reset stops features while keeping appearance preferences. Legacy profiles affected by the old Animations reset bug are repaired once; subsequent explicit appearance choices remain saved.

## Using the UI library

```lua
local Soul = loadstring(readfile("WinterSoul/WinterSoul.lua"))()
local Window = Soul:CreateWindow({Name = "Darling"})
local Main = Window:CreateTab({Name = "Main"})

Main:CreateToggle({
    Name = "Example",
    CurrentValue = false,
    Flag = "Main/Example",
    Callback = function(enabled)
        print(enabled)
    end,
})

Main:CreateButton({
    Name = "Run action",
    Callback = function()
        print("Pressed")
    end,
})
```

Sliders accept `Min`, `Max`, `CurrentValue`, `Increment`, `Flag` and `Callback`. Dropdowns accept `Options` and `CurrentOption`. Call `Window:EnableAutoConfig()` after building/registering your controls, and `Window:Destroy()` to release owned resources.

## Preview and validation

The optional browser preview renders a mocked native instance tree for layout review. It does not run Blox Fruits or reproduce the supplied ViewportFrame cinematic's 3D rendering. With Python and [Lune](https://lune-org.github.io/docs) installed:

```sh
python preview/serve.py --port 8768
```

Open http://127.0.0.1:8768/. The loader and local entry use the original snowflake entrance by default. The optional anime cinematic is still available.

See [AUDIT.md](AUDIT.md) and [VALIDATION.md](VALIDATION.md) for findings, checks and limits. Local tests verify callbacks, scheduling, numerical state, payloads and cleanup. They do not verify server acceptance, live game cooldown behavior, every third-party script, native asset/audio permissions, or device FPS.

## Separate scripts

- [Gravity Bounty](standalone/Gravity-Bounty.lua): an independent dashboard and Gravity-to-combat controller. It does not replace the existing Kitsune bounty module.
- [Dragon Anchor experiment](experiments/Dragon-Anchor-Rayfield.lua): Rayfield target picker, persistent Eastern head/bone and camera anchoring, M1/Z controls and camera restoration. The Rayfield dependency uses the [official loader](https://docs.sirius.menu/rayfield).

Both have local mock validation and require an in-game acceptance test. Server responses, live animations and current game validation are not established by those mocks.

## Rebuilding the Gravity bundle

Run `python3 standalone/gravity-source/build.py` from this checkout. It rebuilds both the standalone and Winter Gravity modules from the included Luau sources, its isolated Gravity hunt core and Scope. `python3 tests/bounty_shared_core.py` verifies that the generated versions include that isolated core and the unchanged native Gravity transport.

Config → **Startup animation** enables or disables the entrance independently of ordinary UI motion. The choice is saved per account/game and read before playback or media-pack download, including before spawning.

### Current reliability update

Gravity alone uses Darling's direct follow/release tracker at a 0.3-second interval. Kit tracking and attack sequences are unchanged. Both bounty modes expose Auto V3, gated by confirmed combat rather than nearby players. Gravity V4 reacts to charge changes, waits for flight/action release and coalesces transformation requests. Kit uses the supplied original two-second/native-event/desktop-fallback V4 path, with owned charge watchers.

Hop snapshots refresh at the actual hop and restore Gravity settings, team, categories and session counters before enabling. Rejoin pauses owned automation, coalesces requests, attempts one fallback and restores the previous switches if it fails. The intro waits for a living, spawned character and completed team selection. HUD → Restore game HUD recovers the native HUD; overlapping optional cinematics now share restoration ownership.

See [RJR integration notes](RJR-REVIEW.md) for source attribution and the adaptation boundaries. Live server acceptance still needs testing in Roblox.

### Original Kitsune core

Kit is rebuilt directly from Darling's supplied `Sweet-Bounty-fixed.lua` using `python3 standalone/kit-source/build.py`. Its target eligibility/range checks, original scan intervals, tween, normal M1/melee, optional one-shot, retreat and server-hop algorithms are preserved. Winter displays the original engine's loaded settings instead of replacing them with UI defaults. Explicit edits and saved Winter preferences still apply.

`python3 tests/kit_original_parity.py` verifies the archived original digest, deterministic build and seven complete algorithm spans. `tests/kit_original.luau` compares production against the supplied core under the same normal target/death/retreat/restart timeline, including every fruit/melee packet. Additional production-only cases verify temporary disappearance and TempSafeZone recovery. The two original V4 request blocks are also compared byte-for-byte.

Kit uses a **0.25-second melee interval**. After a confirmed target death it searches for **10 seconds** before requesting the original server hop, when automatic hopping is enabled. A new eligible target cancels that wait. Kit's **Travel speed**, **Approach speed**, **Close-range speed** and **Target range** controls update the original engine immediately and are saved.

### Latest startup and Gravity fixes

The current intro is Darling's **Winter Soul copy.mov**, including its Winter Soul / by Darling branding and soundtrack. Winter's ScreenGui remains disabled throughout preparation and playback; completion or Skip reveals it. Config → Startup animation still disables it persistently.

Saved active bounty profiles now choose the saved Pirates/Marines team before applying character-dependent controls and resume hunting after spawn. Rejoin and hop continuations use the same startup path where the executor supports teleport queues. Starting a fresh Roblox process still requires the executor to launch the loader.

Gravity pauses its no-damage watchdog while local protection blocks attacks and resumes when that protection clears. Native live safe-zone geometry is checked for targets. Search status distinguishes safe zones, PvP disabled, spawn protection, allies and filter exclusions; all-Off attack categories explain the setup issue. Auto PvP is independent of a delayed Buso response. Kit's original hunt/attack bodies remain preserved.

## Current PvP and visual controls

- **Auto V4** in PvP watches real charge/transformation values and uses the native activation event (CommE fallback). It does not create charge.
- **Auto Dragon fury** requires Dragon, farms living NPCs from workspace.Enemies, equips the fruit, uses segmented tweens and close-range TP, optionally sends NPC-only fruit-aura requests, changes targets after death and skips non-damaging NPCs. Fury gain and damage are server-authoritative. Stop/reset/unload release movement and collision changes.
- **Fly** moves a piloted boat when you enter its driver seat and returns to character flight when you leave. Conflicting native buoyancy/movers are restored afterward. Passenger-seat flight is not supported.
- Visuals includes **Hide fruit/melee/sword/gun model**. These hide recognized local Tool/back models and effects without deleting equipment or changing combat data. Off restores the latest observed visual state.
- Dragon pose and target pickers can be closed independently of the running effect or selected username. **Show pose picker** reopens pose selection; **Dragon target** reopens the live player list.

Boat noclip runs automatically during boat travel, including seats and seated character parts. Only the active capture seat enables contact for boarding. It also applies while flying a piloted boat; Stop/Off restores the original settings.

Gravity V4 now reserves attacks/tracking until transformation confirmation, with a bounded retry window if the game does not confirm. After healing, it uses native F to return when at least 150 studs above the target; cooldown/flight gates remain.

Bounty active state and team changes save immediately. If PC nested file writes fail, Winter uses `WinterSoul-config-<UserId>-<GameId>.json` and restores the newer valid profile automatically. Files are local to the executor/device; this is not cross-device synchronization.

Kit's **Use boat for safe-zone targets** switch is Off by default. **Server hop** is On by default and remains editable. Outside targets use the original Kit combat/tween; optional boat extraction uses Dinghy by default, with a selectable Miracle and Dinghy fallback. A failed pickup gets one retry, then that player is skipped for 60 seconds while scanning continues. Empty scans remain enabled; with hopping enabled, ten seconds of exhaustion requests the original Kit hop. Character and transport water guards preserve horizontal travel while correcting unsafe height. This reduces the observed failure modes; it does not establish live network reliability.

Farm offers live level quests, nearby/selected NPCs, fifteen material groups, observed/quest-indexed bosses, health-based mastery finishers, raid-island clearing, sea NPCs and elite hunters. Its pages also provide native raid-chip/summon, fruit-stock/Beli purchase/physical storage, fighting-style purchase/equip, stat allocation, quest-progress and inventory actions. Quest selection reads the game's current Quests/GuideModule instead of an old level ceiling. Fragments and Dungeons retain their supplied engines and gain equipped-gun/fruit support switches. Enabling gun or fruit support selects that weapon through the original engine's control; saved weapon choices are preserved during config restoration. The actual equipment remains owned by the engine. The supplied Guitar M1 route is available for gun farming. See [FARM-REVIEW.md](FARM-REVIEW.md) for source decisions and limits.

Hop Server lets you refresh reports, select a validated result, or join the newest matching report. Public reports can be stale or inaccurate even after filtering. The client validates decoded server IDs, age, supported place IDs, capacity and current sea; requests are cached and coalesced. General hop discovers native servers, falls back to paginated public servers, filters population and avoids recent destinations. Joins reuse the pause/save/queue/restore lifecycle; a selected report is retried twice, while newest-report/general searches can advance through up to four validated destinations. Cancel is also available in Config. Search cancellation discards pending HTTP results, rather than cancelling a teleport already sent to Roblox.

## Kit tab integration and free boat default — 2026-12-05

Auto Bounty kit now runs the boat coordinator through its existing Auto bounty toggle, preserving the original attack engine. Bounty boat defaults to the free Dinghy; Miracle remains selectable and falls back to Dinghy if unavailable. Outside players are hunted before protected-zone transport. Exhaustion waits ten seconds without buying or wandering, then invokes the original Kit hop/queue/resume flow. A new eligible target cancels the wait. Boat availability is checked only at extraction, so absent/unloaded dealers cannot prevent normal Kit hunting or saved-mode startup. Explicit purchase denial is reported immediately rather than waiting for a spawn which cannot occur. Separate PvP boat controls provide only boat selection, player selection, Start, Stop and status, with no bounty or automatic population route; invalid/dead/PvP-disabled/out-of-zone selections are rejected before purchase.

Validation retains 51 Luau suites and 106 compiled Lua files. Added integrated exhaustion checks verify no purchases with no eligible player, no early hop, one hop request, and restored resume/hop settings at handoff. Full Loader saved-team/Kit combat and Kit↔Gravity ownership fixtures include the newly lazy-loaded boat dependencies and pass.

## Fruit M1, Farm hub and travel correction — 2026-12-06

Fruit fast attack now shares Dragon Fury's native NPC-directed click vector, ClickRemote fallback and 0.15 registration shape. It checks native busy/stun values and reports missing targets rather than claiming every burst is active. Both the PvP fruit module and Farm support use it. Starting Farm no longer stops its own switch during a movement handoff; main and floating On/Off controls are covered by repeated-toggle fixtures. Off can cancel a pending shared server change without restoring the switch being disabled.

Kit's water guard no longer clamps ordinary low solid-ground routes or all movement below its recovery height. It probes only unsafe water crossings, with a cached ground check; original Kit tween calculation and default-off trace remain protected. Its hop watchdog allows the original candidate-attempt budget, and turning automatic hop Off cancels a queued hop while bounty continues. Actual server correction still needs an in-game comparison.

Farm is a multi-page hub, not an automatic completion of every unlock in the old hubs. Quest Progress exposes native progress checks; Sea Events farms supported streamed NPC models and detects known events. Quest unlock chains, unavailable bosses, special enemies without a compatible Humanoid/M1 path, teacher prerequisites and raid entry remain enforced by the game. No live damage or full multi-sea progression guarantee is made.
