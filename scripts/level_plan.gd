class_name LevelPlan
## Plain data describing a level, in tile units. "Elevation" counts tiles above
## the base ground: 0 is the lowest ground, 2 the highest.

const GAP := -1

var seed_value: int
var level: int            # 1, 2...: how hard it is
var ground: Array[int] = []
var platforms: Array[Dictionary] = []   # {column, elevation, width}
var trees: Array[Vector2] = []          # on platforms. x: column edge, y: elevation
var sky_islands: Array[Dictionary] = [] # {column, elevation, width, art}
var spiders: Array[Dictionary] = []     # ground each walks, under a floor: {column, width}
var coins: Array[Vector2] = []          # x: column, y: elevation
var crates: Array[Vector2i] = []        # x: column, y: elevation
# The Ice Caverns use these instead: rows of CaveRooms characters, top first,
# and the first column of each room. Their coins are (column, row).
var cave := PackedStringArray()
var rooms: Array[int] = []
var floors: Array[int] = []             # floor rows, when there are several
var maze := {}                          # level 7 only, see CaveMaze._design
var jungle := {}                        # level 9 only, see JungleGenerator
var escape := {}                        # level 10 only, see EscapeGenerator
var isles := false                      # level 11, see IslesLevel
var quest := false                      # level 12, see QuestLevel
var spawn_column: int
var chest_column: int
var left_wall_column: int
var right_wall_column: int


func width() -> int:
	return ground.size()


func elevation_at(column: int) -> int:
	return GAP if column < 0 or column >= width() else ground[column]
