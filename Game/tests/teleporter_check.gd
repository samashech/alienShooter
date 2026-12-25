extends SceneTree

var failures := 0
var checks := 0
var gate = preload("res://teleporter.gd").new()

func check(ok: bool, msg: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED: ", msg)

func _initialize():
	check(gate.state == "active" and gate.fuse == 0.0, "starts active")
	gate.setup([2, 0, 1], 2.0, 3)
	for kind in [2, 0, 1, 2, 0, 1]:
		check(gate.tick(1.5, 0) == "", "wait a full interval")
		check(gate.tick(0.5, 0) == "spawn", "spawn on time")
		check(gate.next_kind() == kind, "expected species %d" % kind)

	check(gate.tick(20.0, 3) == "", "wait at capacity")
	check(gate.tick(1.0, 4) == "", "wait above capacity")
	check(gate.tick(0.0, 2) == "", "zero time holds a due spawn")
	check(gate.tick(-1.0, 2) == "", "negative time holds a due spawn")
	check(gate.tick(0.1, 2) == "spawn", "first tick with room")
	check(gate.tick(1.5, 0) == "", "no backlog")
	check(gate.tick(0.5, 0) == "spawn", "full interval after waiting")
	check(gate.tick(50.0, 0) == "spawn", "large step spawns once")
	check(gate.tick(0.1, 0) == "", "no extra spawn after large step")

	gate.setup([1, 2], 1.0, 1)
	check(gate.plant(), "plant while active")
	check(gate.state == "planted" and gate.fuse == 5.0, "five second fuse")
	check(gate.tick(1.0, 0) == "spawn", "spawn while planted")
	check(gate.next_kind() == 1, "first planted spawn")
	check(not gate.plant(), "cannot plant twice")
	check(gate.tick(-2.0, 0) == "", "negative time ignored")
	check(gate.tick(0.0, 0) == "", "zero time ignored")
	check(gate.fuse == 4.0, "fuse unchanged")
	check(gate.tick(3.5, 1) == "", "no early blast")
	check(gate.tick(0.5, 0) == "explode", "blast beats waiting spawn")
	check(gate.state == "destroyed" and gate.fuse == 0.0, "destroyed")
	check(not gate.plant(), "cannot plant after destruction")
	check(gate.tick(50.0, 0) == "", "no second blast")
	check(gate.tick(1.0, 0) == "", "no more spawns")

	gate.setup([4, 3], 2.0, 2)
	check(gate.state == "active" and gate.fuse == 0.0, "setup restores active state")
	check(gate.tick(1.5, 1) == "", "reset interval")
	check(gate.tick(0.5, 1) == "spawn", "new capacity")
	check(gate.next_kind() == 4, "restart at first new species")
	check(gate.plant(), "can plant again after setup")
	check(gate.tick(20.0, 0) == "explode", "blast wins on large step")

	check(gate.blast_damage(0.0) == 150, "blast center")
	check(gate.blast_damage(2.5) == 75, "half radius")
	check(gate.blast_damage(5.0) == 0, "blast edge")
	check(gate.blast_damage(6.0) == 0, "outside blast")
	print("Teleporter / ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
