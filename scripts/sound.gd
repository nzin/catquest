extends Node
## Music and sound effects. An autoload called "Sound" (see project.godot), so the
## music keeps playing when a new level is loaded. The files come from
## tools/make_audio.py.

const LOUDEST_MUSIC_DB := -4.6    # the 60% default is -9 dB
const VOICES := 8                 # effects that can overlap

var _effects := {}
var _voices: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _themes := {}                 # the tunes of the levels, by file name
var _fanfare: AudioStreamPlayer
var _next_voice := 0
var _music_off := false


func _ready() -> void:
	Settings.load_file()
	process_mode = Node.PROCESS_MODE_ALWAYS    # the music goes on in the menu

	for tune in ["music", "cave_music"]:
		var theme: AudioStreamWAV = load("res://audio/%s.wav" % tune)
		theme.loop_mode = AudioStreamWAV.LOOP_FORWARD
		theme.loop_begin = 0
		theme.loop_end = roundi(theme.get_length() * theme.mix_rate)
		_themes[tune] = theme
	_music = _add_player(_themes.music)
	_fanfare = _add_player(load("res://audio/victory.wav"))
	_apply_music_volume()

	for effect in ["jump", "land", "coin", "meow", "bark", "splash", "chest", "bite", "life",
			"lever", "gate", "key", "crumble", "shatter", "bounce", "boom", "roar", "growl"]:
		_effects[effect] = load("res://audio/%s.wav" % effect)
	for i in VOICES:
		_voices.append(_add_player(null))


# Stop everything on quit, so Godot does not report sounds still in use.
func _exit_tree() -> void:
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	_effects.clear()
	_themes.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_music"):
		_music_off = not _music_off
		_apply_music_volume()


func play(effect: String, volume_db := 0.0) -> void:
	var player := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	player.stream = _effects[effect]
	player.volume_db = volume_db
	player.play()


## What the pet says.
func cry(volume_db := 0.0) -> void:
	play("bark" if Settings.is_dog() else "meow", volume_db)


## The volume was picked in the menu: it also ends a mute.
func music_level_changed() -> void:
	_music_off = false
	_apply_music_volume()


## Called when a level starts, with its tune. Does nothing if already playing it.
func start_music(tune := "music") -> void:
	_fanfare.stop()
	if _music.stream != _themes[tune]:
		_music.stream = _themes[tune]
		_music.play()
	elif not _music.playing:
		_music.play()


## The level is won: the fanfare replaces the music.
func victory() -> void:
	_music.stop()
	_fanfare.play()


# Muted rather than stopped, so the music can come back at any time.
func _apply_music_volume() -> void:
	var level := 0.0 if _music_off else Settings.music_percent() / 100.0
	var db := LOUDEST_MUSIC_DB + linear_to_db(level) if level > 0 else -80.0
	_music.volume_db = db
	_fanfare.volume_db = db + 5 if level > 0 else -80.0


func _add_player(stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	return player
