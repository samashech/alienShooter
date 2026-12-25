# Salt Relay • v1 production prompt

Use this as the shared direction for Claude Code and Codex. Build and refine a compact, original, third-person action horror game on Omarchy Linux. Keep the entire campaign playable offline, from the title screen to the last radio call. When the supplied Game folder exists, start by running it. Preserve the implementation and improve it in small tested steps. If this prompt is being used on its own, create the same project structure and implement the six sectors below.

## The v1 budget

The only required game tool is **standard Godot 4 with GDScript**. Use the Forward+ renderer (changed from Compatibility on 2026-12-25 at the player's request, for volumetric fog and bounced light) and native Linux x86_64. Keep the source under Game, with Game/project.godot as its entry point. Avoid native extensions, external game libraries, paid packs, extra compilers, online backends and mandatory asset pipelines. Keep the command to play as simple as `godot --path Game`. A player with the editor can also import the project and press F5.

Write readable, typed GDScript where it helps. Prefer built-in CharacterBody3D, collision queries, a Camera3D with a collision check, simple grid navigation, scenes, signals and local files. Keep small data tables for the campaign, weapons and enemy tuning. Generate the v1 silhouettes, architecture and sound effects in the project. Use a single shadowed sun, atmospheric color, clear silhouettes and a small set of reusable meshes and materials. Model upgrades in Blender are optional after the game feels good. If any are added, import portable GLB files and keep a source and license record. Never require a second application to launch the game.

Use 1280×720 as the interface design resolution. Check fullscreen on a 1920×1200 display as well as 16:9. Start with solid performance on the player's i7-14700HX and RTX 4050 Laptop GPU with 6 GB VRAM. Aim for 60 fps at 1080p. Measure on a real machine before claiming it. Check mouse capture, aim, shoulder swaps, Esc, Alt-Tab, input focus and fullscreen under Hyprland. Keep the system GPU mode and graphics drivers untouched.

## What the player should feel

Use modern over-the-shoulder action horror, including the combat pacing of Resident Evil 4 Remake, as a reference for camera intimacy and pressure. Make all characters, assets, dialogue and spaces original. The player should have time to read a threat, choose a weapon and react before taking a hit. Use strongly shaped low-poly models, dark navy machinery, warm salt and copper skies, a bright orange rescue harness, amber objectives and blue radio outlets. Make attack warnings readable by shape and motion as well as color. Keep story text short enough to read between fights.

**Changed 2026-12-25:** only the knock on G makes an echo now, not gunshots, because the lure pulled aliens away from the player. The original text follows. The signature mechanic is a gunshot heard twice. Khar-7's alien colony stores the vibrations of a real sound and plays it through a distant pipe two seconds later. That second shot can move a hunter, but cannot hit anyone or cause a chain of replays. Give the player a free knock on G for deliberate lures. Show the destination and countdown. Ignore additional recordings while one is pending. Pause freezes the delay. A retry clears it. Hunters already close enough to strike keep pursuing the player. The Gantry briefly staggers when a replay occurs.

## Story and encounters

**Replaced 2026-12-25:** the campaign is now one soldier clearing a military base overrun through teleporters. Current sectors, text and boss names are in Game/campaign.gd. The original story and sector table below are history.

Nila Vora is a rescue specialist at Khar-7, a military listening station under the salt flats of Kutch. Twelve people are trapped below. The survey lead, Dr Leela Sen, connected an extraterrestrial colony from a meteorite to the station's horn network. It learned to imitate human speech, including the evacuation instructions. Imran Sheikh, the maintenance foreman, is trying to get his eleven colleagues home. The difference between a recording and a living person is central to the story.

| Sector | Playable objective | Story beat and tuning |
| --- | --- | --- |
| 01 • North Gate | Restore the lift fuse, kill the remaining Skaters and use the north door. | The opening call is repeated by a drain, down to two clicks of Nila's radio switch. Teach the pistol, movement and echo. |
| 02 • The Pump House | Operate two drains while keeping the center lane open. | A hand traces “12” on a steamed-up window. Introduce the shotgun and ranged Husher. |
| 03 • Freight Court | Operate the hoist and defeat the Gantry. | A cargo manifest reveals the meteorite. The Gantry is a heavy, mobile crawler. Give it a clear wind-up, an echo stun and extra pressure at half health. Introduce the rivet gun. |
| 04 • The Quiet Wing | Silence three recording chambers. | Sen admits what she did and stays to sever the uplink. Teach the heat lance against armored Masons and the stationary Bell's area warnings. |
| 05 • Twelve Seats | Activate three tram breakers. Each lets four people board. | Imran counts the evacuees. Make the player cross the room under changing pressure. Confirm all twelve are aboard. |
| 06 • Last Transmission | Cut the three feeds, defeat the Choir Well, then use the north exit. | The final organism is invulnerable until its feeds are cut. Warn before ground strikes. Add flankers at half health. Sen disconnects the outside line. |

Finish above ground. The twelve survivors step off the tram and Sen emerges from the hatch. Nila touches the radio. Two clicks. The drain is silent. Imran says, “You can let go now.” Her thumb is still on the switch. Show credits and allow chapter replay.

## Gameplay contract

- WASD to move, mouse to look, Shift to sprint, Space to evade, Q to swap shoulders. Right mouse aims, left mouse fires. R reloads. Select unlocked weapons with 1–4 or the wheel. G sends a knock. E operates a nearby marked relay or the exit. Esc pauses. Put controls one key away at all times.
- Check near cover between the player and the aim point. A sightline around a corner cannot let a bullet pass through a wall. Keep a useful reticle and a clear cue for a successful hit. Verify both shoulders at close range.
- Give the pistol a dependable rhythm, the shotgun short-range stopping power, the rivet gun a brief stun and the heat lance extra strength against Masons. Allow unlimited reserve ammunition with timed magazine reloads. Cancel incomplete reloads cleanly on weapon changes.
- Keep enemy groups finite. Skaters pursue, Hushers pressure at range, Masons force movement and Bells mark areas to avoid. Break up combat with short readable mission briefings. Show the next objective and guide the player toward the last enemy. Give healing at breakers.
- Death restarts the current sector. Persist the highest accessible chapter and mouse sensitivity locally. Avoid a complicated inventory or mission database. A fresh run can begin at North Gate without erasing unlocked replay options.
- Favor one strong encounter per sector in this first version. The six compact sectors tell the complete story. Treat longer interconnected levels, voiced scenes, animated characters, handcrafted set pieces and advanced lighting as future work. Only add dependencies with the user's approval.

## How Claude and Codex collaborate

Claude Code integrates the game, controls and levels. Codex takes one bounded task at a time with an explicit list of files. Use the existing official Codex plugin if available. The two agents may work concurrently on disjoint files. Keep one owner for the main script, scene and project settings. Never start an unattended review loop. Keep the project playable after each change. No commits, publishing, global installs or changes to the user's machine configuration unless explicitly requested.

Read PROGRESS.md and Tasks/M01.md when present. Before editing, run the local test suite if supplied. After changes, rerun it and inspect the affected feature in a real window if available. Record the difference between simulated checks and observed gameplay. When a check fails, fix the cause and add a regression check. Preserve the menu, all six sectors, boss phases, chapter saves, ending and credits. Leave the next session one concrete action and the current evidence.
