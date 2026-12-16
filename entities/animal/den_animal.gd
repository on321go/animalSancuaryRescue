class_name DenAnimal
extends Node2D
## The bear at the Bear Cave and the wolf at the Wolf Den (Design Bible:
## 'The Bear Cave and the Wolf Den as places'). From phase 2 one of each is
## at home by day, outside its mouth. It is shy and nothing more: when the
## player comes within SHY_CELLS of it, it backs into the mouth, and it comes
## out again once she is BACK_CELLS from the den. It has no nerve ring and is
## in no group, so no power, no Call and no dog finds it, and the mini-map's
## bear is never this one. It is inside at night, and away while its kind is
## visiting the sanctuary.
##
## It also keeps watch for its den being found: the player within
## Island.DEN_FOUND_CELLS of the den, from phase 2 (GameState.find_den).
##
## And it keeps its den's undead (Design Bible: 'Undead targets'): while the
## den is troubled (GameState.den_troubled) three of them (Undead) stand on
## the clear ground before the mouth and the animal stays inside, unseen.
## When the last has crumbled the way in is open ('opened', for the day: it
## is not saved, and the three are back each morning and after a load): the
## animal comes out, looks at her and goes in to lead her (Design Bible:
## 'The dens' boss rooms'), and the mouth can be tapped (DenMouth). The den
## is cleared inside, in its boss room (DenRoom).

enum State { OUT, GOING_IN, INSIDE, COMING_OUT }

const PICTURES: Dictionary[StringName, Array] = {
	&"bear": [preload("res://art/animals/pixel/bear_angry.png"), preload("res://art/animals/pixel/bear_back.png")],
	&"wolf": [preload("res://art/animals/pixel/wolf_angry.png"), preload("res://art/animals/pixel/wolf_back.png")],
}
## Where the mouth is and where the animal rests, from the middle of the
## den's cell, in cells.
const MOUTHS: Dictionary[StringName, Vector2] = {&"bear": Vector2(0.0, 0.6), &"wolf": Vector2(0.0, 0.55)}
const SPOTS: Dictionary[StringName, Vector2] = {&"bear": Vector2(1.1, 2.3), &"wolf": Vector2(1.4, 1.4)}
const SHY_CELLS: float = 4.0
const BACK_CELLS: float = 8.0
const WALK: float = 120.0
## It fades over this much of the way at the mouth, in cells.
const FADE_CELLS: float = 0.9
## Leading her in: how long it stands and looks at her before it goes in.
const LEAD_WAIT: float = 1.4
## The undead at each den: which kind, and each one's post from the middle
## of the den's cell, in cells.
const UNDEAD_KINDS: Dictionary[StringName, StringName] = {&"bear": &"skeleton", &"wolf": &"bandit"}
const UNDEAD_POSTS: Dictionary[StringName, Array] = {
	&"bear": [Vector2(-1.5, 2.4), Vector2(0.2, 3.3), Vector2(1.7, 2.6)],
	&"wolf": [Vector2(-1.4, 1.5), Vector2(0.1, 2.3), Vector2(1.5, 1.6)],
}

var which: StringName = &"bear"
var state: State = State.INSIDE

var _island: Island
var _den: Vector2
var _mouth: Vector2
var _spot: Vector2
var _facing: float = -1.0
var _time: float = 0.0
## The undead it has put out for this trouble, and whether it has.
var _undead: Array[Undead] = []
var _kept: bool = false
## The three outside are down and the way in is open, until the den is
## cleared or the day ends. Not saved.
var opened: bool = false
## It has still to come out and show her the way, and how long it has stood.
var _beckon: bool = false
var _stood: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func setup(island: Island, kind: StringName, den_cell: Vector2i) -> void:
	_island = island
	which = kind
	_den = island.cell_to_world(den_cell)
	_mouth = _den + MOUTHS[which] * Biome.CELL
	_spot = _den + SPOTS[which] * Biome.CELL
	# Already outside when the day begins with the player far off.
	if _may_be_out() and _player_cells(_den) > BACK_CELLS:
		state = State.OUT
		position = _spot
	else:
		position = _mouth
	_show()


## How tall it stands, as its kind does on a visit.
func tall() -> float:
	return Wolf.tall_now if which == &"wolf" else Bear.height


## By day, from phase 2, and not while its kind is at the sanctuary.
func _may_be_out() -> bool:
	if GameState.phase < 2 or DayClock.is_night() or (GameState.den_troubled(which) and not opened):
		return false
	# It is in its room with her while she is there.
	if _island.in_den(which):
		return false
	return not (GameState.bear_about and GameState.wolf_about == (which == &"wolf"))


## How far the player is from a place, in cells: far off with no player, or
## with her indoors.
func _player_cells(from: Vector2) -> float:
	var player: Player = _island.player if is_instance_valid(_island) else null
	if player == null or _island.under_roof():
		return 1000.0
	return player.position.distance_to(from) / Biome.CELL


