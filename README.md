# FS25_AutoStackBaleArea

**Auto-Stack Bale Area** - a marked bale yard that stacks your bales for you, then lets them go as normal bales when you want them back.

- Drop round or square bales in the yellow area and they are moved straight into a neat stack in the green area.
- Lying round bales are stacked as a pyramid, three layers high, with each bale sitting in the groove between two below it.
- Square bales and standing round bales are stacked in straight columns.
- Concrete walls on both sides of the stack slide in against the outer bales so round bales can't roll out.
- Stacked bales are held in place until you release them, then they are normal bales you can pick up with a spear, fork or grab.
- Bales stay real bales the whole time and save with your game like any other bale.
- Ground is levelled and cleared when you place it.
- Works with base game and mod bales, and in multiplayer.

## How to use

- Buy it in construction mode under Buildings > Sheds and place it.
- Drop bales between the yellow posts. Each bale is taken as soon as it lands and goes to the next free spot, starting at the far end of the stack.
- The first bale sets the bale size for the stack. A bale of a different size stays in the drop area until the stack is empty.
- Walk or drive up to the area and press the action key:
  - "Release stacked bales": every stacked bale becomes a normal bale you can pick up.
  - "Start bale stacking": bales still in their spots are held again, and new drops are stacked in the free spots.
- To sell it, walk on foot to the outer left corner of the yellow area, where the "SELL SPOT" label is, and press the action key. Any held bales are released first.

## Works with

The mod works on its own with the base game. These are handled automatically:

- **Universal Autoload:** take the straps off and drive the trailer through the drop area and the bales are taken off it. The trailer shows as empty afterwards, and it won't pull stacked bales back in from a distance.
- **Base game bale loaders** such as the Anderson RBM2000: unload into the drop area and the platform can be lowered again as normal.

## Settings

The settings are on the `<autoStackBaleArea>` lines in `autoStackBaleArea.xml`. After changing them, zip the mod again with `modDesc.xml` at the top level.

- `roundBalePyramid` (true): stack lying round bales as a pyramid. false stacks them in straight columns.
- `uprightRoundBales` (false): stand round bales on their flat end.
- `releaseFromTop` (false): true frees only bales with nothing on top of them, and the ones below free up as you take the bales above.
- `requireStill` (false): only take bales once they have stopped moving.
- `settleTime` (0): extra milliseconds a bale must be in the drop area before it is taken.
- `balesPerStep` (8): bales stacked per check. Checks run every 0.1 seconds.
- `showLabels` (true): show the floating labels within 30 m.
- `dropArea` / `stackArea` `x`, `z`, `width`, `length`: position and size of each area in metres. If you change them, move the corner posts in `autoStackBaleArea.i3d` to match.
- `maxHeight` / `maxLayers` (5 / 3): how tall the stack can get.
- `spacing` / `rowSpacing` (0.01 / 0.01): gap between bales side to side and end to end. Small negative values pack them tighter.
- `layerGap` (0.005): gap between layers.
- `floorOffset` (0.02): raise the bottom layer if bales sink into the ground.
- `curbs` `enabled` (true): the concrete walls along both sides of the stack.
- `curbs` `gap` (0.02): gap between the top edge of the wall and the outer bales.
- `curbs` `height` / `thickness` / `modelLength` (0.45 / 0.1 / 10): size of the walls in `autoStackBaleArea.i3d`. Change these if you change the wall blocks.

## Download and install

1. Open the [latest release](https://github.com/jhome16/FS25_AutoStackBaleArea/releases/latest) and download `FS25_AutoStackBaleArea.zip`.
   Direct link: https://github.com/jhome16/FS25_AutoStackBaleArea/releases/latest/download/FS25_AutoStackBaleArea.zip
2. Put the zip file, without unzipping it, in your mods folder:
   - Windows: `Documents\My Games\FarmingSimulator2025\mods`
   - Mac: `~/Library/Application Support/FarmingSimulator2025/mods`
3. Start the game and enable the mod in your savegame.

Do not use "Code > Download ZIP" on this page. That zip has an extra folder level and the game will not load it.
