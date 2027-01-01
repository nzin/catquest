class_name StoryLevel
extends Node2D
## A level that builds and runs itself, with its own camera: the Jungle and the
## Mine, the Last Cart and the Pirate Isles. Main asks what is below.

signal told(key: String)       # something to say on screen
signal coins_changed
signal coins_lost(count: int)
signal extra_life

var cat: Cat
var spawn: Vector2


## Called by Main once the cat exists.
func give(player: Cat) -> void:
	cat = player


func spiders() -> Array[Spider]:
	return []


func hurts(_body: Rect2) -> bool:
	return false


func fell(_at: Vector2) -> bool:
	return false


func checkpoint(_at: Vector2, current: Vector2) -> Vector2:
	return current


## After a death.
func reset() -> void:
	pass


## The cat has just been put down on a floor.
func reset_view() -> void:
	pass


func move_view(_delta: float) -> void:
	pass


func view_at() -> Vector2:
	return cat.position


func view_zoom() -> float:
	return 1.0


## Coins taken on a ride not yet ended.
func riding_coins() -> int:
	return 0


## Is the level won already, though its end is still to be seen?
func clock_stopped() -> bool:
	return false


## What to add to the line of keys.
func help_key() -> String:
	return "HELP_JUNGLE"
