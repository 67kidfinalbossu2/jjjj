# RJR source review — 2026-12-04

Reference: https://raw.githubusercontent.com/realkismile/RJRHub/refs/heads/main/AutoBounty

Downloaded source SHA-256: `f541c0759eeab2f593966b7637cc7c6f629b1e79c58aea8e29340f7354f8bc80`.

The source is marked open source by its author. Winter credits RJRHub/realkismile for the native Gravity protocol and the Gravity-only tracker adaptation. No new dependency executes the full external script at runtime.

Adapted chase behavior: sampled target displacement (0.08s, reject jumps over 300 studs), 0.162 prediction, 10-stud orbit refreshed each 0.7s, 0.1s maximum movement delta, 10-stud pullback correction and V4/accessory speed floors. Winter uses a reusable CFrame cursor and an owned connection instead of RJR's invisible mover Part. It adds live-target, flight, retreat and water-floor guards. Kit's tracking remains in its existing source.

The Gravity F begin/exit arguments match our previously supplied protocol; that transport is unchanged. RJR also checks server risk immediately before hopping. Its V3 proximity fallback is deliberately excluded: Winter requires confirmed combat, per Darling's request. Upstream UI, executor hooks, perpetual workers and global settings were not imported.

## Hunt policy review — 2026-12-05

Current downloaded reference SHA-256: `f541c0759eeab2f593966b7637cc7c6f629b1e79c58aea8e29340f7354f8bc80`.

Gravity now also adapts RJR's current-engagement exception when crossing a safe-zone boundary: both character identities must remain unchanged, local combat must be active, and nearby target combat or observed health loss must confirm the engagement. A visible HUD alone does not acquire protected players. PvP-disabled players, spawn protection and bound friendly PvP arena sessions remain excluded. Target disappearance/TempSafeZone is a temporary state, not proof of death; the hunt retains it for a bounded grace period before scanning again.

The existing live safe-zone geometry remains authoritative; the upstream hardcoded sphere list is not imported. Kit has its own original target checks and a separate transient-state wrapper, rather than the RJR chase/attack code.

Darling subsequently requested replacing Gravity's RJR orbit/stride chase with the existing pulse tracker at 0.3 seconds. That replacement is now active; RJR-derived native F protocol and engagement/protection policies remain. Kit tracking is unchanged.
