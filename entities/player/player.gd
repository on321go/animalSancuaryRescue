class_name Player
extends Node2D
## Tap (or click) to walk along a grid path. A controller stick or the
## arrow keys move directly, and so does the joystick on the screen
## (MoveStick) for players who chose it in the settings. Logic only; the look
## lives in the Visual child.

## Holding a finger down this long switches from tap-to-walk to steering.
const HOLD_TO_STEER_DELAY: float = 0.22

@export var speed: float = 280.0

@export_group("Actions")
## Sitting and humming reach a wild animal within this many cells.
@export var action_range_cells: float = 5.0
## Seconds before the same action can be used again.
@export var action_cooldown: float = 10.0
## All actions are locked this long after any one, so reactions can be seen.
@export var action_pause: float = 2.0
## Seconds before the shovel can be banged again, and how long a bang holds
## the player still.
@export var bang_cooldown: float = 1.5
@export var bang_pause: float = 0.5
## Seconds before the pals can be called again in a bear's or a wolf's
## visit, the seconds when they were called at anything else (the attack
## test's stand-in animal, the undead later), and the seconds between one pal
## setting off and the next.
@export var call_cooldown: float = 12.0
@export var call_cooldown_short: float = 2.0
@export var call_gap: float = 0.5

## Keys for the two bear moves' cooldowns, beside the befriending actions'.
const BANG: int = -1
const THROW: int = -2
const CALL: int = -3
## With no bear or wolf out, the pals can be called at a target this near the
## player, in cells.
const CALL_CELLS: float = 12.0

## Off while a full-screen card is open.
var input_enabled: bool = true:
	set(value):
		input_enabled = value
		if not value:
			stop()
			_pointer_down = false
			_steering = false

var _biome: Biome
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _target: Interactable
var _pointer_down: bool = false
var _pointer_screen: Vector2
var _hold_time: float = 0.0
var _steering: bool = false
var _vehicle: Wagon
var _cooldowns: Dictionary[int, float] = {}
## The wait the last call set, for the pie on its button.
var _call_wait: float = 12.0
var _action_lock: float = 0.0
var _face_x: float = 1.0

@onready var visual: PlayerVisual = $Visual
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	add_to_group(&"player")
	# Her pool of health, and its bar over her head.
	var pool: PlayerHealth = PlayerHealth.new()
	pool.name = &"Health"
	add_child(pool)
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()


## The game is pixel art, so the world is shown at a whole number of screen
## pixels to each of its own: 1, 2 or 3, whichever is nearest to what the
## screen's size asks for. The window's stretch gives the HUD its size and is
## rarely a whole number (about 1.6 on a phone), so the camera's zoom makes up
## the difference. A little more or less of the world shows than at 1280x720.
func _fit_view() -> void:
	var stretch: float = maxf(0.01, get_viewport().get_stretch_transform().get_scale().y)
	camera.zoom = Vector2.ONE * view_zoom(stretch)


## The zoom that brings a stretch to the nearest whole number, never under 1.
static func view_zoom(stretch: float) -> float:
	return maxf(1.0, roundf(stretch)) / stretch


func setup(biome: Biome) -> void:
	_biome = biome
	position = biome.cell_to_world(biome.nearest_walkable(biome.world_to_cell(position)))
	var rect: Rect2i = biome.pixel_rect()
	camera.limit_left = rect.position.x
	camera.limit_top = rect.position.y
	camera.limit_right = rect.end.x
	camera.limit_bottom = rect.end.y
	camera.reset_smoothing()


func _unhandled_input(event: InputEvent) -> void:
	# Touches arrive as mouse events through Godot's touch-to-mouse emulation.
	if not input_enabled:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		if not click.pressed:
			_pointer_down = false
			_steering = false
			return
		if MoveStick.on():
			use_at(click.position)
			return
		var world_pos: Vector2 = _screen_to_world(click.position)
		var hit: Interactable = _biome.interactable_at(world_pos) if _biome else null
		if hit:
			approach(hit)
		else:
			move_to(world_pos)
			_pointer_down = true
			_pointer_screen = click.position
			_hold_time = 0.0
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and _pointer_down:
		_pointer_screen = motion.position


## With the joystick a tap walks over to what is under it and uses it, as
## ever, but a tap on bare ground does nothing and a held finger never steers.
func use_at(screen_pos: Vector2) -> void:
	var hit: Interactable = _biome.interactable_at(_screen_to_world(screen_pos)) if _biome else null
	if hit:
		approach(hit)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos


func is_driving() -> bool:
	return _vehicle != null


