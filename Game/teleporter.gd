extends RefCounted

const FUSE = 5.0
const BLAST_RADIUS = 5.0
const BLAST_DAMAGE = 150

var state := "active"
var fuse := 0.0
var _kinds: Array
var _index := 0
var _interval := 0.0
var _remaining := 0.0
var _max_alive := 0

func setup(kinds: Array, interval: float, max_alive: int) -> void:
	state = "active"
	fuse = 0.0
	_kinds = kinds.duplicate()
	_index = 0
	_interval = interval
	_remaining = interval
	_max_alive = max_alive

func tick(dt: float, alive: int) -> String:
	if dt <= 0.0 or state == "destroyed":
		return ""

	if state == "planted":
		fuse = maxf(0.0, fuse - dt)
		if fuse == 0.0:
			state = "destroyed"
			return "explode"

	# Hold one spawn at zero until there is room.
	_remaining = maxf(0.0, _remaining - dt)
	if _remaining == 0.0 and alive < _max_alive:
		_remaining = _interval
		return "spawn"
	return ""

func next_kind() -> int:
	var kind: int = _kinds[_index]
	_index = (_index + 1) % _kinds.size()
	return kind

func plant() -> bool:
	if state != "active":
		return false
	state = "planted"
	fuse = FUSE
	return true

# Shared by every explosion in the game.
static func blast_damage(distance: float) -> int:
	var fraction := clampf(1.0 - distance / BLAST_RADIUS, 0.0, 1.0)
	return roundi(BLAST_DAMAGE * fraction)
