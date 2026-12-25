class_name CaveGenerator
## Puts the rooms of the Ice Caverns side by side, the middle ones in an order
## that depends on the map number.
##
## Level 5 has one key and no hazard that moves by itself (icicles, spikes that
## come and go). Level 6 has them, two keys, and a locked door halfway.


static func generate(seed_value: int, level: int) -> LevelPlan:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var plan := LevelPlan.new()
	plan.seed_value = seed_value
	plan.level = level
	var two_keys := level == LevelGenerator.TWO_KEYS_LEVEL

	var rooms: Array = [CaveRooms.START, CaveRooms.LEVER]
	var middle := _shuffled(CaveRooms.MIDDLE, random)
	if two_keys:
		# The yellow key is before the first door, the blue one behind it.
		middle.erase(CaveRooms.KEY)
		rooms += _shuffled([CaveRooms.KEY, middle[0], middle[1]], random)
		rooms.append(CaveRooms.FIRST_DOOR)
		rooms += _shuffled([CaveRooms.BLUE_KEY, middle[2], middle[3]], random)
	else:
		rooms += middle
	rooms.append(CaveRooms.FINAL)

	var rows := PackedStringArray()
	rows.resize(CaveRooms.START.size())
	for room: Array in rooms:
		plan.rooms.append(rows[0].length())
		for row in rows.size():
			var line: String = room[row]
			if not two_keys:
				line = line.replace("i", ".").replace("~", ".")
			elif room == CaveRooms.FINAL:
				line = line.replace("D", "E")    # the last door takes the blue key
			rows[row] += line
	plan.cave = rows

	for row in rows.size():
		for column in rows[row].length():
			match rows[row][column]:
				"o":
					plan.coins.append(Vector2(column, row))
				"@":
					plan.spawn_column = column
	return plan


static func _shuffled(list: Array, random: RandomNumberGenerator) -> Array:
	var copy := list.duplicate()
	for i in range(copy.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var item: Variant = copy[i]
		copy[i] = copy[j]
		copy[j] = item
	return copy
