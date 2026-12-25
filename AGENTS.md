# Shared project rules

Use standard Godot 4, GDScript, the Forward+ renderer and native Linux. Read SaltRelay.md and the assigned task. Avoid touching the user's other changes. Keep paths case-correct. Avoid new dependencies, global installs, driver changes and binary assets that are not listed in CREDITS.md. One writer per file. Avoid concurrent editor imports and do not edit .godot caches.

Codex workers own only the assigned paths. Keep the shared tracker under Claude's control. No nested delegation, commits, uploads or resets. Report changed paths, exact tests, outcomes and any manual checks still needed. Mark assumptions and untested behavior. Project validation starts with

```sh
godot --headless --path Game --script res://tests/check.gd
```
