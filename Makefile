# Cat Quest, GDScript version. "make" shows the targets.
# (The C# version lives on the other branches: run "make clean" after switching.)

# The standard Godot 4.8 (not the .NET build). Override with: make run GODOT=/path/to/godot
GODOT ?= /Applications/Godot.app/Contents/MacOS/Godot
PYTHON ?= python3

# make run SEED=1234     replays a map
# make run START_LEVEL=2 starts at level 2 (the environment variable works too)
# make serve PORT=9000   serves the web version on another port
SEED ?=
PORT ?= 8000
JOBS ?= 6
MAZES ?= 40
JUNGLES ?= 6
ESCAPES ?= 4
SPEED ?=

WEB_DIR := build/web
IMPORT_STAMP := .godot/imported.stamp
RESOURCES := $(shell find art audio i18n scenes scripts -type f ! -name '*.import' ! -name '*.translation' ! -name '*.uid' 2>/dev/null)

.DEFAULT_GOAL := help
.PHONY: help import run editor web serve audio art splash rooms check-rooms check-maze check-jungle cart check-cart check-escape isles check-isles quest check-quest clean check-godot

help:
	@echo "make run      start the game  (START_LEVEL=2, SEED=1234 to replay a map)"
	@echo "make web      build the web version (WebAssembly) into $(WEB_DIR)/"
	@echo "make serve    build it and serve it on http://localhost:$(PORT)"
	@echo "make editor   open the project in the Godot editor"
	@echo "make audio    regenerate music and sound effects"
	@echo "make rooms    draw and verify a new list of rooms for levels 6 and 7"
	@echo "make check-rooms  play through the listed rooms again"
	@echo "make check-maze   check the passages of many mazes, and play some (MAZES=40)"
	@echo "make check-jungle  play many maps of level 9 (JUNGLES=6)"
	@echo "make check-escape  play many maps of level 10 (ESCAPES=4)"
	@echo "make cart     ride the mine cart of level 9 on its own (SPEED=600)"
	@echo "make check-cart   check the mine cart ride and play it"
	@echo "make isles    start the game at level 11, the Pirate Isles"
	@echo "make check-isles  play level 11 by its keys"
	@echo "make quest    start the game at level 12, the Captain's Treasure"
	@echo "make check-quest  play level 12 by its keys"
	@echo "make art      copy the artwork again from assets/"
	@echo "make splash   draw the splash screen again (art/splash.png)"
	@echo "make clean    remove build output and the import cache"

check-godot:
	@test -x "$(GODOT)" || { echo "Godot not found at $(GODOT)"; \
		echo "Set it with: make run GODOT=/path/to/godot"; exit 1; }

# Godot must import images and sounds once before the game can load them.
import: $(IMPORT_STAMP)

$(IMPORT_STAMP): $(RESOURCES) project.godot | check-godot
	@# Godot 4.8 can crash now and then while importing: try a second time.
	"$(GODOT)" --headless --path . --import || \
		{ echo "Import failed, trying once more..."; "$(GODOT)" --headless --path . --import; }
	@touch $@

run: check-godot import
	"$(GODOT)" --path . $(if $(SEED),-- --seed=$(SEED))

editor: check-godot
	"$(GODOT)" --path . --editor

# Needs the web export templates of the same Godot version
# (in the editor: Editor > Manage Export Templates).
# The .gdignore stops Godot from importing its own output.
web: check-godot import
	@mkdir -p $(WEB_DIR)
	@touch build/.gdignore
	"$(GODOT)" --headless --path . --export-release Web $(WEB_DIR)/index.html
	@test -f $(WEB_DIR)/index.wasm || { echo "Web export failed: see the messages above."; exit 1; }
	@echo "Web version built in $(WEB_DIR)/"

serve: web
	@echo "Open http://localhost:$(PORT)  (Ctrl+C to stop)"
	$(PYTHON) -m http.server $(PORT) --bind 127.0.0.1 --directory $(WEB_DIR)

# The generated rooms of levels 6 and 7: see tools/rooms.gd.
rooms: check-godot import
	"$(GODOT)" --headless --path . -s tools/rooms.gd -- build
	$(MAKE) check-rooms

# The list is shared between several games at once: make check-rooms JOBS=2
check-rooms: check-godot import
	@pids=""; part=0; while [ $$part -lt $(JOBS) ]; do \
		"$(GODOT)" --headless --fixed-fps 60 --path . -s tools/rooms.gd -- play $$part $(JOBS) & \
		pids="$$pids $$!"; part=$$((part + 1)); \
	done; \
	failed=0; for pid in $$pids; do wait $$pid || failed=1; done; \
	test $$failed = 0 || { echo "Some rooms failed: see FAILED above."; exit 1; }

# The mazes of levels 7 and 8: see tools/maze.gd. Five times as many mazes are checked
# as are played.
CHECKED = $(shell expr $(MAZES) \* 5)
check-maze: check-godot import
	"$(GODOT)" --headless --path . -s tools/maze.gd -- check $(CHECKED) 7
	"$(GODOT)" --headless --path . -s tools/maze.gd -- check $(CHECKED) 8
	"$(GODOT)" --headless --path . -s tools/maze.gd -- check $(CHECKED) 9
	"$(GODOT)" --headless --fixed-fps 60 --path . -s tools/maze.gd -- play $(MAZES) 7
	"$(GODOT)" --headless --fixed-fps 60 --path . -s tools/maze.gd -- play $(MAZES) 8

# Level 9, played by its keys: see tools/jungle.gd.
check-jungle: check-godot import
	"$(GODOT)" --headless --fixed-fps 60 --path . -s tools/jungle.gd -- $(JUNGLES)

# Level 10, played by its keys: see tools/escape.gd.
check-escape: check-godot import
	"$(GODOT)" --headless --fixed-fps 60 --path . -s tools/escape.gd -- $(ESCAPES)

# The mine cart ride of level 9, on its own.
cart: check-godot import
	"$(GODOT)" --path . res://scenes/CartTrial.tscn $(if $(SPEED),-- --speed=$(SPEED))

check-cart: check-godot import
	"$(GODOT)" --headless --fixed-fps 60 --path . -s tools/cart.gd

# Level 11, the Pirate Isles.
isles: check-godot import
	START_LEVEL=11 "$(GODOT)" --path .

check-isles: check-godot import
	"$(GODOT)" --headless --fixed-fps 60 --path . -s tools/isles.gd

# Level 12, the Captain's Treasure.
quest: check-godot import
	START_LEVEL=12 "$(GODOT)" --path .

check-quest: check-godot import
	"$(GODOT)" --headless --fixed-fps 60 --path . -s tools/quest.gd

audio:
	$(PYTHON) tools/make_audio.py

art:
	tools/import_art.sh
	$(PYTHON) tools/make_portraits.py    # needs Pillow

# The first picture of the intro (scripts/intro.gd), shown while the game loads.
splash: check-godot import
	"$(GODOT)" --path . --windowed -s tools/make_splash.gd

clean:
	rm -rf .godot build
