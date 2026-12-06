# Farm and public event search review — 2026-12-06

The four supplied Downloads files were reviewed as references. Their full hubs are not bundled or executed. File sizes and SHA-256 digests are recorded in SOURCE-MAP.json.

| Source | Finding | Integration decision |
| --- | --- | --- |
| FarmAuroraX.lua | Combat/travel helpers and a large quest table. The active-option loop around lines 6045–6066 references `f[1]` without defining `f` in that loop. | Keep the existing Darling fruit burst as the reference for an NPC-only support helper; do not import the full dispatcher or its old level table. |
| DevxBananaCat.lua | Around lines 7000–7085, reads `GuideModule.Data.QuestData.Task`, `NPCList`, quest levels and positions. | Choose live quest data instead of guessing new level ranges or hardcoding cross-sea coordinates. |
| TeddyHub_desofuscado_1.lua | Around lines 7532 and 7780–7840, combines Quests/GuideModule, repeatable task counts, level requirements and live giver positions; filters one-time quests. | Use this data shape with type checks, supported team selection and separate active-quest handling. One NPC remaining is still a valid active quest. |
| QuantumOnyxPremium.lua | Includes public event feeds with an encoded job ID; lines 235–278 decode its alphabet/key format. Also contains legacy travel/quest logic. | Decode the public IDs locally and validate canonical UUIDs. Do not execute feed content or import its complete hub. |

## Farm hub scope

`FarmCatalog.lua` supplies 21 lazy Farm-mode pages and moves Tiki/Dungeons near the end. `modules/farm/hub.lua` adapts the supplied material lists, teacher/native requests, raid selection/summon, inventory/fruit commands and stat allocation. `modules/farm/farm_controller.lua` provides level/nearby/selected NPCs, materials, bosses, mastery finishers, raid-island clearing, sea NPCs and elite targets. Weapons are Melee, Sword, Blox Fruit or Gun. Travel speed and attack range are editable. It does not claim full multi-sea progression, unlock quests, raid entry or automatic sea changes.

Level quest selects the highest eligible repeatable task with a live giver position from Quests/GuideModule, avoids one-time Bartilo/Citizen and training tasks, approaches the giver, coalesces StartQuest requests and waits for the game's quest data. No old maximum level is assumed. NPC-name matching accepts level suffixes. Missing spawns wait; twelve seconds without damage skips that NPC for thirty seconds. Character death waits for a live character and resumes while enabled.

Travel uses bounded linear segments, a cached water-height floor and owned hold/noclip state. Stop restores original collisions and removes the hold. Quest and weapon requests still depend on the current game's native contracts and server acceptance. The hub has local fixtures, not a live farming certification. Quest Progress contains progress checks rather than complete unlock chains; raid summoning uses streamed native buttons, and sea farming requires a compatible loaded NPC rig.

## Combat support

`npc_aura.lua` is shared by Farm, Tiki and Dungeons. It only runs packet work when its owner is farming, rejects player characters, caps each nearby batch at four NPCs and uses the equipped weapon. Dungeons can also expose its current NPC target without changing its attack algorithm. Enabling gun/fruit support selects its engine weapon through the shared control. The engine owns equipping. Configuration restoration preserves saved weapon selections.

`gun_shoot.lua` follows the supplied GuitarShoot order: blank-name Humanoid RemoteFunctions (or all when none are blank), tool RemoteEvent, native ShootSoulGuitar BindableFunction, optional GuitarTap. Each RemoteFunction has at most one outstanding request. Other guns use the existing Tiki-shaped `RemoteFunctionShoot(position, head)` route when available. Normal activation is a fallback. This does not guarantee server-side damage or bypass acceptance.

Optional fruit support uses the shared `combat/fruit_m1.lua`: Dragon Fury's NPC-directed native click vector, ClickRemote/activation fallback and 0.15 RegisterAttack/RegisterHit shape, with boolean busy, native Busy/Stun and bounded cadence. The PvP fruit module uses the same helper and retains its original target scope. The original Kitsune and Gravity combat engines are unchanged by this support module.

## Event search

Hop Server supports fruit, pirate, factory, elites, mirage, kitsune, prehistoric, fourhours, legendarysword, fullmoon, nearfullmoon, doughking and darkbeard. All thirteen responses were fetched successfully for schema review; every encoded ID in those captured responses decoded to a valid UUID. A minimal real row is retained as a deterministic regression fixture.

The client filters age (10 minutes by default), known sea/place IDs, capacity, duplicate/current servers and optionally current sea. Requests have a 15-second cache, 5-second minimum interval, one outstanding request, a 2 MB response limit and 400-row processing cap. Cancellation invalidates late HTTP results. Roblox cannot cancel an already sent teleport through this search button.

Joining reuses Winter's config snapshot, movement pause, guarded teleport reload and failure restoration. The selected instance gets at most two attempts, with no silent random-server fallback. Public reports remain third-party observations; an event may end or a server may fill before arrival.

## Combined modes

Config allows one additional mode in the same window. The selected pair is remembered with its own profile; a new pair is seeded from the current settings. Newly introduced controls use their defaults. Starting a second movement automation stops the previous owner; compatible PvP utilities may remain available. This is not concurrent control of the same character by two movement loops.

## General hopping and disable reliability

General hopping tries up to five native-browser pages, then up to four paginated public pages when needed. It filters current/full/recent servers and configurable population limits, ranks balanced/quiet/busy destinations and retains recent destinations on disk for 30 minutes. Native and HTTP requests are coalesced and have bounded waits; cancelled generations discard late responses. General/newest-event joins try up to four candidates. A selected report still retries only that instance.

Discovery cleanup is separate from cancellation of the active teleport, so the normal feature-reset step cannot cancel its own join. Rejoin Cancel restores previous controls except the switch the user just turned Off. Kit's original hop implementation remains protected; the outer watchdog now respects its candidate budget and cancels when its Server hop preference is turned Off.
