class_name AttackTest
extends Control
## The attack test, switched on and off (Design Bible: 'The attack test on
## the girl'). Debug builds only: main.gd adds this to the HUD in a debug
## build, and the settings' "Attack" test button flips `on`. Nothing of it is
## saved, and it is off at each start.
##
## While on: the player carries a PlayerAttack and the power's button sits at the lower right, with the
## pals' Call button up and to the left of it (Design Bible: 'The Call button
## in the test and the Whistling arrow's short wait'), and the shock trap's
## button left of it and a little lower (Design Bible: 'The shock trap, in
## place of the snap trap'). While a power's button aims, this draws the
## dimmed world and the dotted line the arrow will take, or the line to
## where the trap will land.
##
## It also keeps the power buttons for a player who has learned a class
## (GameState.learned_class), test or no test, in every build: she carries
## her PlayerAttack all the time, and the Hunter's arrow and trap, or the
## Mage's Ice, Wind and Blink, show in the same places while a bear or a
## wolf is out, beside the action bar's Bang, Carrot or Egg, and Call. The
## test itself (`on`) can only be switched on from a debug build's settings.
##
## And it keeps the elder's training ground (Design Bible: 'The elder's
## homestead'): from phase 2, in every build, three practice dummies stand
## in the fenced ground at her farm (put back each morning, when the island
## is rebuilt) with a stand-in animal beyond them (AnimalDummy, which can
## only be startled). A player with a class has her power buttons and Call
## while she is inside the fence. With the test on the dummies stand there
## in any phase.

static var on: bool = false
## A debug build's 'Powers: mine / all' (Design Bible: 'The training and her
## words (step B)'): with it set every power of the class has its button,
## whatever has been learned. Not saved, and off at each start.
static var all_powers: bool = false
## A Mage (the class learned) has the staff's bolt for the bow; Ice on the
## arrow's button, Wind on the trap's, and Blink on a third, straight above
## Ice (Design Bible: 'The Mage's powers on the test ground'). A Warrior has
## the sword's slash; Charge, Stomp and Sweep stand in the same three places,
## and the Hunter's dog has the third (Design Bible: 'The Hunter's dog, as
## decided'); so every class has three
## (Design Bible: 'The Warrior on the test ground'), and in a bear's or a
## wolf's visit too ('The Warrior in a bear's and a wolf's visit'). With no
## class the test ground is the Hunter's.

## The button's middle, in from the right edge (and the safe area) and up
## from the bottom: the joystick's place, mirrored.
const BUTTON_IN: float = 150.0
const BUTTON_UP: float = 170.0
## Call's middle from the power's: up and to the left.
const CALL_FROM: Vector2 = Vector2(-118.0, -96.0)
const CALL_SIDE: float = 108.0
## The shock trap's middle from the arrow's: left and a little lower, clear
## of the paw, and its size, the paw's.
const TRAP_FROM: Vector2 = Vector2(-150.0, 14.0)
const TRAP_SIDE: float = 108.0
## Blink's middle from Ice's: straight above, the paw's size.
const BLINK_FROM: Vector2 = Vector2(0.0, -130.0)
## Each dummy from the training ground's base (Island.TRAINING_BASE): [cells,
## cells it walks to each side].
const DUMMIES: Array[Array] = [
	[Vector2i(4, 2), 0.0],
	[Vector2i(8, -2), 2.5],
	[Vector2i(13, 2), 0.0],
]
## The stand-in animal, from the base: four cells east of the far dummy.
const ANIMAL: Vector2i = Vector2i(17, 0)
## The aim line: a square every so many screen pixels, in the joystick's big
## pixels.
const DOT: float = 6.0
const DOT_GAP: float = 18.0

