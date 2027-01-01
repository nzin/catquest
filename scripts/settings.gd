class_name Settings
## The choices made in the start menu, remembered between launches.

const FILE_PATH := "user://settings.cfg"

## Saved name and text key of the animals to play.
const PETS := [["cat", "PET_CAT"], ["dog", "PET_DOG"]]

## Folder names under art/cat/, with the text key of their name.
const CATS := [
	["white_cat", "CAT_WHITE"],
	["orange_cat", "CAT_ORANGE"],
	["orange_patch", "CAT_PATCHES"],
	["black_cat", "CAT_BLACK"],
	["black_cat_yellow_eyes", "CAT_BLACK_YELLOW"],
	["black_and_white_cat", "CAT_BLACK_WHITE"],
	["grey_cat", "CAT_GREY"],
	["sandy_cat", "CAT_SANDY"],
	["tan_cat", "CAT_TAN"],
]

## Music loudness in percent. 0 is off.
const MUSIC_LEVELS := [0, 20, 40, 60, 80, 100]

## Saved name and text key. Easy: no limits. Medium: lives and a timer (main.gd).
const DIFFICULTIES := [["easy", "EASY"], ["medium", "MEDIUM"]]

## The columns of i18n/text.csv.
const LANGUAGES := ["en", "fr", "es", "zh"]

## For the characters the default font does not have (Chinese). It comes with the
## game: a web page cannot borrow the fonts of the system.
const FALLBACK_FONT := "res://art/fonts/DroidSansFallback.woff2"

static var language := 0    # index in LANGUAGES, English first
static var pet := 0         # index in PETS, the cat first
static var cat := 0         # index in CATS, white first
static var music := 3       # index in MUSIC_LEVELS
static var difficulty := 0  # index in DIFFICULTIES, easy first


static func is_dog() -> bool:
	return PETS[pet][0] == "dog"


static func pet_name_key() -> String:
	return PETS[pet][1]


## Where the artwork of the pet is, under art/.
static func pet_folder() -> String:
	return "dog/alsatian" if is_dog() else "cat/%s" % cat_folder()


static func cat_folder() -> String:
	return CATS[cat][0]


static func cat_name_key() -> String:
	return CATS[cat][1]


static func music_percent() -> int:
	return MUSIC_LEVELS[music]


static func difficulty_key() -> String:
	return DIFFICULTIES[difficulty][1]


static func is_easy() -> bool:
	return DIFFICULTIES[difficulty][0] == "easy"


static func is_medium() -> bool:
	return DIFFICULTIES[difficulty][0] == "medium"


static func load_file() -> void:
	# Loaded here rather than listed in project.godot, which would report
	# missing files the first time the project is imported.
	for code in LANGUAGES:
		TranslationServer.add_translation(load("res://i18n/text.%s.translation" % code))
	ThemeDB.fallback_font.fallbacks = [load(FALLBACK_FONT)]

	var file := ConfigFile.new()
	if file.load(FILE_PATH) == OK:
		language = maxi(0, LANGUAGES.find(file.get_value("game", "language", LANGUAGES[language])))
		var animal: String = file.get_value("game", "pet", PETS[pet][0])
		for i in PETS.size():
			if PETS[i][0] == animal:
				pet = i
		var folder: String = file.get_value("game", "cat", cat_folder())
		for i in CATS.size():
			if CATS[i][0] == folder:
				cat = i
		var level := MUSIC_LEVELS.find(int(file.get_value("game", "music", music_percent())))
		if level >= 0:
			music = level
		var wanted: String = file.get_value("game", "difficulty", DIFFICULTIES[difficulty][0])
		for i in DIFFICULTIES.size():
			if DIFFICULTIES[i][0] == wanted:
				difficulty = i
	TranslationServer.set_locale(LANGUAGES[language])


static func step_pet(step: int) -> void:
	pet = posmod(pet + step, PETS.size())
	_save()


## Next (+1) or previous (-1) color, going round.
static func step_cat(step: int) -> void:
	cat = posmod(cat + step, CATS.size())
	_save()


static func step_music(step: int) -> void:
	music = posmod(music + step, MUSIC_LEVELS.size())
	_save()


static func step_difficulty(step: int) -> void:
	difficulty = posmod(difficulty + step, DIFFICULTIES.size())
	_save()


static func step_language(step: int) -> void:
	language = posmod(language + step, LANGUAGES.size())
	TranslationServer.set_locale(LANGUAGES[language])
	_save()


static func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("game", "pet", PETS[pet][0])
	file.set_value("game", "cat", cat_folder())
	file.set_value("game", "music", music_percent())
	file.set_value("game", "language", LANGUAGES[language])
	file.set_value("game", "difficulty", DIFFICULTIES[difficulty][0])
	file.save(FILE_PATH)
