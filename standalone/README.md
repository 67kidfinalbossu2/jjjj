# Gravity Bounty — by Darling

Run `Gravity-Bounty.lua`, then press Start. It can run independently of Winter Soul; Winter also embeds the same engine in Auto Bounty Gravity. The dashboard provides Pause, Skip, Hop, settings, first-target preference, bounty totals and request/transfer counts. Preferences save when filesystem APIs are available.

The confirmed-working native Gravity transport is unchanged: mastery 50, the tool InFlight BoolValue and unnamed Humanoid skill RemoteFunctions are required. Combat waits for confirmed flight exit and cooldown recovery. Sword, gun, melee and fruit skills rotate fairly; Gravity F is excluded from ordinary attacks. Aim uses the native Mouse table, tool position values and optional camera aim.

Targets are scanned every 0.15s. A defeated identity is excluded for this server, and an unavailable first preference does not hide other eligible targets. No-damage and busy-action watchdogs prevent indefinite combat stalls. Search movement tweens upward to at least 650 studs; hopping continues to ascend at 200 studs/s by default.

Auto hop defaults On with a 20-second scan timeout, zero empty-server delay and prompt hopping when all targets are exhausted. The manager checks native UI/browser pages, public API pages and Roblox matchmaking, waits for combat clearance, handles failures and acknowledgments and retries. Automatic reload requires queue/readfile/writefile; its intent is invalidated on Pause/cancellation. Default minimum bounty is 2.5M.

Bounty gain/loss follows the account counter and excludes team-change jumps. Requests and transfers do not establish confirmed hits or kills. Auto Ken and V4 are not enabled.

Local validation: 27 controller scenarios, seven hop scenarios, native-protocol/mouse checks and a full standalone bundle fixture. Winter also tests embedded handoff, target deaths, logs, movement ownership and reset. Actual server joins, damage and executor-specific behavior require in-game testing.
