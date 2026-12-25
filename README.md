# Battle Cars (working title)

Roblox game: build a car from parts, watch it fight, open crates, upgrade.

## Set up Rojo (once)
Rojo keeps the files in this folder and your open Studio place the same.

1. Install Rokit, the tool that installs Rojo. On Windows, download `rokit.exe` from
   https://github.com/rojo-rbx/rokit/releases/latest and double-click it.
2. Double-click `setup.bat` in this folder. It installs Rojo and its Studio plugin.
   Type `y` if it asks whether you trust Rojo. (On a Mac: `rokit install`, then `rojo plugin install`.)
3. Restart Roblox Studio.

## Every time you work on the game
0. Double-click `update.bat` (or run `git pull`) to get the newest version.
1. Double-click `start.bat` (or run `rojo serve`). Leave that window open.
2. Open the Battle Cars place in Studio, go to Plugins > Rojo and press Connect.
3. Change files in this folder. Studio updates the moment you save them.

While Rojo is connected, change scripts in this folder, not in Studio. Rojo overwrites Studio.

Saving player data only works after you publish the game. To test it in Studio, also turn on
Game Settings > Security > Enable Studio Access to API Services.

## Change it
| What | File |
| --- | --- |
| Parts: health, damage, slots | `src/shared/Catalog.luau` |
| Crate odds, prices, upgrade costs | `src/shared/Config.luau` |
| Opponents per stage | `src/shared/Bots.luau` |
| Fight rules and physics | `src/shared/BattleSim.luau` |
| How parts look | `src/client/Controllers/CarModel.luau` |
| The painted style: light and shadow planes | `src/client/Controllers/Paint.luau` |
| Sounds and music | `src/client/Controllers/Sounds.luau` |
| Paper, buttons, letters, icons | `src/client/Controllers/Ui.luau` |
| Arena and garage | `src/client/Controllers/Scenery.luau` |

New part: add it to `Catalog.luau`, then add a draw function with the same id to `CarModel.luau`.

Make a place file: `rojo build -o BattleCars.rbxlx`.

## Tests (need Lune)
- `lune run tests/logic`: rules and part balance
- `lune run tests/progression`: how fast a player moves through the stages
- `lune run tests/playthrough`: server and client together, six full fights
