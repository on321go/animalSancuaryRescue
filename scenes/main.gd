extends Node
## Root scene. The island (sanctuary, town and wilds on one map) lives under
## World and is rebuilt each morning; the HUD stays put. Also decides when
## the game is saved: at bedtime, after an adoption, every so often, and
## whenever the app is closed or put in the background.

const ISLAND: String = "res://scenes/island/island.tscn"
const AUTOSAVE_SECONDS: float = 20.0

@onready var world: Node2D = $World
@onready var hud: CanvasLayer = $HUD

var _light: CanvasModulate
var _autosave: float = AUTOSAVE_SECONDS


func _ready() -> void:
	Events.morning_started.connect(_on_morning_started)
	# The day's light tints the world but not the HUD, which is on its own layer.
	_light = CanvasModulate.new()
	add_child(_light)
	var dial: DayDial = DayDial.new()
	hud.add_child(dial)
	hud.move_child(dial, 0)
	var mini_map: MiniMap = MiniMap.new()
	hud.add_child(mini_map)
	hud.move_child(mini_map, 1)
	var tokens: TokenCounter = TokenCounter.new()
	hud.add_child(tokens)
	hud.move_child(tokens, 1)
	hud.add_child(RequestCard.new())
	hud.add_child(PostcardCard.new())
	hud.add_child(AnimalCard.new())
	# Settings: a gear at the top left, after the hearts and the counts,
	# opens the card.
	var settings: SettingsCard = SettingsCard.new()
	hud.add_child(settings)
	var gear: IconButton = IconButton.new()
	gear.icon = &"gear"
	gear.custom_minimum_size = Vector2(80, 80)
	gear.size = Vector2(80, 80)
	gear.position = Vector2(12, 6)
	gear.pressed.connect(settings.open)
	hud.add_child(gear)
	hud.move_child(gear, 2)
	# Her health as hearts where the gear was; the gear follows the counts.
	tokens.gear = gear
	var hearts: HealthHearts = HealthHearts.new()
	hud.add_child(hearts)
	hud.move_child(hearts, 2)
	Events.helpers_changed.connect(save_game)
	var bag_card: BagCard = BagCard.new()
	hud.add_child(bag_card)
	hud.add_child(ShedCard.new())
	hud.add_child(ShopCard.new())
	hud.add_child(LandCard.new())
	hud.add_child(HomeCard.new())
	var arrange: HomeArrange = HomeArrange.new()
	hud.add_child(arrange)
	hud.move_child(arrange, 3)
	hud.add_child(StoreCard.new())
	hud.add_child(RoomCard.new())
	hud.add_child(CropRow.new())
	hud.add_child(BuyCelebration.new())
	hud.add_child(JourneyNote.new())
	hud.add_child(BearWarning.new())
	hud.add_child(ClassCard.new())
	Events.class_learned.connect(func(_which: StringName) -> void: save_game())
	hud.add_child(ElderTraining.new())
	Events.training_finished.connect(save_game)
	Events.dens_marked.connect(save_game)
	Events.den_found.connect(func(_which: StringName) -> void: save_game())
	Events.den_cleared.connect(func(_which: StringName) -> void: save_game())
	hud.add_child(FoundPlanCard.new())
	Events.plan_found.connect(func(_plan: StringName) -> void: save_game())
	Events.land_bought.connect(save_game)
	Events.home_bought.connect(save_game)
	Events.furniture_bought.connect(func(_id: StringName) -> void: save_game())
	Events.furniture_moved.connect(func(_id: StringName) -> void: save_game())
	Events.room_bought.connect(save_game)
	Events.plan_bought.connect(func(_plan: StringName) -> void: save_game())
	var build: BuildMode = BuildMode.new()
	build.closed.connect(save_game)
	hud.add_child(build)
	var bag: BagButton = BagButton.new()
	bag.pressed.connect(bag_card.open)
	hud.add_child(bag)
	hud.move_child(bag, 3)
	# The joystick, under every button and card. It shows only when chosen.
	var stick: MoveStick = MoveStick.new()
	hud.add_child(stick)
	hud.move_child(stick, 0)
	# Rain falls across the view under everything in the HUD.
	var rain: RainStreaks = RainStreaks.new()
	hud.add_child(rain)
	hud.move_child(rain, 0)
	# A learned class's power buttons, and in a debug build the attack test
	# (switched on from the settings): over the rain and the joystick, under
	# every button and card.
	var attack_test: AttackTest = AttackTest.new()
	hud.add_child(attack_test)
	hud.move_child(attack_test, 2)
	# A storm's lightning and gusts: over the world and under the HUD, on a
	# layer of their own that the day's light does not dim.
	var sky: CanvasLayer = CanvasLayer.new()
	sky.name = &"Sky"
	sky.layer = 1
	sky.follow_viewport_enabled = true
	add_child(sky)
	sky.add_child(StormFx.new())
	hud.layer = 2
	Events.storm_broke.connect(save_game)
	Events.day_ended.connect(func(_day: int) -> void: save_game())
	Events.pal_kept.connect(func(_uid: String) -> void: save_game())
	Events.pal_along_changed.connect(func(_uid: String) -> void: save_game())
	Events.pal_cheered.connect(func(_uid: String) -> void: save_game())
	Events.cart_built.connect(func(_cart: int) -> void: save_game())
	Events.adoption_completed.connect(
		func(_uid: String, _adopter: StringName, _grade: int) -> void: save_game()
	)
	# Carry on from a saved game if there is one, behind a title card that
	# also offers a fresh start.
	var resumed: bool = SaveSystem.load_game()
	show_world(ISLAND)
	if resumed:
		var title: TitleCard = TitleCard.new()
		title.new_game_chosen.connect(_start_new_game)
		# A save already past a level or a phase has its celebration now.
		title.closed.connect(func() -> void:
			GameState.celebrate_owed()
			save_game()
		)
		hud.add_child(title)


func _process(delta: float) -> void:
	# Rain dims the light outdoors; a room is as light as it ever is.
	var island: Island = _island()
	# A den's boss room has its own light, by day and by night alike.
	if island and island.in_den():
		_light.color = DenRoom.LIGHT
	else:
		_light.color = DayClock.light() if island and island.indoors() else DayClock.light() * Weather.light()
	_autosave -= delta
	if _autosave <= 0.0:
		save_game()


func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_WM_CLOSE_REQUEST
		or what == NOTIFICATION_APPLICATION_PAUSED
		or what == NOTIFICATION_WM_GO_BACK_REQUEST
	):
		save_game()


func save_game() -> void:
	_autosave = AUTOSAVE_SECONDS
	var island: Island = _island()
	SaveSystem.save(island.friends_not_home() if island else [])


func _start_new_game() -> void:
	SaveSystem.delete()
	GameState.reset()
	DayClock.reset()
	Weather.reset()
	show_world(ISLAND)
	save_game()


func _island() -> Island:
	return world.get_child(0) as Island if world != null and world.get_child_count() > 0 else null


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
	var island: Island = _island()
	if island:
		island.bring_everyone_home()
	show_world.call_deferred(ISLAND)
