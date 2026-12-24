# CatQuest. "make" shows the targets, "make run" builds and starts the game.

# The .NET build of Godot 4.8 (the standard build cannot run C#).
# Override with: make run GODOT=/path/to/godot
GODOT ?= $(HOME)/Downloads/godot-4.8-dotnet/Godot_mono.app/Contents/MacOS/Godot
DOTNET ?= dotnet
PYTHON ?= python3

# make run SEED=1234   replays a level
# make art CAT=orange_cat   changes the cat
SEED ?=
CAT ?= white_cat

IMPORT_STAMP := .godot/imported.stamp
RESOURCES := $(shell find art audio -type f ! -name '*.import' 2>/dev/null)

.DEFAULT_GOAL := help
.PHONY: help build import run editor audio art clean check-godot

help:
	@echo "make run      build and start the game  (SEED=1234 to replay a level)"
	@echo "make build    compile the C# code"
	@echo "make editor   open the project in the Godot editor"
	@echo "make audio    regenerate music and sound effects"
	@echo "make art      copy the artwork again  (CAT=orange_cat for another cat)"
	@echo "make clean    remove build output and the import cache"

check-godot:
	@test -x "$(GODOT)" || { echo "Godot not found at $(GODOT)"; \
		echo "Set it with: make run GODOT=/path/to/godot-dotnet"; exit 1; }

build:
	$(DOTNET) build CatQuest.csproj

# Godot must import images and sounds once before the game can load them.
import: $(IMPORT_STAMP)

$(IMPORT_STAMP): $(RESOURCES) project.godot | build check-godot
	"$(GODOT)" --headless --path . --import
	@touch $@

run: check-godot build import
	"$(GODOT)" --path . $(if $(SEED),-- --seed=$(SEED))

editor: check-godot build
	"$(GODOT)" --path . --editor

audio:
	$(PYTHON) tools/make_audio.py

art:
	tools/import_art.sh $(CAT)

clean:
	rm -rf .godot
