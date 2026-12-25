class_name CaveGenerator
## Puts the rooms of the Ice Caverns side by side, the middle ones in an order
## that depends on the map number.


static func generate(seed_value: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = LevelGenerator.CAVE_LEVEL

	var middle: Array = CaveRooms.MIDDLE.duplicate()
	for i in range(middle.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var room: Array = middle[i]
		middle[i] = middle[j]
		middle[j] = room
	var rooms: Array = [CaveRooms.START, CaveRooms.LEVER] + middle + [CaveRooms.FINAL]

	var rows := PackedStringArray()
	rows.resize(CaveRooms.START.size())
	for room: Array in rooms:
		plan.rooms.append(rows[0].length())
		for row in rows.size():
			rows[row] += room[row]
	plan.cave = rows

	for row in rows.size():
		for column in rows[row].length():
			match rows[row][column]:
				"o":
					plan.coins.append(Vector2(column, row))
				"@":
					plan.spawn_column = column
	return plan