func _show() -> void:
	visible = state != State.INSIDE
	modulate.a = clampf(position.distance_to(_mouth) / (FADE_CELLS * Biome.CELL), 0.0, 1.0) if state != State.OUT else 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(_island):
		return
	_time += delta
	if GameState.phase >= 2:
		if _player_cells(_den) <= Island.DEN_FOUND_CELLS:
			GameState.find_den(which)
		if which == &"wolf" and GameState.dens_moved_owed and _island.player.input_enabled:
			GameState.tell_dens_moved()
		if which == &"wolf" and GameState.dens_trouble_owed and _island.player.input_enabled:
			GameState.tell_dens_troubled()
		_keep_undead()
	var near: bool = _player_cells(position) < SHY_CELLS
	if not opened:
		_beckon = false
	match state:
		State.OUT:
			if _beckon and _may_be_out():
				# It looks at her a moment, then shows her the way in.
				var who: Player = _island.player
				if who and absf(who.position.x - position.x) > Biome.CELL * 0.5:
					_facing = signf(who.position.x - position.x)
				_stood += delta
				if _stood >= LEAD_WAIT:
					_beckon = false
					state = State.GOING_IN
			elif near or not _may_be_out():
				state = State.GOING_IN
			else:
				var player: Player = _island.player
				if player and absf(player.position.x - position.x) > Biome.CELL:
					_facing = signf(player.position.x - position.x)
		State.GOING_IN:
			position = position.move_toward(_mouth, WALK * delta)
			if position.is_equal_approx(_mouth):
				state = State.INSIDE
		State.INSIDE:
			if _may_be_out() and (_beckon or _player_cells(_den) > BACK_CELLS):
				state = State.COMING_OUT
				position = _mouth
		State.COMING_OUT:
			if (near and not _beckon) or not _may_be_out():
				state = State.GOING_IN
			else:
				_facing = signf(_spot.x - _mouth.x)
				position = position.move_toward(_spot, WALK * 0.6 * delta)
				if position.is_equal_approx(_spot):
					state = State.OUT
					_stood = 0.0
	_show()


## The undead still standing at this den.
func undead() -> Array[Undead]:
	var left: Array[Undead] = []
	for one: Undead in _undead:
		if is_instance_valid(one) and not one.is_queued_for_deletion():
			left.append(one)
	_undead = left
	return left


## Three undead while the den is troubled; the den cleared when the last
## has crumbled; none once it is no longer troubled.
func _keep_undead() -> void:
	var troubled: bool = GameState.den_troubled(which)
	if not troubled:
		opened = false
	if troubled and not _kept and not opened:
		_kept = true
		for post: Vector2 in UNDEAD_POSTS[which]:
			var one: Undead = Undead.new()
			var cell: Vector2i = _island.nearest_walkable(_island.world_to_cell(_den + post * Biome.CELL))
			var at: Vector2 = _den + post * Biome.CELL if _island.is_walkable(_island.world_to_cell(_den + post * Biome.CELL)) else _island.cell_to_world(cell)
			_island.entities.add_child(one)
			one.place(_island, UNDEAD_KINDS[which], which, at, _den)
			_undead.append(one)
	elif _kept and not troubled:
		_kept = false
		for one: Undead in undead():
			one.queue_free()
		_undead.clear()
	elif _kept and undead().is_empty():
		# The way in is open: the den is cleared inside (DenRoom).
		_kept = false
		opened = true
		_beckon = true
		Events.journey_noted.emit("The way into the %s is open" % GameState.DEN_NAMES[which])


func _exit_tree() -> void:
	for one: Undead in undead():
		one.queue_free()


func _draw() -> void:
	if state == State.INSIDE:
		return
	var side: Texture2D = PICTURES[which][0]
	var picture: Texture2D = PICTURES[which][1] if state == State.GOING_IN else side
	var extent: Vector2 = picture.get_size()
	# Both views are drawn to one scale, the side view's, as on a visit.
	var scale_by: float = tall() / side.get_size().y
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, side.get_size().x * scale_by * 0.42, Color(0, 0, 0, 0.2))
	var lift: float = absf(sin(_time * 8.0)) * 4.0 if state != State.OUT else 0.0
	draw_set_transform(Vector2(0, -roundf(lift)), 0.0, Vector2((1.0 if state == State.GOING_IN else _facing) * scale_by, scale_by))
	draw_texture(picture, Vector2(-roundf(extent.x / 2.0), 2.0 - extent.y))
	draw_set_transform(Vector2.ZERO)
	if _beckon and state == State.OUT:
		# It wants her to follow: a mark over its head.
		var mark: Vector2 = Vector2(0, -tall() - 34.0 + roundf(sin(_time * 5.0) * 3.0))
		draw_rect(Rect2(mark + Vector2(-7, -3), Vector2(14, 28)), Color("5a4a42"))
		draw_rect(Rect2(mark + Vector2(-4, 0), Vector2(8, 13)), Color("ffc93f"))
		draw_rect(Rect2(mark + Vector2(-4, 16), Vector2(8, 6)), Color("ffc93f"))
