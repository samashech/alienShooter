# Salt Relay • v1 handoff

**Current state** • A runnable Godot 4 source project. No additional game plugins or asset pipeline. See START_HERE.md.

| Work | Evidence |
| --- | --- |
| Title, sectors 1–6, epilogue, credits, replay | Automated progression with forced positions and scripted encounters |
| Camera rays, solid cover, timed reload, enemy pursuit, echo, death and retry | Headless tests in Game/tests/check.gd |
| Four weapon traces, boss phases, shield and save readback | Tested in Godot 4.8 on Linux. Some setup uses controlled health, timing and positions. |
| Mouse capture, real controls, display composition, audio mix, comfort, challenge | Pending a windowed playthrough |
| Frame rate, VRAM and Hyprland behavior on the target laptop | Unmeasured |
| Linux export | Source project provided. Standalone binary unbuilt. |

First task is Tasks/M01.md. Keep test notes here. No CLI plugin or machine configuration has been changed on the player's laptop.

## 2026-12-25 • Camera fix and night look for sector 1

- **Renderer** changed from Compatibility to Forward+ at the player's request.
- **Camera** no longer enters doors and side pillars. `art.blocker` adds collision at their front face. The new `check_camera_at_walls` test had 178 failures before the fix, 0 after.
- **Sector 1** has a flashlight, volumetric fog, SDFGI and four lamps (one flickers). Sectors 2–6 keep their old lighting.
- **Automated** 712 checks, 0 failures on Godot 4.7.2.
- **Measured** on the RTX 4050, idle at the spawn point, uncapped, 3D rendered at about 1854×1162: sector 1 averaged 358 fps (99th percentile 3.4 ms), sector 2 averaged 1163 fps. Not measured during combat.
- **Pending** a human playthrough: aim, mouse capture, audio, difficulty, and whether enemies are readable in the dark.
- **Next** player plays sector 1, then choose between corridors for sector 1 and better character models.

## 2026-12-25 • Player feedback after first playthrough

- Player verdict: "good", but does not look good, feels nothing like the 2006 Alien Shooter, and dislikes the spider enemies.
- What the original has (from the PC remake's data and gameplay video, reference only, NET Lizard owns the art): grey concrete corridors with brick, crates and barrels; heavy blood and scorch marks; olive reptile aliens (low crawler, upright clawed one, one with a grafted gun, bulky brute, brute with a mounted cannon); teleporters that let aliens in and are destroyed with planted dynamite; machine gun, flamethrower, rocket launcher, blaster; ammo, medkits, two armour tiers, money; generators, numbered doors, terminals.
- **Next** needs the player's decision on where character models come from, then rebuild sector 1 around the above.

## 2026-12-25 • New characters and surfaces

- **Player decisions** Use free ready-made models, and replace the salt-flats story with the original's "clear the overrun military base". The story text, titles and menu are not rewritten yet.
- **Done** Animated soldier with four gun models and aim that follows the camera; Crawler, Stalker and Brute aliens replace the spiders in all sectors; concrete and metal surfaces. Sources in CREDITS.md. A fresh copy needs `godot --headless --path Game --import` once.
- **Automated** 712 checks, 0 failures. **Measured** idle at the start, about 1854×1162: sector 1 averaged 273 fps (99th percentile 5.1 ms). Combat not measured.
- **Known gaps** Animations seen only in still frames. Sector 1 is still one open room. Guns keep their old names and behavior. No blood or corpses. Enemy hit shapes are still simple cylinders. Props in assets/props are not placed yet.
- **Next** Sector 1 as corridors with a teleporter destroyed by planted dynamite.

## 2026-12-25 • Sector 1 corridors and teleporter

- **Codex** wrote `teleporter.gd` and `tests/teleporter_check.gd` from Tasks/M02.md. Reviewed and accepted unchanged.
- **Claude** built the corridors, dynamite objective, barrels and blasts, and connected the teleporter. Player decision: the dynamite is found in the level.
- **Fixed** A Stalker standing still blocked the corridor for aliens behind it. Aliens no longer collide with each other and push apart instead. Regression check added.
- **Automated** campaign 698 checks and teleporter 52 checks, 0 failures. Crawler, Stalker and Brute each reached four far corners of the maze within 16 s.
- **Measured** idle at the start, about 1854×1162: sector 1 averaged 243 fps (99th percentile 4.8 ms). Combat not measured.
- **Pending** human playthrough of sector 1: difficulty (it has no healing), darkness, tight-corridor camera, sound.
- **Next** blood, bodies, medkits and ammo; the original's weapon set; sectors 2–6 and the story in the same style.