var button: PowerButton
## The shock trap's button: the same kind, with its own power and wait.
var trap_button: PowerButton
## The third: the Mage's Blink, the Warrior's Sweep. Shown only for a class
## that has a third power.
var blink_button: PowerButton
## The pals' button: Player.call_pals, the action bar's Call by another door.
var call_button: ActionButton
var _for_island: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button = PowerButton.new()
	button.visible = false
	add_child(button)
	trap_button = PowerButton.new()
	trap_button.power = PlayerAttack.TRAP
	trap_button.scale = Vector2.ONE * (TRAP_SIDE / PowerButton.SIDE)
	trap_button.visible = false
	add_child(trap_button)
	blink_button = PowerButton.new()
	blink_button.power = PlayerAttack.BLINK
	blink_button.scale = Vector2.ONE * (TRAP_SIDE / PowerButton.SIDE)
	blink_button.visible = false
	add_child(blink_button)
	call_button = ActionButton.new()
	call_button.icon = &"call"
	call_button.custom_minimum_size = Vector2(CALL_SIDE, CALL_SIDE)
	call_button.size = Vector2(CALL_SIDE, CALL_SIDE)
	call_button.visible = false
	call_button.pressed.connect(_on_call_pressed)
	add_child(call_button)


func _on_call_pressed() -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player and player.can_call() and (on or (GameState.learned_class != &"" and at_ground(get_tree().get_first_node_in_group(&"island") as Island, player.position))):
		player.call_pals()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func attack() -> PlayerAttack:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	return player.get_node_or_null(^"Attack") as PlayerAttack if player else null


func _right_inset() -> float:
	for node: Node in get_parent().get_children():
		var arrange: HomeArrange = node as HomeArrange
		if arrange:
			return arrange.insets().y
	return 0.0


