extends RefCounted

# Coordinates on the floor are (x,z). Each relay adds a finite encounter.
# Cover is [center x, center z, width, depth]. The north door is at (0,-16).
const SECTORS = [
	{
		"title":"The Breach", "tool":"Service pistol", "accent":"EFA660",
		"intro":["The base went dark at midnight. Thousands of creatures now fill its corridors, stores and laboratories.",
			"They come through teleporters. While one is running, killing them changes nothing.",
			"ORDERS    /    Find dynamite in the store room. Plant it on the teleporter. Get clear."],
		"verb":"", "hint":"Aliens keep coming until the teleporter is gone. The dynamite is in the store room beyond it.",
		"cover":[],
		# Full-height walls: [center x, center z, width, depth, surface].
		# Start hall, east corridor, teleporter room, west corridor, store room, then the exit.
		"walls":[
			[-4.5,8,15,1,"concrete_wall_006"],[9.5,-1,5,19,"red_brick_03"],[2,2.25,1,10.5,"concrete_wall_006"],
			[-2.75,-3,10.5,1,"red_brick_03"],[-7.5,0.25,1,6.5,"concrete_wall_006"],
			[-7,-10.5,10,1,"concrete_wall_006"],[7,-10.5,10,1,"concrete_wall_006"]
		],
		"crates":[[-6,14.6],[8.5,15],[-6.2,-1.9],[-3.2,6.9],[-9,-13.6]],
		"barrels":[[6.2,5.5],[4.6,-9.3],[-11,-4.5],[-6.6,2.6]],
		"lamps":[[0,12],[4.7,3],[3.5,-6.5],[-9.7,-6.5],[-9.7,3],[-2.8,3],[0,-13]],
		"outlets":[[-11,1],[-10.5,12]],
		"teleporter":[-2,-6.7],"kinds":[0,0,1],"dynamite":[0.4,-1.2],
		"panels":[],"waves":[[[0,9,11],[0,-9.5,-8],[1,-4,4.5]]]
	},
	{
		"title":"The Pump House", "tool":"Pump shotgun", "accent":"54D6D7",
		"intro":["The lift sinks into a wall of blue machinery. A hand draws the number 12 in the steam on the refuge glass.",
			"The emergency recording is leading people into the flooded intake. Two pumps stand between Nila and the refuge.",
			"IMRAN    /    Send a knock down the pipe. When they turn, move."],
		"verb":"Drain the pump line", "hint":"G sends a knock to the blue outlet. The shotgun hits hardest up close.",
		"cover":[[-5,4,3,7],[5,4,3,7],[0,-3,4,2],[-7,-9,3,3],[7,-9,3,3]],
		"panels":[[9,1],[-9,-5]],"waves":[[[0,0,3],[1,-9,-3]],[[0,5,-12],[0,1,-8],[1,-8,11]],[[1,8,-6],[0,0,-12]]]
	},
	{
		"title":"Freight Court", "tool":"Rivet gun", "accent":"F3834F",
		"intro":["A shipping manifest flaps under the loading crane. Its cargo was a meteorite, brought here still singing.",
			"A huge animal has grown around the crane chains. Pull the hoist to free the freight elevator.",
			"NILA    /    It's wearing half the station. Let's see what it makes of the other half."],
		"verb":"Release the hoist", "hint":"The Gantry swings when the red ring appears. An echo stuns it. Fire rivets into its shell.",
		"cover":[[-7,7,5,3],[6,6,3,5],[-5,-5,3,4],[6,-8,4,2]],
		"panels":[[9,-2]],"waves":[[[2,0,0],[0,-9,-4],[0,8,-12]],[[4,0,-11],[0,-9,1]]]
	},
	{
		"title":"The Quiet Wing", "tool":"Heat lance", "accent":"BFC8ED",
		"intro":["Behind thick glass, a fan of hollow ribs repeats Nila's first call. Next door, a woman waves both hands.",
			"SEN    /    I wired the colony to our survey horns. It learned every warning we ever sent.",
			"Dr Sen stays to cut the power. Nila must silence the three recording chambers."],
		"verb":"Silence the chamber", "hint":"Move out of the coral warning rings. Heat cuts through armor at close range.",
		"cover":[[0,6,8,2],[-6,0,2,5],[6,0,2,5],[0,-7,8,2]],
		"panels":[[-9,4],[9,-4],[-8,-12]],"waves":[[[3,0,0],[0,8,8]],[[1,8,3],[0,1,-4]],[[3,-9,-7],[2,-1,1]],[[0,7,-11],[0,2,-12]]]
	},
	{
		"title":"Twelve Seats", "tool":"Full kit", "accent":"F6C56C",
		"intro":["The refuge opens. Eleven exhausted surveyors and Imran climb toward a tram with exactly twelve seats.",
			"Three breakers feed the tram doors. Four people can board at each stop.",
			"IMRAN    /    I will count them. You keep the line open."],
		"verb":"Power the tram doors", "hint":"Use the shutters for cover. Each live breaker restores 25 health.",
		"cover":[[-5,7,3,4],[6,4,5,2],[-6,-2,4,3],[1,-5,2,5],[8,-10,4,3]],
		"panels":[[9,8],[-9,1],[5,-10]],"waves":[[[0,0,4],[1,7,-2]],[[0,-9,-4],[1,0,-11],[0,2,1]],[[2,6,-5],[0,6,10],[3,-4,-10]],[[1,-8,-11],[0,-8,5],[2,0,1]]]
	},
	{
		"title":"Last Transmission", "tool":"Full kit", "accent":"ED725E",
		"intro":["IMRAN    /    Twelve aboard. Nila, the all-clear is playing at the surface. We never sent it.",
			"Deep beneath the tram a colony has grown into the horn array. Each of its three live feeds protects the Choir Well.",
			"SEN    /    Cut all three. I'll disconnect the outside line when it falls."],
		"verb":"Cut the amplifier feed", "hint":"The Choir Well is shielded until all three feeds are cut. Dodge its rings.",
		"cover":[[-6,6,3,3],[6,6,3,3],[-6,-5,3,3],[6,-5,3,3],[0,1,4,2]],
		"panels":[[-9,0],[9,0],[0,-6]],"waves":[[[5,0,-12],[0,0,5]],[[1,8,-9],[0,7,2]],[[2,-9,-10],[0,-6,11]],[[0,-8,0],[0,8,0]]]
	}
]
const EPILOGUE = ["Khar-7 falls silent. Above ground, twelve people step off the tram. Sen climbs out of the service hatch.",
	"Nila keys the radio. Two clicks. Four seconds pass. The drain gives nothing back.",
	"“You can let go now,” Imran says. She looks down. Her thumb is still on the switch."]
const GUNS = [
	# name, capacity, delay, damage, effective range, reload
	["PISTOL",12,0.24,26,50.0,1.05], ["SHOTGUN",5,0.80,104,20.0,1.55],
	["RIVET GUN",6,0.62,64,50.0,1.35], ["HEAT LANCE",30,0.084,15,9.0,1.7]
]
# name, health, movement, damage, scale
const SPECIES = [
	["Crawler",54,3.1,10,0.85],["Stalker",90,1.85,14,1.05],["Brute",175,1.5,21,1.26],
	["Howler",76,0.0,13,1.0],["The Gantry",790,2.35,23,1.68],["Choir Well",1260,0.0,23,2.08]
]
