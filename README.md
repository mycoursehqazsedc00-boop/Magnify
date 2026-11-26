# Magnify (Patched for WoW 1.12 / Turtle WoW)

> World map mousewheel zoom, drag panning, inverse-scaled pins, and coordinate display for Vanilla WoW 1.12 / Turtle WoW.

## Client Mods Used
No external client DLL mods are required. Magnify runs purely on stock Vanilla WoW 1.12 / Turtle WoW Lua 5.0.

## Features
- **Mousewheel Zoom & Drag Panning:** Zoom in/out around the cursor with the mousewheel (`Shift + Scroll` for 2x zoom speed) and drag to pan across any zone, continent, or instance map.
- **Middle-Click Center & Quick Reset:** Middle-Click on a zoomed map to center on the player arrow (Middle-Click again when centered, or `Alt + Middle-Click` anytime, to reset zoom).
- **Zoom Level Indicator:** Displays the current zoom level (`Zoom: 1.6x`) at the bottom of the map while zoomed in; click it to reset zoom immediately.
- **Inverse-Scaled Player & Group Pins:** Keeps the custom rotating player arrow as well as party (`WorldMapParty1..4`), raid (`WorldMapRaid1..40`), and corpse pins crisp and readable at any zoom level.
- **Smart Zone-Change Reset:** Automatically resets zoom when switching continents or zones (including via top dropdown menus) without resetting on Shift/Ctrl/Alt clicks on the same map.
- **Optimized Map Coordinates:** Displays cursor and player coordinates (`Cursor: X / Y`, `Player: X / Y`) with zero CPU usage while the World Map is closed, and can be toggled off if you prefer another addon's coordinates.
- **Addon Compatibility:** Layout compatibility for `pfUI`, `pfQuest`, `ShaguTweaks` / `ShaguTweaks-extras`, `Cartographer`, and `LevelRange-Turtle`.

## What Was Added / Improved
- **Fixed:** Critical `OnUpdate` frame leak in `compat.lua` where `ReplaceCoordinates()` created a new unthrottled anonymous frame on every `PLAYER_ENTERING_WORLD` (twice per load) and on every minimize/maximize. Replaced with a single throttled (`0.05s`) updater parented to `WorldMapFrame` (0 CPU when closed).
- **Fixed:** Broken drag panning on continent/world maps, remote zones, and inside dungeons/raids (`WorldMapFrameScrollFrame_OnPan` was trapped inside the `GetPlayerMapPosition ~= 0,0` branch).
- **Fixed:** Potential per-frame `nil` crash when `WorldMapPlayerModel` is missing, plus `nil` guards for `WorldMapButton_OldOnUpdate`, `WorldMapFrame_OldOnShow`, `WorldMapFrame_OldOnHide`, and deferred `PLAYER_LOGIN` hooking of `WorldMapFrame_Minimize` / `WorldMapFrame_Maximize`.
- **Fixed:** Negative `maxX` / `maxY` scroll bounds in minimized (windowed) map mode (`0.7x`) and wrong pan scale when `Cartographer` reparents `WorldMapButton`.
- **Fixed:** Cursor coordinates showing stale numbers when hovering outside the visible map viewport while zoomed in (`MouseIsOver(WorldMapFrameScrollFrame)` check), and widened coordinate frames (`155px`) to prevent text clipping.
- **Fixed:** Input validation for `/magnify arrow scale`, `/magnify zoom max`, and `/magnify zoom step`, with instant application (no `/reload` required).
- **Added:** Middle-Click center-on-player (`Alt + Middle-Click` to reset), `Shift + Scroll` fast zoom, clickable `Zoom: X.Xx` indicator, inverse-scaled party/raid/corpse pins, smart `WORLD_MAP_UPDATE` zoom reset, `/magnify status`, `/magnify zoom step`, `/magnify pin scale`, `/magnify coords`, `/magnify center`, and `/magnify reset`.
- **Improved:** Cached player arrow position, size, and facing angle in `WorldMapButton_OnUpdate` (with precomputed trig constants) to skip redundant per-frame `SetPoint` / `SetWidth` / `SetTexCoord` calls.

## Usage
### Mouse Controls
- **Mousewheel:** Zoom in / out around the cursor
- **Shift + Mousewheel:** Fast zoom (2x step)
- **Left-Click & Drag (when zoomed):** Pan the map
- **Middle-Click (when zoomed):** Center on player (click again to reset zoom)
- **Alt + Middle-Click:** Reset zoom immediately

### Slash Commands
- `/magnify` or `/magnify help` — Show available commands
- `/magnify status` — Display all current settings
- `/magnify arrow flash` — Toggle player arrow flash when opening the map
- `/magnify arrow scale <0.2-5.0>` — Set player arrow scale (applies immediately)
- `/magnify zoom reset` — Toggle resetting zoom when closing the map
- `/magnify zoom max <1.2-5.0>` — Set maximum zoom level (applies immediately)
- `/magnify zoom step <0.05-1.0>` — Set mousewheel zoom step (applies immediately)
- `/magnify pin scale` — Toggle inverse scaling for party, raid, and corpse pins
- `/magnify coords` — Toggle Magnify's cursor/player coordinate display
- `/magnify center` — Center the zoomed map on your character
- `/magnify reset` — Restore all settings to defaults

## Credits & License
- Original addon: `lookino` (with contributions by `paokkerkir`)
- Patch / improvements: Bug fixes, performance optimizations, and UX upgrades for WoW 1.12 / Turtle WoW
- License: See `LICENSE` (same as original addon).
