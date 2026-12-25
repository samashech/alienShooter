extends RefCounted

# One active relay. A replay can never arm the relay itself.
var remaining := 0.0
var side := 1
var sound := "shot"
func arm(kind: String, replay := false) -> bool:
	if replay or remaining > 0.0:
		return false
	sound = kind
	remaining = 2.0
	return true

func tick(dt: float) -> bool:
	if remaining <= 0.0 or dt <= 0.0:
		return false
	remaining = maxf(0.0,remaining-dt)
	return remaining <= 0.0

func reset():
	remaining = 0.0
	side = 1