## Get into the wagon. From now on the player's movement drives it.
func enter_vehicle(vehicle: Wagon) -> void:
	stop()
	_vehicle = vehicle
	vehicle.driver = self
	position = vehicle.position
	visual.visible = false


## Park the wagon where it is and step out beside it.
func exit_vehicle() -> void:
	if _vehicle == null:
		return
	var vehicle: Wagon = _vehicle
	stop()
	_vehicle = null
	vehicle.driver = null
	visual.visible = true
	position = _biome.cell_to_world(
		_biome.approach_cell(vehicle.position, vehicle.position + Vector2(0, Biome.CELL))
	)


func _current_speed() -> float:
	return _vehicle.current_speed() if _vehicle else speed


func move_to(world_pos: Vector2) -> void:
	if _biome == null:
		return
	_clear_target()
	_path = _biome.find_path(position, world_pos)
	_path_index = 0
	if not _path.is_empty():
		_biome.tap_marker.show_at(_path[_path.size() - 1])


## Walk next to an interactable, then use it.
func approach(target: Interactable) -> void:
	if _biome == null:
		return
	if _vehicle:
		# Tapping the wagon parks it. Tapping anything else also means getting
		# out first: animals and signs are for people on foot.
		var was_vehicle: bool = target == _vehicle
		exit_vehicle()
		if was_vehicle:
			return
	_clear_target()
	_target = target
	target.highlighted = true
	target.on_targeted()
	var cells: int = target.standoff_cells()
	var cell: Vector2i
	if cells <= 1:
		cell = _biome.approach_cell(target.global_position, position)
	elif position.distance_to(target.global_position) <= cells * Biome.CELL + 8.0:
		# Already at a respectful distance: stay put.
		cell = _biome.world_to_cell(position)
	else:
		cell = _biome.standoff_cell(target.global_position, position, cells)
	_path = _biome.find_path(position, _biome.cell_to_world(cell))
	_path_index = 0


## The wild animal that sitting or humming would reach right now, or null.
func target_animal() -> Animal:
	if _biome == null:
		return null
	return _biome.nearest_wild_animal(position, action_range_cells * Biome.CELL)


## False in places with nothing wild to befriend, such as the sanctuary.
func actions_allowed() -> bool:
	return _biome != null and _biome.actions_allowed_at(position)


## True when this action's button should be live.
func can_use(action: TrustEncounter.Action) -> bool:
	if not input_enabled or _vehicle != null or _action_lock > 0.0:
		return false
	if _cooldowns.get(action, 0.0) > 0.0:
		return false
	if action == TrustEncounter.Action.BERRY:
		return GameState.berries > 0
	# A carrot can be put down anywhere. Sitting and humming need an audience.
	return action == TrustEncounter.Action.TREAT or target_animal() != null


## 1 = just used, 0 = ready again.
func cooldown_ratio(action: TrustEncounter.Action) -> float:
	return clampf(_cooldowns.get(action, 0.0) / action_cooldown, 0.0, 1.0)


## Sit, hum, or offer a carrot. Called by the action bar.
func perform_action(action: TrustEncounter.Action) -> void:
	var animal: Animal = target_animal()
	_cooldowns[action] = action_cooldown
	_action_lock = action_pause
	var toward: Vector2 = animal.position if animal else position + Vector2(_face_x, 0)
	show_action(action, toward)
	if action == TrustEncounter.Action.BERRY:
		GameState.berries -= 1
	elif action == TrustEncounter.Action.TREAT:
		GameState.use_carrot()
	if not TrustEncounter.is_food(action):
		animal.receive_action(action)
	elif animal and animal.will_hand_feed():
		animal.receive_action(action)
	else:
		# Too nervous (or nobody about): the food goes on the ground, a
		# step in front of the player.
		_biome.place_food(position + (toward - position).normalized() * Biome.CELL, action)


# --- A bear about: Bang and Carrot ------------------------------------------


## The bear that is about and can still be scared or fed, or null: none, or
## the player is driving or indoors.
func bear() -> Bear:
	if _vehicle != null or _biome == null:
		return null
	var island: Island = _biome as Island
	if island and island.under_roof():
		return null
	for node: Node in get_tree().get_nodes_in_group(&"bear"):
		var found: Bear = node as Bear
		if found and found.is_about():
			return found
	return null


func _bear_move_free(key: int) -> bool:
	return input_enabled and _vehicle == null and _action_lock <= 0.0 and _cooldowns.get(key, 0.0) <= 0.0 and bear() != null


