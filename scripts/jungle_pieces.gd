class_name JunglePieces
## What the trees of level 9 are assembled from: the pieces of its three groves.
## (Its mine is a maze: see MineMaze.)
##
## A grove piece is measured in tiles: u along the way the cat goes (groves are
## crossed from right to left), h above the floor of the groves. Every piece
## starts and ends on a wooden floor at h = 0, so they follow each other in any
## order. "decks", "crumbles" and "thorns" are [u, h, width]; "springs" [u, h,
## "up" or "far"]; "cannons" [u, h]; "spiders" [u, h, width of their walk];
## "coins" [u, h].
##
## "route" is how to cross it, for tools/jungle.gd:
##   ["run", u]              walk to u, jumping over spiders
##   ["hop", from, to]       walk to `from`, jump, and come down at `to`
##   ["drop"]                the Down key
##   ["cannon", degrees]     walk into the cannon and fire at that angle
##   ["wait_spider", i, u]   until spider i of the piece is at u or further

## The pieces of each grove: one that teaches, then one that tests.
const GROVES := [
	[["hop_up", "two_up"], ["far_thorns", "far_high"]],
	[["stairs", "bridge"], ["spiders", "rotten"]],
	[["first_shot", "high_shot"], ["spring_cannon", "double_shot"]],
]

