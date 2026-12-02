# Winter Soul — by Darling

A native Roblox interface inspired by Darling's supplied reference: a frosted gray shell, rounded navigation pills, a tall photo card, and a compact grid. The supplied photos and lower-right Home portrait are included as separate assets.

This is the interface foundation for a complete Blox Fruits script. It includes working UI state, callbacks, themes, notifications, a minimized snowflake launcher, Roblox avatar loading, and account stat bindings. The Monody migration includes 25 tabs and a lazy bridge to its game feature modules and supplied feature cores. Local callback and lifecycle tests pass; actual combat, physics, executor APIs, and asset permissions still require Roblox testing. See VALIDATION.md for the exact scope and exclusions.

## Try the local preview

Open **http://127.0.0.1:8768/** while the preview server is running. Use **Replay entrance** at the bottom-right to replay the animation without resetting your settings. Tabs support mouse-wheel scrolling, click-and-drag, touch swipes, and horizontal trackpad scrolling. Search also brings the selected tab into view.

To start the included preview yourself, install [Lune](https://lune-org.github.io/docs), then run from this folder:

```sh
python preview/serve.py --port 8768
```

Set `LUNE` to the executable path if it is not in `PATH`.

The preview uses `Monody.lua` and `MonodyCatalog.lua`; game actions are disabled in preview mode. It serializes the real Luau-created GUI through a headless Roblox mock, then displays that tree in HTML. It approximates animation, fonts, blur, clipping, and input; it is not Roblox's renderer. The localhost home values are fixtures. Actual Roblox stats come from the local player's `Data` and `leaderstats` values.

## Load from GitHub

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/wintersoul002x/justme/main/Loader.lua"))()
```

The loader pins runtime sources to one release, keeps source downloads in memory, and fetches feature modules on demand. Supplied PNGs are cached locally once per release. It requires HTTP access, `loadstring`, and local image/filesystem support. Alternatively, supply all three Roblox image asset IDs through `WinterSoulConfig.Images` to avoid the image filesystem requirement. `Run.lua` remains the local entrypoint.

## Fruits

**Fruit storage editor** and **Gacha simulator** run the two supplied original scripts. Their original storage, quantity controls, native gacha and fallback reveal logic are retained. A presentation adapter supplies matching rounded glass windows, responsive lists/cards, native fonts and theme colors; the original callbacks and algorithms stay intact. The added equip/eat props and custom replacement fruit browser are removed.

Activity logs are available in **Tiki Kaitun**, **Dungeons**, and **Auto Bounty**. Each panel keeps the latest 100 entries with timestamps and Copy/Clear controls. Bounty uses its original event log; Tiki/Dungeon report controller progress and errors without changing attack timing.

## Player List and appearance

Player List includes a searchable roster, a full-body avatar view, available health/level/bounty/team/race, fruit, sword, melee, gun and equipped-tool details. It reads information already replicated to the client; unavailable fields show **Not replicated**. Spectate and blacklist remain available. Dark, Light, Obsidian, Midnight, Rose, Frost and Latte palettes are selectable and saved in Themes.

## Run with local image support

Extract the folder as `WinterSoul` in your Lua runtime's filesystem workspace, including `assets/rain.png`, `room.png`, and `night.png`.

```lua
local window = loadstring(readfile("WinterSoul/Run.lua"))()
```

Local loading requires `readfile`, `loadstring`, and `getcustomasset` or `getsynasset`. Local loading reads the included files and artwork. The separate GitHub loader downloads pinned sources and caches images. PNGs remain separate files: the script does not decode a large embedded base64 payload on startup.

## Roblox Studio — UI library only

For the UI-only example, add `WinterSoul.lua` and `Demo.lua` as ModuleScripts, named `WinterSoul` and `WinterSoulDemo`, to ReplicatedStorage. Add a LocalScript to StarterPlayerScripts:

```lua
local storage = game:GetService("ReplicatedStorage")
local Soul = require(storage.WinterSoul)
local create = require(storage.WinterSoulDemo)

create(Soul, {
    Rain = "rbxassetid://YOUR_RAIN_PHOTO",
    Room = "rbxassetid://YOUR_ROOM_PHOTO",
    Night = "rbxassetid://YOUR_NIGHT_PHOTO",
})
```

Studio cannot load the local PNG paths as Roblox image assets. Upload the supplied photos through your own Roblox account and use their IDs. This package has not uploaded the photos anywhere. The profile avatar loads automatically for LocalPlayer.

The full Monody bridge uses local module loading and executor capabilities. The Studio example above demonstrates the native UI without those game features.

## Build your own tabs

```lua
local window = Soul:CreateWindow({
    Name = "Darling",
    Theme = "Dark", -- or "Light"
    Images = images,
    BackgroundBlur = 8, -- 0 disables background blur
})

window:CreateTab({
    Name = "Player",
    Content = function(Main) -- constructed once, on first opening
        Main:CreateSection({
            Name = "Your journey",
            Description = "A few comforts for the way ahead.",
        })

        local toggle = Main:CreateToggle({
            Name = "Player markers",
            CurrentValue = true,
            Flag = "PlayerMarkers",
            Callback = function(enabled)
                print(enabled)
            end,
        })

        Main:CreateSlider({
            Name = "Marker distance",
            Min = 100,
            Max = 5000,
            Increment = 100,
            CurrentValue = 1500,
            Suffix = "studs",
            Flag = "MarkerDistance",
            Callback = function(value)
                print(value)
            end,
        })

        Main:CreateButton({
            Name = "Save loadout",
            Description = "Keep this combination for later.",
            Icon = "bookmark",
            Callback = function()
                window:Notify("Saved.", "Your loadout is ready.")
            end,
        })
    end,
})
```

`CreateDropdown` accepts `Options`, `CurrentOption`, `Flag`, and `Callback`. `CreateInput` accepts `CurrentValue`, `PlaceholderText`, `Flag`, and `Callback`. `CreateParagraph` accepts `Name` and `Content`.

Toggle, slider, dropdown, and input handles support `Get()`, `Set(value, silent)`, and `SetVisible(boolean)`. Unchanged values do not invoke callbacks. Defaults do not invoke callbacks. Flags must be unique. A flag from a lazy tab exists after that tab's controls are constructed; initialize game state independently of whether its UI tab has opened.

Call `window:Batch(function() ... end)` when creating several controls directly to do one layout pass. The `Content` tab callback is already batched. Control pages use two columns when wide enough; set `Columns = 1` on a tab to keep one column.

`CreateDropdown` handles also support `SetOptions(values, currentValue, silent)`; long lists reuse at most seven option rows. `EnsurePage(name)` builds a tab without navigating to it.

Other methods: `SelectPage(name)`, `SetTheme("Dark" | "Light")`, `SetReducedMotion(boolean)`, `SetMinimized(boolean)`, `ReplayEntrance()`, `GetDiagnostics()`, and `Destroy()`. Right Control toggles the window on PC. The minimized launcher is the title's snowflake at the upper-left, below the Roblox inset, and can be dragged.

## Performance and platform limits

Tabs build once on demand, dropdown choices build on first expansion, and hidden pages do not receive layout passes or animated theme changes. Input uses four shared UserInputService subscriptions. Own-account stats use value-change events; the library does not scan the world or poll on a frame loop. Destroy/reload disconnects service and stat listeners, cancels delayed work and tweens, and removes its own BlurEffect.

The main window and small toast use CanvasGroup for fading. Individual pages use ordinary Frames to avoid a separate offscreen texture for every tab. The original photos, glass compositing, and game blur still consume GPU/memory. Disable `BackgroundBlur` and enable `ReducedMotion` when needed. Roblox device profiling is required before making FPS claims.

Settings save automatically to your local account/game profile after changes. Rerunning restores your last enabled toggles and settings once your character is ready. Config also retains manual Save and Load buttons. Only one Winter Soul window is active at a time.

## Credits

The native icon IDs come from [Footagesus/Icons](https://github.com/Footagesus/Icons), the Lucide icon pack used by [WindUI](https://github.com/Footagesus/WindUI). Browser equivalents come from [Lucide](https://github.com/lucide-icons/lucide). Their license notices are included in `assets`. Photos were supplied by Darling; no rights to redistribute those images are implied by the icon licenses.

## Included entrypoints

- `Run.lua`: launches Winter Soul with Monody's tabs and native feature bridge.
- `WinterSoul.lua`: reusable UI library.
- `Demo.lua`: separate UI-only API example.
- `Monody.lua` / `MonodyCatalog.lua`: migrated control layout.
- `MonodyRuntime.lua`, `Scope.lua`, `Capture.lua`, and `ModuleInfo.lua`: isolated feature loading, callback capture, and cleanup.
- `modules/` and `factories/`: local feature code. The original monolithic entrypoint is excluded.

Run the checks from this folder:

```sh
lune run tests/integration.luau
lune run tests/monody.luau
lune run tests/features.luau
lune run tests/navigation.luau
lune run tests/loader.luau
lune run tests/widgets.luau
lune run tests/feature_controls.luau
lune run tests/supplied.luau
lune run tests/automation.luau
lune run tests/responsive.luau
lune run tests/preferences.luau
lune run tests/soru_action.luau
lune run tests/desktop_tabs.luau
python tests/source_parity.py
```

Script Hub provides searchable shortcuts to the integrated scripts. See CHANGES.md for the full feature map, source preservation checks and live-validation limits. Promotional buttons and the old theme editor are replaced by the private project's simpler interface. HUD/keybind files use Winter Soul names rather than overwriting the old Monody profile.

## New controls

Op Stuff contains the supplied Dragon, Gravity and Pain features. Auto Bounty is Kitsune-only; its separate Kitsune sequence remains optional. Tiki Kaitun and Dungeon have dedicated tabs. Keybinds supports keyboard bindings and both shared floating control types. The interface has no language selector. The native flashstep action asks the game to execute R, including its own sounds and animation.

## Phone and quick controls update

Short landscape screens fit the complete desktop composition below Roblox controls. Narrow portrait screens retain vertical scrolling. Dragon pose opens a separate draggable pose list. Op Stuff exposes no cooldown, charge-duration, pose-speed or Kitsune interval control. Auto Bounty sits immediately after PvP. Text objects disable Roblox automatic translation. Soru first tries the native game handler or mobile button, with keyboard input as a fallback; live support depends on executor capabilities.

Dragon target uses a live player dropdown. Flashstep status reports the native input route and whether movement was observed; device-specific acceptance still needs in-game validation. Saved keybinds reconnect to their controls on launch.

On PC the tab strip supports native horizontal scrolling plus direct wheel/drag input. The menu button to its left opens All tabs, providing direct access to every page. Touch layout and navigation are unchanged.

## Streaming Mode, Shop and visual additions

Streaming Mode combines the supplied self-only/all-player identity covers, overhead hiding and optional Roblox player-list/chat hiding. Disable it to restore tracked settings. Privacy continuation after teleport runs a standalone masker, so it does not start a second full UI. Masking applies locally to UI that the runtime can access; check your actual recording view before relying on it.

ESP adds corner/full boxes, skeletons, minimal tags and overhead labels, plus team filters/head markers and separate NPC, boss, chest and dropped-fruit markers with range/count limits.

Visuals includes local fruit-skill and Dragon M1 previews, boat detection/size/paint/rainbow/reset, sky settings and world visuals. V4 controls and previews have been removed. Boat resets restore the captured size and appearance.

Shop exposes stat reset, race reroll, Cyborg/Ghoul requests and the native Dragon Wizard race request. No shop request runs automatically. The game still decides eligibility, cost and outcome. PvP includes the Project Spooky NPC Magnet at its original 250-stud range, offset and 0.15-second cadence. The subsequently cancelled boost script is excluded.


## Fruit previews, Pulse tracker and HUD

Visuals → Fruit skill previews offers Flame eruption, Flame burst, Ice burst, Light arrow and Magma hound. These are finite, local game-effect previews; they do not equip fruit, grant abilities or send attack requests. The existing Dragon M1 visual remains separate. A preview guard prevents repeated overlapping requests. Native particles finish their own short lifetime; temporary Magma anchors are removed after the preview, on respawn and on unload.

PvP starts with NPC Magnet, followed by Pulse tracker. Enabling Pulse tracker creates a draggable floating toggle. It follows and releases at the selected interval, defaulting to 0.4 seconds per phase. The Tracker pulse interval slider supports 0.05–2 seconds. The floating toggle remains available when off and when the main UI is minimized. It shares the original tracker's range, offset and velocity behavior, honors player blacklists, and hands off movement when the original tracker is activated. It does not issue attacks; actual hit acceptance depends on the game.

V4 visuals and controls have been removed; V4 automation is disabled in the supplied controllers.

HUD controls now call their module directly. Unlock Dragging minimizes the main window and opens the editor above the game; Save, Discard and Reset close editing and restore the window. Discard returns to the positions at the start of that edit. The GitHub loader retries failed/empty downloads up to three times and reports the failing source path. HUD still needs the game's skill or mobile controls to exist; equip a fruit or weapon before editing.


## Current controls and fixes

- Op Stuff → Gravity TP uses the supplied original continuous target/teleport loop. Its main and floating switches are persistent On/Off controls. Custom island/player modes and automatic one-trip shutdown are removed. The original missing PostTpLockDuration configuration entry is supplied as 0.08 seconds. Native game behavior still needs live validation.
- Script Hub contains the ten external launchers from the supplied Monody catalog. Buttons execute their launcher only when clicked; configuration never launches them automatically.
- Reset configuration disables active features and clears owned ESP effects/widgets. Feature initialization now applies UI values to runtime settings, so module defaults cannot overwrite saved choices. Configuration restores dependent dropdowns in order.
- Music includes an amplitude visualizer above the controls. Its bars use PlaybackLoudness at 30 Hz only while music is playing and the Music page is visible. Pause, Stop, minimizing, changing pages and unload stop its render connection. This is an amplitude display, not a frequency analyzer.
- Fruit preview sessions default to eight seconds, with duration and size controls plus Stop. Short native effects repeat at a bounded cadence; long native effects use their supported duration. Stop prevents further pulses and removes the owned Magma anchor; game-owned particles finish their native lifetimes.
- The supplied fruit windows remain hidden during construction and skin loading. Both use smaller phone bounds, a larger drag handle and compact short-screen controls. The main phone UI is slightly narrower and higher.

The available Sweet Exploit UI source contains no Soru button implementation. The native Soru dispatcher now recognizes the game's actual `handleAction` / `BoundActionSoru` route, retaining the game's movement, animation and sounds. Live executor compatibility still needs an in-game check.


## Gravity restart and compact controls

Gravity attempts now own their cancellation token and F-release callbacks. A previous stop cannot release a newer F hold; errors and stalled equip calls release the busy state so another attempt can run. Repeated On commands are idempotent, and automatic island completion synchronizes the switch and saved state. The supplied hold durations and teleport operations are unchanged. These lifecycle checks do not verify server acceptance or the game's live cooldown.

The main window is narrower, action/toggle cards are capped in width, switches are circular, and floating controls use 56-pixel circles with hover/touch labels. The FOV is one white circle with no halo, ticks or rainbow updates.

Fruit storage and gacha windows now render above the main window, use full-viewport coordinates, start near the top on phones, and expose a transparent full-header drag handle. Touch dragging follows only the finger that started the drag; changing orientation refits the panel.


## Current UI preferences and Ken behavior

Inside switches use the earlier sliding pill style. The current window size is unchanged. HUD offers Floating toggle size (44–96 pixels) and Floating toggle shape (Circle, Rounded or Square); both update existing/new floating controls and save with the profile. Floating toggles show ON/OFF labels. This styling affects outside controls only.

Subtle snowflakes sit behind the UI content. Themes → Snowflakes disables them. Reduced motion, minimizing and unloading stop the native snowfall tweens. There are at most twelve desktop or eight touch flakes, with no Lua frame loop or repeating timer. The separate title icon is available in `assets/snowflake-icon.png`.

Auto Bounty previously started its Ken helper during module load, even while bounty was off. Auto Ken now defaults off and its helper only runs during active bounty hunting. The Disable Ken button explicitly turns it off. Stopping automation leaves manually enabled Ken under your control; it no longer keeps re-enabling it.

The complete Gravity movement helpers, F sequence, target rotation, hopping and Heartbeat body match the supplied original after signal-ownership normalization. The preceding recovery/island-mode notes describe an earlier implementation and are superseded by this restoration.


## Current floating-control fixes

Sanguine and Super Jump floating actions stay available after tapping. Their main UI switches control visibility. Gravity's main Off switch removes its floating button; choosing a destination while Off does not spawn one. Enable Gravity again from Op Stuff to recreate it. Gravity reports a missing fruit or task error and can retry after an equip exception. Its supplied F order and hold durations are unchanged; stop cleanup now guards delayed releases against newer attempts. Reopening the window recenters it with a short animation, and visible snowfall pauses while minimized.


## Effects preference repair

Old profiles that were saved by Reset Configuration can contain Animations=Off, suppressing both snow and transitions. This release repairs that legacy state once. Reset now preserves Snowflakes and Animations; later explicit preference changes still save normally. Enabling Snowflakes also enables its required motion. Config shows the runtime build for update checks.

For Gravity, use Player mode for manual travel; its selected player may be protected from hunting. Automatic retains the original target filters. Gravity status shows local input phase/errors. Rejected F input stops the feature instead of performing a bare teleport. Native server acceptance still requires in-game verification.
