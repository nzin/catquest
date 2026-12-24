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

WEB_DIR := build/web
IMPORT_STAMP := .godot/imported.stamp
RESOURCES := $(shell find art audio i18n scenes scripts -type f ! -name '*.import' ! -name '*.translation' ! -name '*.uid' 2>/dev/null)

.DEFAULT_GOAL := help
.PHONY: help import run editor web serve audio art clean check-godot

help:
	@echo "make run      start the game  (START_LEVEL=2, SEED=1234 to replay a map)"
	@echo "make web      build the web version (WebAssembly) into $(WEB_DIR)/"
	@echo "make serve    build it and serve it on http://localhost:$(PORT)"
	@echo "make editor   open the project in the Godot editor"
	@echo "make audio    regenerate music and sound effects"
	@echo "make art      copy the artwork again from assets/"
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

audio:
	$(PYTHON) tools/make_audio.py

art:
	tools/import_art.sh

clean:
	rm -rf .godot build
