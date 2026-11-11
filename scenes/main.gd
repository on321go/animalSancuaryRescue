extends Node
## Root scene and scene router. Exactly one world scene (Sanctuary, a biome,
## later the Town) lives under World at a time; the HUD stays put.

const SANCTUARY: String = "res://scenes/sanctuary/sanctuary.tscn"
const MEADOW: String = "res://scenes/biomes/meadow.tscn"
const TOWN: String = "res://scenes/town/town.tscn"

@onready var world: Node2D = $World
@onready var hud: CanvasLayer = $HUD

var _light: CanvasModulate


func _ready() -> void:
	Events.trip_finished.connect(_on_trip_finished)
	Events.expedition_requested.connect(_on_expedition_requested)
	Events.morning_started.connect(_on_morning_started)
	Events.town_requested.connect(show_world.call_deferred.bind(TOWN))
	Events.home_requested.connect(show_world.call_deferred.bind(SANCTUARY))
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
	show_world(SANCTUARY)


func _process(_delta: float) -> void:
	_light.color = DayClock.light()


func show_world(scene_path: String) -> void:
	for child: Node in world.get_children():
		# Out of the tree at once, so group lookups never find the old scene.
		world.remove_child(child)
		child.queue_free()
	var scene: PackedScene = load(scene_path)
	world.add_child(scene.instantiate())


## Everyone riding in the wagon comes home and starts healing.
func _on_trip_finished(_rescued: int) -> void:
	var wagon: Wagon = get_tree().get_first_node_in_group(&"wagon") as Wagon
	if wagon:
		for rider: Animal in wagon.riders:
			GameState.add_rescued(rider.species, rider.identity)
	GameState.expeditions += 1
	show_world.call_deferred(SANCTUARY)


## A fresh sanctuary for the new day: needs re-rolled, colours updated.
func _on_morning_started(_day: int) -> void:
	show_world.call_deferred(SANCTUARY)


func _on_expedition_requested() -> void:
	if GameState.can_explore() != &"ok":
		return
	show_world.call_deferred(MEADOW)