func _process(_delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	var learned: bool = GameState.learned_class != &""
	_keep_ground(island)
	# The Hunter's dog: at her side, at the sanctuary, or nowhere.
	Dog.keep(island)
	if not (on or learned) or player == null or island == null:
		_clear(player)
		return
	var carried: PlayerAttack = player.get_node_or_null(^"Attack") as PlayerAttack
	if carried == null:
		carried = PlayerAttack.new()
		carried.name = "Attack"
		player.add_child(carried)
	# A bear or a wolf is out: the action bar shows its row, Call among it.
	var visit: bool = player.bear() != null or player.wolf_time()
	# A Mage if that is the class learned; the Hunter otherwise.
	var as_mage: bool = GameState.learned_class == PlayerAttack.MAGE
	var as_warrior: bool = GameState.learned_class == PlayerAttack.WARRIOR
	carried.mage = as_mage
	carried.warrior = as_warrior
	player.visual.staff = as_mage
	player.visual.sword = as_warrior
	var first: StringName = PlayerAttack.CHARGE if as_warrior else PlayerAttack.ICE if as_mage else PlayerAttack.ARROW
	var second: StringName = PlayerAttack.STOMP if as_warrior else PlayerAttack.WIND if as_mage else PlayerAttack.TRAP
	# The Hunter's third is her dog (Design Bible: 'The Hunter's dog, as
	# decided'), in Blink's place.
	var third: StringName = PlayerAttack.SWEEP if as_warrior else PlayerAttack.BLINK if as_mage else PlayerAttack.DOG
	if button.power != first or blink_button.power != third:
		button.drop()
		trap_button.drop()
		blink_button.drop()
		button.power = first
		trap_button.power = second
		blink_button.power = third
	button.attack = carried
	trap_button.attack = carried
	blink_button.attack = carried
	# While one power aims, the other's button and the paw are put away, so
	# the drag has the corner to itself.
	# A class learned and the test off: her buttons show in a visit, and at
	# the elder's training ground.
	var training: bool = learned and not visit and at_ground(island, player.position)
	var shown: bool = player.input_enabled and not player.is_driving() and not island.indoors() and (on or visit or training)
	button.visible = shown and not trap_button.aiming and not blink_button.aiming
	# A power still locked has its button too, under a padlock.
	trap_button.locked_level = 0 if has_power(second) else GameState.power_level(second)
	blink_button.locked_level = 0 if has_power(third) else GameState.power_level(third)
	trap_button.visible = shown and not button.aiming and not blink_button.aiming
	blink_button.visible = shown and not button.aiming and not trap_button.aiming
	button.position = Vector2(size.x - _right_inset() - BUTTON_IN, size.y - BUTTON_UP) - button.size / 2.0
	trap_button.position = button.position + button.size / 2.0 + TRAP_FROM - trap_button.size * trap_button.scale / 2.0
	blink_button.position = button.position + button.size / 2.0 + BLINK_FROM - blink_button.size * blink_button.scale / 2.0
	# Call: its badge counts the player's pals, grey with none.
	call_button.visible = (on or training) and shown and not visit and not button.aiming and not trap_button.aiming and not blink_button.aiming
	call_button.position = button.position + button.size / 2.0 + CALL_FROM - call_button.size / 2.0
	call_button.cooldown = player.bear_cooldown_ratio(Player.CALL)
	call_button.count = GameState.pals().size()
	var locked: bool = not player.can_call()
	if call_button.disabled != locked:
		call_button.disabled = locked
		call_button.queue_redraw()
	call_button.modulate.a = 0.5 if locked else 1.0
	# While she aims, the bow is up and points where the drag points.
	if button.aiming and button.aim_direction() != Vector2.ZERO:
		if as_warrior:
			player.visual.face(button.aim_direction().x)
		else:
			player.visual.shoot(button.aim_direction(), 0.05)
	# While she aims the trap she turns the way it will go.
	if trap_button.aiming and trap_button.aim_direction() != Vector2.ZERO:
		player.visual.face(trap_button.aim_direction().x)
	if blink_button.aiming and blink_button.aim_direction() != Vector2.ZERO:
		player.visual.face(blink_button.aim_direction().x)
	queue_redraw()


func _clear(player: Player) -> void:
	if button.visible or button.attack != null:
		button.drop()
		button.visible = false
		button.attack = null
		trap_button.drop()
		trap_button.visible = false
		trap_button.attack = null
		blink_button.drop()
		blink_button.visible = false
		blink_button.attack = null
		call_button.visible = false
		queue_redraw()
	if not on and GameState.learned_class == &"":
		if player:
			player.visual.staff = false
			player.visual.sword = false
			player.visual.sword_out = false
			var carried: Node = player.get_node_or_null(^"Attack")
			if carried:
				carried.queue_free()
		for node: Node in get_tree().get_nodes_in_group(&"shock_trap"):
			node.queue_free()


## Whether the player has `power` to use. A class starts with its first
## power (the Hunter's Whistling arrow, the Mage's Ice); the second comes at
## level 5 and the third at level 7 (GameState.powers_held). Until then its
## button stands locked. With no class the test ground has the Hunter's two,
## as it always had.
static func has_power(power: StringName) -> bool:
	return all_powers or GameState.learned_class == &"" or GameState.has_power(power)


## Inside the fence of the elder's training ground.
static func at_ground(island: Island, world_pos: Vector2) -> bool:
	return island != null and Island.TRAINING.grow(-1).has_point(island.world_to_cell(world_pos))


## The dummies stand at the elder's training ground from phase 2, or while
## the test is on; they are stood again when the island has been rebuilt.
func _keep_ground(island: Island) -> void:
	if island == null or island.sanctuary == null:
		return
	if not (on or GameState.phase >= 2):
		if _for_island != null:
			_take_dummies()
			_for_island = null
		return
	if _for_island != island or get_tree().get_nodes_in_group(&"practice_dummy").is_empty() or get_tree().get_nodes_in_group(&"animal_dummy").is_empty():
		_put_dummies(island)


func _take_dummies() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"practice_dummy"):
		node.queue_free()
	for node: Node in get_tree().get_nodes_in_group(&"animal_dummy"):
		node.queue_free()


func _put_dummies(island: Island) -> void:
	_take_dummies()
	for node: Node in get_tree().get_nodes_in_group(&"shock_trap"):
		node.queue_free()
	_for_island = island
	var gate: Vector2i = Island.TRAINING_BASE
	for spot: Array in DUMMIES:
		var cell: Vector2i = island.nearest_walkable(gate + (spot[0] as Vector2i))
		var dummy: PracticeDummy = PracticeDummy.new()
		dummy.setup(island, island.cell_to_world(cell) + Vector2(0, Biome.CELL * 0.3), spot[1])
		island.entities.add_child(dummy)
	var animal: AnimalDummy = AnimalDummy.new()
	animal.setup(island, island.cell_to_world(island.nearest_walkable(gate + ANIMAL)) + Vector2(0, Biome.CELL * 0.3))
	island.entities.add_child(animal)


