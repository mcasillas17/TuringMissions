# Turing Dream Missions

![Title screen: Turing sitting in front of the Dream Farm cottage](docs/images/title.jpg)

A cozy herding and puzzle game starring Turing, a real mini American shepherd. He takes the train from his farm into dreamlike places and brings lost sheep home.

The characters are hand-drawn and live in a 3D world. The game teaches by letting you try things, so there are no tutorials to sit through.

| Dream Farm | Orchard Hollow |
| --- | --- |
| ![Turing running to the train](docs/images/dream-farm.jpg) | ![Turing herding three sheep](docs/images/orchard-hollow.jpg) |

## Play

You need [Godot 4.7](https://godotengine.org/download) (the standard version, not .NET).

1. Clone or download this repository.
2. In Godot, choose **Import** and pick `project.godot`.
3. Press **F5**.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Move | WASD or arrow keys | Left stick |
| Bark | B | Right face button |
| Grab or let go of a rock | F | Left face button |
| Board the train | E | Bottom face button |
| Pause | Esc | Menu / Options |

## What's in the game so far

- The Dream Farm, with a train to ride and a pasture where the sheep you rescue come to live
- Progress that is saved between games
- Orchard Hollow, the first mission: bring three sheep home, by more than one route

More Orchard levels come next, then Seattle, then a Dream train with generated levels. The [game design](GAME_DESIGN.md) has the full plan.

## Development

Run every test, or only the files whose name matches a word:

```sh
tests/run.sh
tests/run.sh sheep
```

The script looks for Godot in `/Applications/Godot.app`. If yours is somewhere else, set `GODOT` to its path first.

| Folder | What's inside |
| --- | --- |
| `game/` | Scenes and scripts |
| `levels/` | Level layouts, one data file each |
| `art/` | Drawings and fonts |
| `tests/` | Automated tests |
| `docs/` | Design notes and plans |

## Credits

Lettering in the game uses [Patrick Hand](https://fonts.google.com/specimen/Patrick+Hand) by Patrick Wagesreiter, under the [SIL Open Font License](art/fonts/OFL.txt).
