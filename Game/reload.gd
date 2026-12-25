extends RefCounted

# How each gun is reloaded, as a list of steps: [seconds, where the left hand is by then, what
# happens there]. One plan per gun, in the order of GUNS in campaign.gd.
#
# Places:  support = holding the gun, belt = the player's left hip, grab = on the magazine in
#          the gun, away = magazine pulled clear of the gun, bolt and bolt_back = slide or handle.
# Events:  eject = the magazine drops out by itself, out = the hand pulls it out,
#          let_go = the hand drops it, take = a new one in the hand, in = it clicks into the gun,
#          bolt = the slide or handle snaps forward.
#
# hold, tilt: where the gun is held meanwhile, from the right shoulder, and how it is turned.
# home: the magazine's place, in the gun model's own space.
# grab, away: the left wrist, measured from home. Metres, with -Z toward the muzzle.
# empty_steps, extra: only after the last round, when the gun must be cocked as well.
const PLANS=[
	# Pistol: the empty magazine falls while the hand is already going for the next one.
	{"hold":Vector3(0.04,0.0,-0.30),"tilt":Vector3(0.45,0.25,-0.35),
		"home":Vector3(0.08,-0.12,0),"grab":Vector3(-0.05,-0.13,0.06),"away":Vector3(-0.09,-0.27,0.08),
		"bolt":Vector3(-0.2,0.62,0),"back":0.24,
		"steps":[[0.12,"support","eject"],[0.4,"belt","take"],[0.62,"away",""],[0.74,"grab","in"]],
		"empty_steps":[[0.95,"bolt",""],[1.06,"bolt_back","bolt"]],"extra":0.3},
	# Machine gun: magazine out, dropped, new one in, charging handle.
	{"hold":Vector3(0.09,-0.03,-0.26),"tilt":Vector3(0.35,0.2,-0.45),
		"home":Vector3(0,-0.09,-0.004),"grab":Vector3(-0.05,-0.08,0.06),"away":Vector3(-0.09,-0.24,0.05),
		"bolt":Vector3(0,0.045,0.12),"back":0.06,
		"steps":[[0.25,"grab","out"],[0.42,"away","let_go"],[0.72,"belt","take"],[1.0,"away",""],[1.14,"grab","in"]],
		"empty_steps":[[1.42,"bolt",""],[1.58,"bolt_back","bolt"]],"extra":0.4},
	# Flamethrower: the red fuel tank under the barrel is unscrewed and replaced.
	{"hold":Vector3(0.08,-0.07,-0.24),"tilt":Vector3(0.3,0.25,-0.3),
		"home":Vector3(0.4,0.02,0),"grab":Vector3(-0.06,-0.06,0.05),"away":Vector3(-0.12,-0.2,0.02),
		"bolt":Vector3.ZERO,"back":0.0,
		"steps":[[0.35,"grab","out"],[0.62,"away","let_go"],[0.98,"belt","take"],[1.35,"away",""],[1.55,"grab","in"],[1.7,"grab",""]],
		"empty_steps":[],"extra":0.0},
	# Rocket launcher: muzzle up, and a new rocket slides in from the front.
	{"hold":Vector3(0.08,-0.16,-0.18),"tilt":Vector3(0.7,0.2,0.0),
		"home":Vector3(0,0,-0.79),"grab":Vector3(-0.07,-0.05,-0.02),"away":Vector3(-0.07,-0.05,-0.32),
		"bolt":Vector3.ZERO,"back":0.0,
		"steps":[[0.45,"belt","take"],[0.95,"away",""],[1.35,"grab","in"],[1.5,"grab",""]],
		"empty_steps":[],"extra":0.0},
	# Blaster: the spent cell pops out with a hiss, a charged one is pushed in.
	{"hold":Vector3(0.04,0.0,-0.28),"tilt":Vector3(0.35,0.3,-0.5),
		"home":Vector3(0.44,-0.05,0),"grab":Vector3(-0.05,-0.07,0.05),"away":Vector3(-0.1,-0.22,0.04),
		"bolt":Vector3.ZERO,"back":0.0,
		"steps":[[0.2,"support","eject"],[0.6,"belt","take"],[0.9,"away",""],[1.05,"grab","in"],[1.18,"grab",""]],
		"empty_steps":[],"extra":0.0}
]

static func steps(weapon,empty):
	var plan=PLANS[weapon]
	return plan.steps+plan.empty_steps if empty else plan.steps

# Where the hand is at a moment: the place it left, the place it goes to, and how far along.
static func hand(weapon,empty,at):
	var from=[0.0,"support",""]
	for step in steps(weapon,empty):
		if at<step[0]: return [from[1],step[1],smoothstep(from[0],step[0],at)]
		from=step
	return [from[1],"support",smoothstep(from[0],from[0]+0.3,at)]

# Where the magazine is at a moment: in the gun, in the hand, or nowhere.
static func magazine(weapon,empty,at):
	var place="gun"
	for step in steps(weapon,empty):
		if at<step[0]: break
		match step[2]:
			"out","take": place="hand"
			"eject","let_go": place="nowhere"
			"in": place="gun"
	return place