func _draw() -> void:
	# The Warrior's: a line for Charge, and for Stomp and Sweep, which are
	# round her, a ring as wide as they reach.
	for which: PowerButton in [button, trap_button, blink_button]:
		if which.visible and which.aiming and which.attack != null:
			if which.power == PlayerAttack.CHARGE:
				_draw_trap_aim(which, PlayerAttack.CHARGE_CELLS, 0.35, Color("ffb37a"))
				return
			if which.power == PlayerAttack.STOMP:
				_draw_round_aim(which, PlayerAttack.STOMP_CELLS)
				return
			if which.power == PlayerAttack.SWEEP:
				_draw_round_aim(which, PlayerAttack.SWEEP_CELLS)
				return
	if blink_button.visible and blink_button.aiming and blink_button.attack != null and blink_button.power == PlayerAttack.DOG:
		_draw_dog_aim()
		return
	if blink_button.visible and blink_button.aiming and blink_button.attack != null:
		# Blink: a line to where she will land, and a mark there.
		_draw_trap_aim(blink_button, PlayerAttack.BLINK_CELLS, 0.35, Color("c9a8ff"))
		return
	if trap_button.visible and trap_button.aiming and trap_button.attack != null:
		if trap_button.power == PlayerAttack.WIND:
			_draw_wind_aim()
		else:
			_draw_trap_aim()
		return
	if not button.visible or not button.aiming or button.attack == null:
		return
	if button.power == PlayerAttack.ICE:
		# Ice: a line to where it will burst, and a ring as wide as the frost.
		_draw_trap_aim(button, PlayerAttack.ICE_CELLS, PlayerAttack.ICE_BURST_CELLS, Color("9fe8ff"))
		return
	# The slowed world, a little darker, under the buttons and the cards.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.2, 0.28))
	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var from_world: Vector2 = button.attack.aim_from()
	var way: Vector2 = button.aim_direction()
	var from: Vector2 = to_screen * from_world
	if way == Vector2.ZERO:
		# The finger is still on the button: a ring round her, waiting.
		for i: int in 16:
			_dot(from + Vector2.RIGHT.rotated(TAU * i / 16.0) * 54.0, 0.55)
		return
	var to: Vector2 = to_screen * (from_world + way * PlayerAttack.AIM_CELLS * Biome.CELL)
	var length: float = from.distance_to(to)
	var along: float = 36.0
	while along <= length:
		_dot(from + way * along, 1.0)
		along += DOT_GAP
	# The arrow's reach: a bigger mark where it ends.
	draw_rect(Rect2((to - Vector2(DOT, DOT) * 1.5).snappedf(DOT), Vector2(DOT, DOT) * 3.0), Color("5a4a42"))
	draw_rect(Rect2((to - Vector2(DOT, DOT) * 1.5).snappedf(DOT) + Vector2(DOT, DOT) * 0.5, Vector2(DOT, DOT) * 2.0), Color("ffe2a8"))


## The dog's aim: the drag is the way the animal is to be driven, so the
## dots run from the animal (or the straw dummy) the dog would be sent at,
## as far as its bark pushes, with a mark where the dog will stand to bark.
func _draw_dog_aim() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.2, 0.28))
	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var carried: PlayerAttack = blink_button.attack
	var way: Vector2 = blink_button.aim_direction()
	var met: Node2D = carried.dog_target()
	if way == Vector2.ZERO or met == null:
		var round_her: Vector2 = to_screen * carried.player().position
		for i: int in 16:
			_dot(round_her + Vector2.RIGHT.rotated(TAU * i / 16.0) * 54.0, 0.55)
		return
	var by: float = to_screen.get_scale().x
	var from: Vector2 = to_screen * met.position
	var length: float = PlayerAttack.DOG_PUSH * Biome.CELL * by
	var along: float = 30.0
	while along <= length:
		_dot(from + way * along, 1.0)
		along += DOT_GAP
	var to: Vector2 = from + way * length
	draw_rect(Rect2((to - Vector2(DOT, DOT) * 1.5).snappedf(DOT), Vector2(DOT, DOT) * 3.0), Color("5a4a42"))
	draw_rect(Rect2((to - Vector2(DOT, DOT) * 1.5).snappedf(DOT) + Vector2(DOT, DOT) * 0.5, Vector2(DOT, DOT) * 2.0), Color("ffe2a8"))
	# Where the dog will bark from: the far side.
	var stand: Vector2 = from - way * carried.dog_short(met) * Biome.CELL * by
	for i: int in 8:
		_dot(stand + Vector2(cos(TAU * i / 8.0), sin(TAU * i / 8.0) * 0.5) * 22.0, 0.8)


