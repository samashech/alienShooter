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

## 2026-12-25 • Blood, bodies, medkits and Codex review

- **Added** Blood spray and stains (40 kept), bodies (12 kept, no collision), three medkits in sector 1 (+35 health).
- **Codex review** of the corridors found four bugs. Each was confirmed with a failing check, then fixed: destroyed barrels stayed on the path grid; blasts showed a hit marker on aliens out of range; the exit was announced twice; the teleporter kept running in the frame the player died.
- **Automated** campaign 709 checks and teleporter 52 checks, 0 failures.
- **Pending** human playthrough of sector 1; frame rate in combat.
- **Next** the original's weapons, found in the level with limited ammo.

## 2026-12-25 • Weapons, pursuit and attacks

- **Player feedback fixed** No firing pose while running backwards: chest and gun arm now hold the aim in every direction. No monster attack animation: bite clip added for Crawler and Brute, claw clip now plays for the Stalker. Big monster stuck: the Stalker no longer waits 8 m away, aliens path around barrels and crates, and gunshots no longer lure them away (only the knock on G does).
- **Weapons** Pistol (unlimited), machine gun, flamethrower, rocket launcher, blaster. All four are found in sector 1 for now; later sectors start with everything. Positions are in campaign.gd.
- **Pending** human playthrough: weapon balance, comfort of the muzzle flash. Long guns are held in one hand.
- **Next** sectors 2–6, story and title in the style of sector 1.

## 2026-12-25 • Codex review of the weapons

- **Fixed, each with a failing check first** Rockets hitting the ceiling exploded on the floor; a rocket into a barrel exploded twice; a shielded boss could be set alight before its shield dropped; the medkit message overstated the healing.
- **Rejected** "Gunshots no longer trigger echoes". Deliberate: the lure pulled aliens away from the player. Only the knock on G makes an echo now.
- **Automated** campaign 744 checks and teleporter 52 checks, 0 failures. Run the campaign checks with `--fixed-fps 60` to finish in about ten seconds.

## 2026-12-25 • All sectors rebuilt, new monster, two-handed guns, closer camera

- **Sectors 2–6** are corridor levels with their own colors, floors, signs and story text. Codex designed the layouts and `tests/layout_check.gd` (Tasks/M03.md); Claude connected them. All six sectors now use one code path; the old open-room scenery is deleted. Bosses renamed Behemoth and The Brood.
- **Monsters** The tall alien and the final boss use a new horror model. The short alien has darker, wrinkled skin. Walk clips now follow the real ground speed, up to 3x.
- **Soldier** Both hands hold every gun (arms are solved in `upper_body.gd`). Separate forward, backward and sideways runs with acceleration. Camera sits closer over the shoulder and moves in further when aiming.
- **Fixed** Painting the blood texture froze the game for about 0.65 s at the first kill. It now happens while the sector loads.
- **Automated** campaign 687 checks (fewer because the spawn overlap checks moved to the layout test), teleporter 52, layout 2298, 0 failures.
- **Measured** RTX 4050, about 1854x1162, eight aliens and constant fire in sector 1: 189 fps average, worst frame 23 ms.
- **Pending** human playthrough of sectors 2–6: difficulty, boss fights, darkness, running feel, camera comfort. The title screen still shows the old name and salt-flat sunset.
- **Codex review** found six bugs, all fixed: the walk clip restarted every frame; the first hip shot left a lowered gun; animations ran on while paused; E gave bad advice during the countdown; a sign pointed the wrong way (a second one was found too); the exit light was hidden in the ceiling.

## 2026-12-25 • Footwork, hits, bigger monsters, recorded sounds, new menus

- **Player feedback fixed** The soldier twisted at the waist when looking around. The feet now have their own heading: planted for small looks, stepping round for big turns.
- **Hits** Blood towards the shooter, red mist, a flinch, a shove, pain voices, and a stagger that cancels an attack after enough damage. Bodies fall away from the shot. Kills show a red cross.
- **Monsters** Flayed, Infected, Hulk (sector 5) and Colossus (sector 6). They get bigger as the campaign goes on.
- **Sound** 42 sounds with 132 takes from CC0 recordings (see CREDITS.md), placed in 3D with reverb. Each sector has its own background.
- **Menus** All old menus and painted level pictures are gone. A live corridor from the chosen sector stands behind rusted steel buttons. New HUD without boxes.
- **Codex review** found seven bugs, all fixed: flamethrower sound ran on in menus, teleporter hum survived its destruction, two fogs overlapped for a frame, a menu click fired the gun, mouse speed changed with window size, the sector page could show the wrong corridor, the kill mark survived a restart.
- **Automated** campaign 804, teleporter 52, layout 2316 checks, 0 failures.
- **Looked at in screenshots** every menu page, all four monsters, turning feet, a hit and a kill. A single hit was invisible in the first pictures and was made stronger.
- **Measured** RTX 4050, 1854x1176, eight aliens and constant fire: sector 1 207 fps average, worst 9 ms. Sector 6 211 fps average, one 41 ms frame.
- **Pending** a person has not played this version or listened to the sounds. Difficulty with the bigger monsters is a guess.

## 2026-12-25 • Reload animations, and damage the player could not explain

- **Reloads** Each gun has its own, as a list of timed steps in `Game/reload.gd`; `upper_body.gd` moves the hands and the magazine. Pistol: magazine drops, slide locks back when empty. Machine gun: magazine swap, charging handle when empty. Flamethrower: fuel tank. Launcher: rocket pushed in from the front. Blaster: energy cell. Emptying the pistol or machine gun makes the reload 0.3 / 0.4 s longer; the launcher takes 1.9 s instead of 1.5.
- **Models** The pistol's slide and the launcher's rocket are now separate parts of the same models.
- **Player report** "Taking damage when I shoot". Bullets and blaster bolts never hurt the player (1069 test shots). Two causes: Stalkers put a ring under a player who stands still, and while aiming it was never on screen (0 of 438 frames); and close rockets or barrels took up to all health.
- **Fixed** The attack is now a visible acid ball with a warning, and stops if its alien dies. A red arc shows where damage came from. The player's own explosions do half damage (`OWN_BLAST` in main.gd).
- **Codex review** found two bugs, both confirmed with a failing check and fixed: acid stayed in the air after the last kill; picking up a gun mid-reload kept the old pose for a moment.
- **Automated** campaign 853, teleporter 52, layout 2316 checks, 0 failures.
- **Looked at in screenshots** five moments of every reload, from the front and from the game camera, and one acid attack.
- **Pending** a person has not played this version or heard the new clicks.
- **Fixed** The first blood in a level froze the game for about 95 ms while the mist effect was prepared. It is now drawn once during loading (`warm_up` in art.gd).
- **Measured** eight aliens, constant fire, sector 1: 200 fps average, one 53 ms frame in 16 s, cause unknown.
