# Gravity Bounty — by Darling

Run `Gravity-Bounty.lua`, then press Start. It can run independently of Winter Soul; Winter also embeds the same engine in Auto Bounty Gravity. The dashboard provides Pause, Skip, Hop, settings, first-target preference, bounty totals and request/transfer counts. Preferences save when filesystem APIs are available.

The hunt, scan, hop and nearby tween are now the actual Kitsune bounty core with its original attack workers disabled. Private session globals/config paths isolate the two modes. The confirmed-working native Gravity transport is unchanged: mastery 50, the tool InFlight BoolValue and unnamed Humanoid skill RemoteFunctions are required. Combat waits for confirmed flight exit and cooldown recovery. Sword, gun, melee and fruit skills rotate fairly; Gravity F is excluded from ordinary attacks. Aim uses the native Mouse table, tool position values and optional camera aim.

Target acquisition polls every 0.15s. Temporarily missing/protected targets are held for ten seconds, then remain eligible for normal rescanning without a manual-skip penalty or a false death mark. A defeated identity is excluded for this server, and an unavailable first preference does not hide other eligible targets. No-damage and busy-action watchdogs prevent indefinite combat stalls. Search movement tweens upward to at least 650 studs; hopping continues to ascend at 200 studs/s by default.

Auto hop defaults On with a 20-second scan timeout, zero empty-server delay and prompt hopping when all targets are exhausted. The shared Kitsune core checks native UI/browser pages, public API pages and Roblox matchmaking, waits for combat clearance, handles failures and acknowledgments and retries. Automatic reload requires queue/readfile/writefile; its intent is invalidated on Pause/cancellation. Default minimum bounty is 2.5M.

Bounty gain/loss follows the account counter and excludes team-change jumps. Requests and transfers do not establish confirmed hits or kills. Auto Ken defaults On and has a separate saved toggle. It uses the native observation helper only while farming and waits for Gravity flight exit. Auto V4 has a separate toggle: it requires full charge, avoids repeated activation while transformed, pauses during Gravity flight and stops with bounty. Native preparation equips Gravity before waiting up to two seconds for equip-created values/remotes.

Local validation: 27 controller scenarios, seven hop scenarios, native-protocol/mouse checks and a full standalone bundle fixture. Winter also tests embedded handoff, target deaths, logs, movement ownership and reset. Actual server joins, damage and executor-specific behavior require in-game testing.

Modular sources and the build script are in `gravity-source/`. Run `python3 standalone/gravity-source/build.py` from the repository checkout to rebuild.

Join team chooses Pirates or Marines. Start can select that team before a character or fruit Tool exists, then waits up to 20 seconds for spawn and Gravity. Pause cancels pending startup. Ken, team and other preferences are included in resume/config data.
