# Gravity Bounty — by Darling

Run `Gravity-Bounty.lua` as one script, then press **Start**. It is independent of Winter Soul. The dashboard includes Pause, Skip target, Hop server, settings, a target picker, earned/lost bounty, transfers and attack-request counts. Settings are English and save to `Darling-Gravity-Bounty.json` when filesystem APIs are available.

Gravity uses the native activation/exit protocol from the RJR source supplied in this task. It requires the Gravity tool's `InFlight` BoolValue, mastery 50, and the native unnamed Humanoid skill RemoteFunctions. It sends the destination through that protocol and waits for flight exit before combat. One pending request per remote prevents accumulating retries on a slow response. Switched-off sessions only clean up an already-started flight. Long transfers use Gravity; nearby movement uses bounded linear interpolation at the configured speed.

Combat rotates the available sword, gun, melee and fruit tools, checks native skill cooldowns, excludes fruit F from attack rotation and falls back to ordinary tool activation where available. Aim uses the native Mouse module, tool position values and optional camera aim. Auto Buso and PvP enabling run only while started, outside a Gravity transfer. Auto Ken and V4 are not enabled by this script.

The default minimum bounty is 2.5M; lower it in Settings if needed. Auto hop is optional and initially off. It does not queue itself across server changes. Bounty gain/loss comes from the native account counter; team changes do not count as losses. Request counts are not confirmed hits or kills.

Validation: 22 controller scenarios and a full bundled mock run cover input/equipment ownership, flight exit, cooldown/retry, late replies after Pause, target/character changes, failures, retreat, native payloads, UI bounds, stats and cleanup. The game server, executor capabilities, actual damage and in-game visuals still need live testing. If a native requirement is unavailable, read the dashboard status; this build does not invent a fallback teleport packet.

The source modules are included under `src/`. The runnable file bundles them and needs no external UI library or project-module downloads.
