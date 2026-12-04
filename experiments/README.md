# Dragon Anchor experiment — by Darling

Run `Dragon-Anchor-Rayfield.lua`, select a player and enable **Keep head and camera at target**. Then test M1 or Z. **Stop and restore camera** disables the anchor; **Unload experiment** closes it. Head height and camera distance are adjustable.

This separate experiment retains the supplied Dragon cast core and replaces its post-cast reset with a persistent target anchor. It adjusts the local Eastern Dragon bone outputs, keeps the trail/aim overrides active and places a scriptable camera beside the enemy. Disable, target loss, respawn and unload release the anchor and restore the saved camera state. Its private hook state is separate from Winter Soul's Dragon state.

Rayfield loads from the [official Sirius endpoint](https://docs.sirius.menu/rayfield). Eastern Dragon mover support and executor hook/native-handler capabilities are required for the corresponding head/cast paths. Western Dragon is not validated. This is an experiment, not proof that remote damage or server head position remains at the target.

The script compiles, and a mock test verifies persistence after M1, native-mover delegation when disabled, camera restoration, target death, re-execution without stacking its trail hook, and teardown. Live Roblox behavior still needs testing.