## The shovel is needed for a bang.
func can_bang() -> bool:
	return GameState.has_shovel and _bear_move_free(BANG)


func can_throw() -> bool:
	return _bear_move_free(THROW) and not bear().has_carrot


## The pals that would answer a call just now, in the order they go.
func pals_to_call() -> Array[Pal]:
	var found: Array[Pal] = []
	for node: Node in get_tree().get_nodes_in_group(&"pal"):
		var pal: Pal = node as Pal
		if pal and not pal.is_queued_for_deletion() and pal.can_charge():
			found.append(pal)
	found.sort_custom(func(a: Pal, b: Pal) -> bool: return int(a.record.get("pal_spot", 0)) < int(b.record.get("pal_spot", 0)))
	return found


## True while any pal from the last call has still to make its noise:
## waiting its turn, running in or making it. One trotting home afterwards
## does not count; it can be called again from where it is.
func pals_charging() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"pal"):
		var pal: Pal = node as Pal
		if pal and pal.charging != Pal.Charge.NONE and pal.charging != Pal.Charge.BACK:
			return true
	return false


## What the pals would be called at just now, or null. A bear or a wolf that
## is out comes first, from any distance. Otherwise the nearest thing in the
## group "call_target" that is about, within CALL_CELLS: the attack test's
## stand-in animal now, the undead later. A target has a place and answers
## is_about() and hear_charge(from).
func call_target() -> Node2D:
	var found: Bear = bear()
	if found != null:
		return found
	if _vehicle != null or _biome == null:
		return null
	var island: Island = _biome as Island
	if island and island.indoors():
		return null
	var best: Node2D = null
	var best_away: float = CALL_CELLS * Biome.CELL
	for node: Node in get_tree().get_nodes_in_group(&"call_target"):
		var target: Node2D = node as Node2D
		if target == null or target is Bear or target.is_queued_for_deletion() or not (target.call(&"is_about") as bool):
			continue
		var away: float = target.position.distance_to(position)
		if away <= best_away:
			best = target
			best_away = away
	return best


## The pals can be called at a bear or a wolf that is out, from anywhere
## outdoors on foot, or at another target near the player: they run to it.
## It does not hold the player still.
func can_call() -> bool:
	return input_enabled and _vehicle == null and _cooldowns.get(CALL, 0.0) <= 0.0 and call_target() != null and not pals_charging() and not pals_to_call().is_empty()


## Call the pals: each in turn charges the target and makes its noise, which
## takes a part of its ring. Returns how many set off.
func call_pals() -> int:
	var found: Node2D = call_target()
	var pals: Array[Pal] = pals_to_call()
	if found == null or pals.is_empty():
		return 0
	# The wait is the visit's long one at a bear or a wolf, the short one at
	# anything else.
	_call_wait = call_cooldown if found is Bear else call_cooldown_short
	_cooldowns[CALL] = _call_wait
	visual.face(found.position.x - position.x)
	for i: int in pals.size():
		pals[i].charge(found, i * call_gap)
	return pals.size()


## 1 = just used, 0 = ready again.
func bear_cooldown_ratio(key: int) -> float:
	if key == CALL:
		return clampf(_cooldowns.get(key, 0.0) / _call_wait, 0.0, 1.0)
	return clampf(_cooldowns.get(key, 0.0) / (bang_cooldown if key == BANG or GameState.wolf_about else action_cooldown), 0.0, 1.0)


## Bang the shovel on the ground and yell. True if the bear was in range.
func bang() -> bool:
	var found: Bear = bear()
	_cooldowns[BANG] = bang_cooldown
	_action_lock = bang_pause
	stop()
	_steering = false
	visual.face(found.position.x - position.x)
	visual.play_pose(&"bang")
	get_tree().create_timer(bang_pause).timeout.connect(visual.end_pose.bind(&"bang"))
	if not found.in_reach(position):
		return false
	# Each pal along and near the bear hops with the bang, for show: what a
	# pal takes off the ring, it takes by charging when called.
	for node: Node in get_tree().get_nodes_in_group(&"pal"):
		var pal: Pal = node as Pal
		if pal:
			pal.join_bang(found)
	return found.hear_bang(position)


## Throw a carrot the bear's way: it aims itself. It costs one from the stock.
func throw_carrot() -> void:
	var found: Bear = bear()
	_cooldowns[THROW] = action_cooldown
	_action_lock = bang_pause
	if found.throw_carrot(position):
		GameState.use_carrot()
		reach(found.position, bang_pause)