## A power that is round her: a ring of dots as far as it reaches, faint
## while the finger is still on the button (letting go there cancels).
func _draw_round_aim(which: PowerButton, cells: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.2, 0.28))
	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var from: Vector2 = to_screen * which.attack.player().position
	var reach: float = cells * Biome.CELL * to_screen.get_scale().x
	var strength: float = 0.55 if which.aim_direction() == Vector2.ZERO else 1.0
	var dots: int = int(round(cells * 12.0))
	for i: int in dots:
		_dot(from + Vector2.RIGHT.rotated(TAU * i / dots) * reach, strength)


func _dot(at: Vector2, strength: float) -> void:
	var corner: Vector2 = (at - Vector2(DOT, DOT) / 2.0).snappedf(DOT / 2.0)
	draw_rect(Rect2(corner - Vector2(2, 2), Vector2(DOT + 4, DOT + 4)), Color(Color("5a4a42"), 0.7 * strength))
	draw_rect(Rect2(corner, Vector2(DOT, DOT)), Color(Color("fff7e8"), strength))


## The trap's aim: dots from her feet to where it will land, and a ring of
## dots there as wide as what sets it off.
## The gust's aim: its two edges, from her to as far as it blows.
func _draw_wind_aim() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.2, 0.28))
	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var from: Vector2 = to_screen * (trap_button.attack.player().position + Vector2(0, -30))
	var way: Vector2 = trap_button.aim_direction()
	if way == Vector2.ZERO:
		for i: int in 16:
			_dot(from + Vector2.RIGHT.rotated(TAU * i / 16.0) * 54.0, 0.55)
		return
	var by: float = to_screen.get_scale().x
	var length: float = PlayerAttack.WIND_CELLS * Biome.CELL * by
	var half: Vector2 = way.orthogonal() * PlayerAttack.WIND_HALF_CELLS * Biome.CELL * by
	var along: float = 36.0
	while along <= length:
		_dot(from + way * along + half, 1.0)
		_dot(from + way * along - half, 1.0)
		along += DOT_GAP


func _draw_trap_aim(which: PowerButton = null, cells: float = PlayerAttack.TRAP_CELLS, ring_cells: float = ShockTrap.DUMMY_CELLS, tint: Color = Color("9fe8ff")) -> void:
	if which == null:
		which = trap_button
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.2, 0.28))
	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var player: Player = which.attack.player()
	var from: Vector2 = to_screen * player.position
	var way: Vector2 = which.aim_direction()
	if way == Vector2.ZERO:
		for i: int in 16:
			_dot(from + Vector2.RIGHT.rotated(TAU * i / 16.0) * 54.0, 0.55)
		return
	var to: Vector2 = to_screen * which.attack.trap_spot(way, cells)
	var length: float = from.distance_to(to)
	var along: float = 36.0
	while along < length - 12.0:
		_dot(from + (to - from).normalized() * along, 1.0)
		along += DOT_GAP
	var reach: float = ring_cells * Biome.CELL * to_screen.get_scale().x
	for i: int in 14:
		_dot(to + Vector2(cos(TAU * i / 14.0), sin(TAU * i / 14.0) * 0.5) * reach, 1.0)
	draw_rect(Rect2((to - Vector2(DOT, DOT)).snappedf(DOT), Vector2(DOT, DOT) * 2.0), Color("5a4a42"))
	draw_rect(Rect2((to - Vector2(DOT, DOT)).snappedf(DOT) + Vector2(DOT, DOT) * 0.5, Vector2(DOT, DOT)), tint)
