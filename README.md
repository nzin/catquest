# Cat Quest

A small side-scrolling platformer prototype: Godot 4.8 (**.NET build**) and C#.

## Run

```bash
make run
```

`make` alone lists the other targets. `make run SEED=1234` replays a level.
You need the .NET version of Godot 4.8 (the standard build cannot run C#). If it
is not in `~/Downloads/godot-4.8-dotnet/`, pass `GODOT=/path/to/it`.

## Controls

Left / Right: move. Space: jump (hold for higher). Down: drop to the floor below.
Esc: menu (continue, back to the main menu, or exit). R: new level. Enter: next level. M: music on/off.

The game starts in full screen, on a menu: start, cat color, music volume, language
(English or French) or exit (left / right change a value). Choices are remembered. Falling in the water
freezes the game for 1 second while the cat blinks, then it comes back on the last
safe spot and blinks for 1 more second.

## Where to change things

| What | Where |
| --- | --- |
| Speed, jump, gravity, sleep time | `Cat` node in `scenes/Cat.tscn` (inspector) |
| Level length and chunk types | `scripts/LevelGenerator.cs` |
| Terrain, props, decoration | `scripts/LevelBuilder.cs` |
| Cat colors and volume steps | `scripts/Settings.cs` |
| Texts and translations | `i18n/text.csv` |
| Music and sound effects | `tools/make_audio.py`, then `make audio` |

`assets/` holds the original packs. They are not in the repository (copy them there
to use `make art`) and Godot ignores the folder (`.gdignore`).
The game only uses the copies in `art/`, made by `tools/import_art.sh`.