## A wolf is about and the player is outdoors on foot: food can be laid for
## it from the howl on, before it has walked out.
func wolf_time() -> bool:
	if not GameState.wolf_about or _vehicle != null or _biome == null:
		return false
	var island: Island = _biome as Island
	return not (island and island.under_roof())


func can_lay() -> bool:
	return wolf_time() and input_enabled and _action_lock <= 0.0 and _cooldowns.get(THROW, 0.0) <= 0.0 and GameState.can_lay_lure()


## Lay an egg from the bag on the ground at the player's feet, as a lure.
func lay_lure() -> void:
	if not GameState.lay_lure():
		return
	_cooldowns[THROW] = bang_cooldown
	_action_lock = bang_pause
	stop()
	_steering = false
	var lure: Lure = Lure.new()
	lure.position = position + Vector2(0, 6)
	_biome.entities.add_child(lure)
	reach(lure.position, bang_pause)


## Show what the player is doing for an animal, facing it.
func show_action(action: TrustEncounter.Action, toward: Vector2) -> void:
	stop()
	_steering = false
	visual.face(toward.x - position.x)
	match action:
		TrustEncounter.Action.WAIT:
			visual.play_pose(&"sit")
		TrustEncounter.Action.TREAT:
			visual.play_pose(&"offer")
		TrustEncounter.Action.BERRY:
			visual.play_pose(&"offer_berry")
		TrustEncounter.Action.HUM:
			visual.play_pose(&"hum")


## Reach a hand out towards something for a moment: a hello, or picking.
## With another pose (say "offer_berry") the hand holds that out instead.
func reach(toward: Vector2, seconds: float = 0.8, pose: StringName = &"reach") -> void:
	stop()
	_steering = false
	visual.face(toward.x - position.x)
	visual.play_pose(pose)
	get_tree().create_timer(seconds).timeout.connect(visual.end_pose.bind(pose))


func clear_action() -> void:
	visual.play_pose(&"")


func stop() -> void:
	_clear_target()
	_path = PackedVector2Array()
	_path_index = 0


func _clear_target() -> void:
	if is_instance_valid(_target):
		_target.highlighted = false
		_target.on_untargeted()
	_target = null


func _arrive() -> void:
	var target: Interactable = _target
	_target = null
	if is_instance_valid(target) and target.is_inside_tree():
		target.interact(self)


func _process(delta: float) -> void:
	_action_lock -= delta
	for action: int in _cooldowns:
		_cooldowns[action] = maxf(0.0, _cooldowns[action] - delta)
	var stick: Vector2 = Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	if stick == Vector2.ZERO:
		stick = MoveStick.push
	if not input_enabled:
		stick = Vector2.ZERO
	var before: Vector2 = position
	_update_hold(delta)
	if stick != Vector2.ZERO:
		stop()
		_move_direct(stick * _current_speed() * delta)
	elif _steering:
		var to_finger: Vector2 = _screen_to_world(_pointer_screen) - position
		if to_finger.length() > 14.0:
			_move_direct(to_finger.normalized() * _current_speed() * delta)
	else:
		_follow_path(_current_speed() * delta)
	visual.set_motion(position - before)
	if absf(position.x - before.x) > 0.01:
		_face_x = signf(position.x - before.x)
	if _vehicle:
		_vehicle.driven_to(position, position.distance_to(before))
	# Last, so a pose started by the interaction is not wiped by this frame's
	# final step of walking.
	if _target and _path.size() <= _path_index and stick == Vector2.ZERO and not _steering:
		_arrive()


func _update_hold(delta: float) -> void:
	if not _pointer_down:
		return
	# The release can be missed if the finger lifts over a UI control.
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_pointer_down = false
		_steering = false
		return
	_hold_time += delta
	if not _steering and _hold_time >= HOLD_TO_STEER_DELAY:
		_steering = true
		stop()


func _follow_path(step: float) -> void:
	while step > 0.0 and _path_index < _path.size():
		var target: Vector2 = _path[_path_index]
		var distance: float = position.distance_to(target)
		if distance <= step:
			position = target
			step -= distance
			_path_index += 1
		else:
			position = position.move_toward(target, step)
			step = 0.0


func _move_direct(motion: Vector2) -> void:
	if _biome == null:
		return
	# Try the full move, then slide along each axis.
	for attempt: Vector2 in [motion, Vector2(motion.x, 0), Vector2(0, motion.y)]:
		if attempt == Vector2.ZERO:
			continue
		var next: Vector2 = position + attempt
		if _biome.is_walkable(_biome.world_to_cell(next)):
			position = next
			return
