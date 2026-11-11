extends Node
## Root scene. The island (sanctuary, town and wilds on one map) lives under
## World and is rebuilt each morning; the HUD stays put.

const ISLAND: String = "res://scenes/island/island.tscn"

@onready var world: Node2D = $World
@onready var hud: CanvasLayer = $HUD

var _light: CanvasModulate


func _ready() -> void:
	Events.morning_started.connect(_on_morning_started)
	# The day's light tints the world but not the HUD, which is on its own layer.
	_light = CanvasModulate.new()
	add_child(_light)
	var dial: DayDial = DayDial.new()
	hud.add_child(dial)
	hud.move_child(dial, 0)
	var tokens: TokenCounter = TokenCounter.new()
	hud.add_child(tokens)
	hud.move_child(tokens, 1)
	hud.add_child(RequestCard.new())
	hud.add_child(PostcardCard.new())
	hud.add_child(AnimalCard.new())
	show_world(ISLAND)


func _process(_delta: float) -> void:
	_light.color = DayClock.light()


func show_world(scene_path: String) -> void:
	for child: Node in world.get_children():
		# Out of the tree at once, so group lookups never find the old scene.
		world.remove_child(child)
		child.queue_free()
	var scene: PackedScene = load(scene_path)
	world.add_child(scene.instantiate())


## A fresh island for the new day: needs re-rolled, colours updated, new
## hiding places. Anyone still out in the wagon comes home first.
func _on_morning_started(_day: int) -> void:
	var island: Island = world.get_child(0) as Island if world.get_child_count() > 0 else null
	if island:
		island.bring_everyone_home()
	show_world.call_deferred(ISLAND)