const PIECES := {
	# Grove 1: springboards.
	"hop_up": {"w": 16.0,
		"decks": [[0, 0, 4], [5, 3, 5], [11, 1.5, 2], [13, 0, 3]],
		"springs": [[2.5, 0, "up"]],
		"coins": [[3.4, 3.2], [4.4, 4.2], [5.8, 3.6], [7.5, 3.5], [9, 3.5], [11.8, 2.2]],
		"route": [["run", 16]]},
	"two_up": {"w": 20.0,
		"decks": [[0, 0, 4], [5, 3, 5], [11, 6, 4], [15.5, 3, 2], [17, 0, 3]],
		"springs": [[2.5, 0, "up"], [8.5, 3, "up"]],
		"coins": [[4.4, 4.2], [6.8, 3.5], [10, 7.2], [12, 6.5], [13, 6.5], [14, 6.5]],
		"route": [["run", 20]]},
	"far_thorns": {"w": 17.0,
		"decks": [[0, 0, 4], [5, -1.5, 4], [9.5, 0, 7.5]],
		"thorns": [[5, -1.5, 4]],
		"springs": [[2.5, 0, "far"]],
		"coins": [[3.6, 2.8], [5.0, 4.0], [6.4, 4.2], [7.8, 3.6], [13, 0.5], [14, 0.5]],
		"route": [["run", 17]]},
	"far_high": {"w": 22.0,
		"decks": [[0, 0, 4], [5, -1.5, 3], [7.5, 1.5, 5], [12.5, -1.5, 4], [17, 0, 5]],
		"thorns": [[5, -1.5, 3], [12.5, -1.5, 4]],
		"springs": [[2.5, 0, "far"], [11, 1.5, "far"]],
		"coins": [[3.8, 3.0], [5.4, 4.3], [7.0, 3.6], [13, 4.6], [15, 4.6], [17, 3.2]],
		"route": [["run", 22]]},

	# Grove 2: the tree village.
	"stairs": {"w": 25.0,
		"decks": [[0, 0, 3], [4, 1.5, 3], [8, 3, 5], [8, 0, 7], [22, 0, 3]],
		"crumbles": [[16, 0, 2], [19.5, 0, 2]],
		"coins": [[5.5, 2.3], [9, 3.6], [10.5, 3.6], [12, 3.6], [11, 0.5], [13, 0.5],
			[17, 1.4], [20.5, 1.4]],
		"route": [["hop", 2.6, 5.3], ["hop", 6.6, 9.0], ["run", 10.5], ["drop"], ["run", 14.0],
			["hop", 14.7, 17.0], ["hop", 17.5, 20.4], ["hop", 21.0, 23.4], ["run", 25]]},
	"bridge": {"w": 20.0,
		"decks": [[0, 0, 3], [17, 0, 3]],
		"crumbles": [[4, 0, 2], [7.5, 1.5, 2], [11, 0, 2], [14.5, 1.5, 2]],
		"coins": [[3.4, 1.5], [6.8, 2.6], [10.2, 2.0], [13.6, 2.6], [16.6, 2.0]],
		"route": [["hop", 2.6, 5.0], ["hop", 5.5, 8.4], ["hop", 9.0, 12.0], ["hop", 12.6, 15.4],
			["hop", 16.0, 18.2], ["run", 20]]},
	"spiders": {"w": 30.0,
		"decks": [[0, 0, 3], [4, 0, 10], [15.5, 1.5, 10], [26, 0, 4]],
		"spiders": [[4, 0, 8], [15.5, 1.5, 8]],
		"coins": [[6, 1.8], [8, 1.8], [10, 1.8], [17.5, 3.3], [19.5, 3.3], [21.5, 3.3]],
		"route": [["wait_spider", 0, 9.0], ["hop", 2.6, 5.0], ["run", 13.4],
			["wait_spider", 1, 20.0], ["hop", 13.6, 16.1], ["run", 30]]},
	"rotten": {"w": 24.0,
		"decks": [[0, 0, 3], [7.5, 1.5, 9], [21, 0, 3]],
		"crumbles": [[4, 1.5, 2], [18, 0, 2]],
		"spiders": [[7.5, 1.5, 7]],
		"coins": [[5, 2.4], [10, 3.3], [12, 3.3], [14, 3.3], [17.5, 2.4], [20.2, 1.4]],
		"route": [["wait_spider", 0, 11.5], ["hop", 2.6, 5.0], ["hop", 5.5, 8.2], ["run", 15.4],
			["hop", 16.0, 19.0], ["hop", 19.3, 22.0], ["run", 24]]},

	# Grove 3: the cannons.
	"first_shot": {"w": 24.0,
		"decks": [[0, 0, 4], [11, 0, 13]],
		"cannons": [[2.5, 0]],
		"coins": [[6, 2.6], [8, 3.0], [10, 2.8], [12, 2.2], [19, 0.5], [21, 0.5]],
		"route": [["cannon", 30], ["run", 24]]},
	"high_shot": {"w": 22.0,
		"decks": [[0, 0, 4], [9, 3, 9], [19, 0, 3]],
		"cannons": [[2.5, 0]],
		"coins": [[5, 3.0], [7, 4.2], [9, 4.4], [14, 3.5], [16, 3.5]],
		"route": [["cannon", 42], ["run", 22]]},
	"spring_cannon": {"w": 31.0,
		"decks": [[0, 0, 3], [3.5, 3, 8], [17, 1.5, 10], [27.5, 0, 3.5]],
		"springs": [[2, 0, "up"]],
		"cannons": [[8, 3]],
		"coins": [[4, 4.2], [11, 5.0], [13, 5.2], [15, 4.6], [23, 2.0], [25, 2.0]],
		"route": [["cannon", 25], ["run", 31]]},
	"double_shot": {"w": 40.0,
		"decks": [[0, 0, 4], [11, 0, 11], [25.5, 1.5, 12], [37, 0, 3]],
		"cannons": [[2.5, 0], [20, 0]],
		"coins": [[6, 2.6], [9, 3.0], [12, 2.4], [23, 3.2], [25, 3.8], [28, 3.6]],
		"route": [["cannon", 30], ["run", 18.5], ["cannon", 35], ["run", 40]]},
}

## The last trees of the third grove: up to the key, and the tube to the mine.
const KEY_PIECE := {"w": 17.0,
	"decks": [[0, 0, 4], [4.5, 1.5, 2.5], [8, 3, 9]],
	"coins": [[3.6, 2.6], [7.4, 4.1], [9, 3.5], [13, 3.5]],
	"route": [["hop", 2.6, 5.2], ["hop", 6.4, 9.2], ["run", 14]]}
const KEY_AT := Vector2(11.0, 3.6)
const PIPE_AT := Vector2(15.5, 3.0)     # the mouth of the tube, on the last floor
