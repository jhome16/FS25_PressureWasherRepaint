# FS25_PressureWasherRepaint

**Pressure Washer Repaint** - the hand-held pressure washer restores a vehicle's paint while it washes off the dirt.

- Spraying a vehicle or implement removes scratches and paint wear as well as dirt.
- A HUD appears while you spray, showing the vehicle's name and size, how much dirt is left and how much repaint is still needed.
- Wash and repaint time depends on the size of the equipment: a weight takes a few seconds, a mid-size tractor about 30 seconds, a combine over a minute.
- The hose reaches twice as far as default, so you can walk further from the washer.
- Repainting is free by default. Mechanical damage still needs a repair at the workshop.
- Works with base game and mod vehicles, and in multiplayer.
- Available in 11 languages: en, de, fr, es, it, pl, cz, ru, br, nl, tr.

## How to use

- Buy or place the pressure washer, pick up the lance and spray a vehicle or implement.
- Hold the spray on it until the HUD shows 0% dirt and 0% repaint needed.
- Each attached implement is a separate vehicle and is washed and repainted on its own.

## Settings

The settings are at the top of `scripts/PressureWasherRepaint.lua`. After changing them, zip the mod again with `modDesc.xml` at the top level.

- `REPAINT_SECONDS` (30): seconds to repaint a fully worn mid-size tractor.
- `COST_FACTOR` (0): share of the workshop repaint price to charge. 0 is free, 1 is the workshop price.
- `REQUIRE_CLEAN` (false): only repaint once the dirt is almost gone.
- `SIZE_AFFECTS_REPAINT` / `SIZE_AFFECTS_DIRT` (true): scale repaint and wash time by the size of the equipment.
- `WASH_SPEED_MULTIPLIER` (1): how fast dirt washes off, without changing repaint. 2 is twice as fast, 0.5 takes twice as long.
- `REFERENCE_AREA` (70): surface area in m2 that counts as normal speed.
- `SIZE_MIN_FACTOR` / `SIZE_MAX_FACTOR` (0.15 / 4): shortest and longest time, as a multiple of normal.
- `HOSE_REACH_MULTIPLIER` (2): how far you can walk from the washer, compared with default.
- `SPRAY_DISTANCE_MULTIPLIER` (1): how far the water jet reaches, compared with default.
- `HUD_ENABLED`, `HUD_X`, `HUD_Y`, `HUD_LINGER_MS`, `HUD_SHOW_SIZE`: show, place and time the HUD.

## Download and install

1. Open the [latest release](https://github.com/jhome16/FS25_PressureWasherRepaint/releases/latest) and download `FS25_PressureWasherRepaint.zip`.
   Direct link: https://github.com/jhome16/FS25_PressureWasherRepaint/releases/latest/download/FS25_PressureWasherRepaint.zip
2. Put the zip file, without unzipping it, in your mods folder:
   - Windows: `Documents\My Games\FarmingSimulator2025\mods`
   - Mac: `~/Library/Application Support/FarmingSimulator2025/mods`
3. Start the game and enable the mod in your savegame.

Do not use "Code > Download ZIP" on this page. That zip has an extra folder level and the game will not load it.
