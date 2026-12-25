# Salt Relay v1

Play a compact original third-person campaign on Linux. The only game dependency is **Godot 4, standard edition**. All game logic, models, menus and effects are included. There are no asset downloads at launch.

## Run from Omarchy

If Godot is missing, install the [Arch package](https://archlinux.org/packages/extra/x86_64/godot/) on an up-to-date system with `sudo pacman -S --needed godot`. The project was tested headlessly with Godot 4.8.

Extract the archive. In the directory containing this guide, run this once so Godot prepares the models and textures

```sh
godot --headless --path Game --import
```

Then play with

```sh
godot --path Game
```

To edit, run `godot --editor --path Game` or import Game/project.godot. Press F5 to play. The world is built when a mission starts. An empty 3D viewport before launch is expected. This is a source project. No export templates are needed to play through Godot.

## First minute

Press Start, then Go in. Walk over guns, ammo and medkits to take them. In sectors 1 to 4, find the dynamite, plant it on the teleporter with E, and run. Sectors 4 to 6 have generators to cut with E. Clear every remaining contact, then press E in front of the blue north door. A knock on G lures distant creatures to a blue pipe. Each new sector unlocks the next checkpoint.

| Input | Action |
| --- | --- |
| WASD, mouse | Move, look |
| Left / right mouse | Fire / aim |
| Q, Shift, Space | Swap shoulder, sprint, evade |
| E, G | Operate marked equipment or exit, send a knock |
| R, 1–5 or mouse wheel | Reload, switch weapons you have found |
| Esc | Pause, resume, or go back a page |
| Left / right on the Controls page | Change mouse speed |
| Mouse or arrow keys in menus | Point at a button; click or Enter to press it |
| F11 | Fullscreen toggle |

Stalkers spit acid at the red ring on the ground: step outside it, or kill the Stalker first. A red arc on screen points at whatever hurt you. Blue rings are echoes. The flamethrower reaches seven metres. Rockets and barrels hurt you too. Blaster bolts pass through aliens. Only pistol ammunition is unlimited. Each generator you cut restores up to 25 health. Highest unlocked sector and mouse sensitivity are saved under Godot's user data directory. Mid-fight positions are temporary.

## Continue development

Neither AI CLI is required to play. For coordinated development, start Claude Code from this directory. If needed, follow the [official Codex plugin setup](https://github.com/openai/codex-plugin-cc#install), then enter the lines below inside Claude Code individually.

```text
/plugin marketplace add openai/codex-plugin-cc
/plugin install codex@openai-codex
/reload-plugins
/codex:setup
```

Paste this after setup.

```text
Read CLAUDE.md, AGENTS.md, SaltRelay.md, PROGRESS.md and Tasks/M01.md. Run the existing Godot campaign tests before editing. Continue from the working v1 project. Delegate the independent regression tests in M01 to Codex with its exact file boundaries. Check the camera, HUD, input and game feel yourself where a display is available. Integrate, retest and record what actually ran. Keep Godot and GDScript as the only game stack.
```

Run the checks from this directory with

```sh
godot --headless --path Game --script res://tests/check.gd
godot --headless --path Game --script res://tests/teleporter_check.gd
```

The checks use a separate temporary save. They simulate progression, teleport to panels and inject some combat events. A complete manual playthrough is still needed for pacing, aiming, visuals and audio. The package contains source only. For a standalone executable, install matching Godot export templates and use Project → Export → Linux.
