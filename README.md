# Magnify (Patched for WoW 1.12 / Turtle WoW)

> World map mousewheel zoom, smooth interpolation, drag panning, 2D ping ring, inverse-scaled pins, and coordinate sharing for Vanilla WoW 1.12 / Turtle WoW.

**Repository:** https://github.com/mycoursehqazsedc00-boop/Magnify

## Client Mods Used
| Mod | Purpose in this addon | Required? |
|---|---|---|
| [ClassicAPI](https://github.com/brues-code/ClassicAPI) | Keeps `Player: X / Y` coordinates and click-to-share live while browsing other zones/continents via `C_Map.GetBestMapForUnit` and `C_Map.GetPlayerMapPosition` (uses zero-allocation `buf` reuse on v1.24.3+, backward compatible with older versions) | Optional |

Magnify runs purely on stock Vanilla WoW 1.12 / Turtle WoW Lua 5.0 when ClassicAPI is not installed.

## Companion & Integrated Addons
- **[ModernMapMarkers](https://github.com/mycoursehqazsedc00-boop/ModernMapMarkers)** — Full two-way synergy:
  - Selecting a dungeon, raid, or world boss in `ModernMapMarkers` **Find Marker** automatically zooms and centers on the marker via `Magnify_FocusOnPoint`.
  - `ModernMapMarkers` icons and waypoint pins automatically inverse-scale with `Magnify` zoom (`Magnify_UpdatePinScales`).
  - `ModernMapMarkers` dropdowns stay cleanly on `FULLSCREEN_DIALOG` strata above `Magnify`'s scroll frame.
- **Also compatible with:** `pfUI`, `pfQuest` (left untouched since `pfQuest` already inverse-scales its own nodes), `ShaguTweaks` / `ShaguTweaks-extras`, `Cartographer`, and `LevelRange-Turtle`.

## Features
- **Smooth Mousewheel Zoom & Drag Panning:** Smoothly zoom in/out around the cursor (`Shift + Scroll` for 2x zoom speed; toggleable instant vs smooth zoom) and drag to pan across any zone, continent, or instance map.
- **Middle-Click Center & Auto-Center on Open:** Middle-Click on a zoomed map to center on the player arrow (Middle-Click again when centered, or `Alt + Middle-Click` anytime, to reset zoom). Optionally auto-centers on your character whenever you reopen a zoomed map.
- **Zoom Level Indicator:** Displays the current zoom level (`Zoom: 1.6x`) at the bottom of the map while zoomed in; click it to reset zoom immediately.
- **2D World Map Ping Ring:** Replaces Blizzard's disabled 3D `WorldMapPing` model with a lightweight pulsing 2D ring that clips and scales properly inside the zoomed ScrollFrame.
- **Inverse-Scaled Player, Group & Addon Pins:** Keeps the custom rotating player arrow, Blizzard party (`WorldMapParty1..4`), raid (`WorldMapRaid1..40`), corpse pins, and [ModernMapMarkers](https://github.com/mycoursehqazsedc00-boop/ModernMapMarkers) pins crisp and readable at any zoom level (leaves `pfQuest` pins untouched since `pfQuest` already inverse-scales its own nodes).
- **One-Click Coordinate Sharing:** Click the `Player: X / Y` readout to insert `[Zone: X, Y]` into chat, or `Shift + Right-Click` anywhere on the map to share the hovered coordinates.
- **Smart Zone-Change Reset:** Automatically resets zoom when switching continents or zones (including via top dropdown menus) without resetting on Shift/Ctrl/Alt clicks on the same map.
- **Optimized Map Coordinates:** Displays cursor and player coordinates (`Cursor: X / Y`, `Player: X / Y`) with zero CPU usage while the World Map is closed, and can be toggled off if you prefer another addon's coordinates.
- **Addon Compatibility:** Layout compatibility for `pfUI`, `pfQuest`, [ModernMapMarkers](https://github.com/mycoursehqazsedc00-boop/ModernMapMarkers), `ShaguTweaks` / `ShaguTweaks-extras`, `Cartographer`, and `LevelRange-Turtle`.

## What Was Added / Improved
- **Fixed:** Critical `OnUpdate` frame leak in `compat.lua` where `ReplaceCoordinates()` created a new unthrottled anonymous frame on every `PLAYER_ENTERING_WORLD` (twice per load) and on every minimize/maximize. Replaced with a single throttled (`0.05s`) updater parented to `WorldMapFrame` (0 CPU when closed).
- **Fixed:** Broken drag panning on continent/world maps, remote zones, and inside dungeons/raids (`WorldMapFrameScrollFrame_OnPan` was trapped inside the `GetPlayerMapPosition ~= 0,0` branch).
- **Fixed:** Potential per-frame `nil` crash when `WorldMapPlayerModel` is missing, plus `nil` guards for `WorldMapButton_OldOnUpdate`, `WorldMapFrame_OldOnShow`, `WorldMapFrame_OldOnHide`, and deferred `PLAYER_LOGIN` hooking of `WorldMapFrame_Minimize` / `WorldMapFrame_Maximize`.
- **Fixed:** Negative `maxX` / `maxY` scroll bounds in minimized (windowed) map mode (`0.7x`) and wrong pan scale when `Cartographer` reparents `WorldMapButton`.
- **Fixed:** Cursor coordinates showing stale numbers when hovering outside the visible map viewport while zoomed in (`MouseIsOver(WorldMapFrameScrollFrame)` check), and widened coordinate frames (`155px`) to prevent text clipping.
- **Fixed:** Input validation for `/magnify arrow scale`, `/magnify zoom max`, and `/magnify zoom step`, with instant application (no `/reload` required).
- **Added:** Smooth zoom animation (`/magnify smooth`), auto-center on open (`/magnify auto center`), pulsing 2D world map ping ring (`/magnify ping`), clickable `Player: X / Y` & `Shift + Right-Click` map coordinate sharing to chat, Middle-Click center-on-player (`Alt + Middle-Click` to reset), `Shift + Scroll` fast zoom, clickable `Zoom: X.Xx` indicator, inverse-scaled party/raid/corpse/`ModernMapMarkers` pins, smart `WORLD_MAP_UPDATE` zoom reset, and `/magnify status`, `zoom step`, `pin scale`, `coords`, `center`, `reset`.
- **Improved:** Cached player arrow position, size, and facing angle in `WorldMapButton_OnUpdate` (with precomputed trig constants) to skip redundant per-frame `SetPoint` / `SetWidth` / `SetTexCoord` calls.

## Usage
### Mouse Controls
- **Mousewheel:** Zoom in / out around the cursor
- **Shift + Mousewheel:** Fast zoom (2x step)
- **Left-Click & Drag (when zoomed):** Pan the map
- **Middle-Click (when zoomed):** Center on player (click again to reset zoom)
- **Alt + Middle-Click:** Reset zoom immediately
- **Shift + Right-Click (on map):** Insert hovered `[Zone: X, Y]` into chat
- **Left-Click `Player: X / Y`:** Insert your current `[Zone: X, Y]` into chat
- **Left-Click `Zoom: X.Xx`:** Reset map zoom immediately

### Slash Commands
- `/magnify` or `/magnify help` — Show available commands
- `/magnify status` — Display all current settings
- `/magnify arrow flash` — Toggle player arrow flash when opening the map
- `/magnify arrow scale <0.2-5.0>` — Set player arrow scale (applies immediately)
- `/magnify zoom reset` — Toggle resetting zoom when closing the map
- `/magnify zoom max <1.2-5.0>` — Set maximum zoom level (applies immediately)
- `/magnify zoom step <0.05-1.0>` — Set mousewheel zoom step (applies immediately)
- `/magnify smooth` — Toggle smooth zoom animation
- `/magnify auto center` — Toggle auto-centering on player when opening a zoomed map
- `/magnify pin scale` — Toggle inverse scaling for party, raid, corpse, and `ModernMapMarkers` pins
- `/magnify ping` — Toggle 2D world map ping ring
- `/magnify coords` — Toggle Magnify's cursor/player coordinate display
- `/magnify center` — Center the zoomed map on your character
- `/magnify reset` — Restore all settings to defaults

## Credits & License
- Original addon: `lookino` (with contributions by `paokkerkir`)
- Patch / improvements: Bug fixes, performance optimizations, and UX upgrades for WoW 1.12 / Turtle WoW
- License: See `LICENSE` (same as original addon).
