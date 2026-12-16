class_name DenRoom
extends Node2D
## The Bear Cave and the Wolf Den as dungeons (Design Bible: 'The dens as
## dungeons'): each an entry room, two main rooms, two dead ends and the
## boss room, joined by hallways two cells wide, on one floor the view moves
## over. They stand out at sea on the island's map, in the sea south of
## Morgan Town. Going in and out moves the player there and back
## (Island.enter_den, leave_den). It is not 'indoors': she fights here as
## she does outside.
##
## A room she has not stepped into is dark, and what is in it is put out as
## she steps in: while the den is troubled the main rooms hold a pack of two
## and a pack of three of the den's undead, one dead end a pack of two, and
## the boss room two packs of three and, at its far end, the Bone Bear or
## the Bone Wolf (Undead). Each dead end holds a few mushrooms, once a day.
## Undead she has beaten stay down for the day (not saved); the rest are
## whole at their posts when she comes back in. Knocked out, the room she
## fell in is whole again. The boss room emptied clears the den
## (GameState.clear_den) and lights a way straight out of it. The den's own
## bear or wolf waits by the way out of the entry room, untouched and in no
## group, and walks out when the den is clear.

enum { ENTRY, MAIN_A, MAIN_B, DEAD_FREE, DEAD_GUARD, BOSS }

## All of each den's floor, in cells: nothing of one shows on a screen in
## the other, and neither touches the land.
const FLOORS: Dictionary[StringName, Rect2i] = {&"bear": Rect2i(242, 128, 48, 30), &"wolf": Rect2i(296, 128, 48, 30)}
## Each den's rooms, in cells from its floor's top left, in the order above.
## The cave is long with big caverns; the den is a tighter burrow.
const ROOMS: Dictionary[StringName, Array] = {
	&"bear": [Rect2i(0, 2, 8, 6), Rect2i(13, 1, 12, 8), Rect2i(10, 14, 14, 8), Rect2i(31, 1, 6, 6), Rect2i(0, 13, 6, 8), Rect2i(26, 21, 22, 8)],
	&"wolf": [Rect2i(0, 10, 7, 5), Rect2i(10, 9, 9, 7), Rect2i(22, 8, 10, 8), Rect2i(10, 0, 8, 5), Rect2i(20, 0, 11, 4), Rect2i(26, 20, 22, 8)],
}
## The hallways: each a strip of floor and the two rooms it joins. The den
## has two ways from its first main room to the boss room.
const HALLS: Dictionary[StringName, Array] = {
	&"bear": [
		[Rect2i(8, 4, 5, 2), [ENTRY, MAIN_A]], [Rect2i(25, 3, 6, 2), [MAIN_A, DEAD_FREE]], [Rect2i(17, 9, 2, 5), [MAIN_A, MAIN_B]],
		[Rect2i(6, 17, 4, 2), [MAIN_B, DEAD_GUARD]], [Rect2i(20, 22, 2, 4), [MAIN_B, BOSS]], [Rect2i(20, 24, 6, 2), [MAIN_B, BOSS]],
	],
	&"wolf": [
		[Rect2i(7, 12, 3, 2), [ENTRY, MAIN_A]], [Rect2i(13, 5, 2, 4), [MAIN_A, DEAD_FREE]], [Rect2i(19, 11, 3, 2), [MAIN_A, MAIN_B]],
		[Rect2i(29, 4, 2, 4), [MAIN_B, DEAD_GUARD]], [Rect2i(23, 16, 2, 9), [MAIN_B, BOSS]], [Rect2i(23, 23, 3, 2), [MAIN_B, BOSS]],
		[Rect2i(14, 16, 2, 9), [MAIN_A, BOSS]], [Rect2i(14, 23, 9, 2), [MAIN_A, BOSS]],
	],
}
## Where the way out is along the entry room's back wall, and the way out of
## the boss room along its, in cells from the room's left.
const DOOR_COLUMN: int = 1
## The back wall's height, in pixels.
const WALL: float = 116.0
## Where the boss room's six stand, two packs of three, and where the boss
## stands, in cells from the room's top left corner; how near each notices.
const POSTS: Array[Vector2] = [Vector2(8.0, 2.2), Vector2(9.5, 3.8), Vector2(7.8, 4.6), Vector2(14.5, 2.6), Vector2(15.9, 4.2), Vector2(14.3, 5.2)]
const BOSS_POST: Vector2 = Vector2(19.8, 4.2)
## The packs of the other rooms, the same way. Posts of a pack are within
## two and a half cells of each other, and packs five apart or more: a
## chain (Undead.CHAIN_CELLS) takes a pack.
const PACKS: Dictionary[StringName, Dictionary] = {
	&"bear": {MAIN_A: [Vector2(8.0, 3.0), Vector2(9.5, 4.8)], MAIN_B: [Vector2(10.5, 5.5), Vector2(12.2, 6.6), Vector2(11.8, 4.4)], DEAD_GUARD: [Vector2(1.2, 1.5), Vector2(2.4, 3.0)]},
	&"wolf": {MAIN_A: [Vector2(6.0, 1.8), Vector2(7.2, 3.4)], MAIN_B: [Vector2(6.5, 4.5), Vector2(7.8, 5.8), Vector2(6.0, 6.4)], DEAD_GUARD: [Vector2(3.5, 1.5), Vector2(4.8, 2.4)]},
}
const NOTICE: float = 4.5
const BOSS_NOTICE: float = 5.0
const BOSSES: Dictionary[StringName, StringName] = {&"bear": &"bone_bear", &"wolf": &"bone_wolf"}
## The mushrooms of each dead end: where the pile is, in cells from the
## room's top left, and how many.
const CACHES: Dictionary[StringName, Dictionary] = {
	&"bear": {DEAD_FREE: [Vector2(4.0, 3.0), 4], DEAD_GUARD: [Vector2(1.6, 6.4), 6]},
	&"wolf": {DEAD_FREE: [Vector2(6.0, 1.8), 4], DEAD_GUARD: [Vector2(1.5, 2.2), 6]},
}
## What stands about each room: the piece and its cell. Each fills its cell.
const THINGS: Dictionary[StringName, Dictionary] = {
	&"bear": {
		MAIN_A: [[&"rock_0", Vector2i(3, 6)], [&"stone_1", Vector2i(10, 1)]],
		MAIN_B: [[&"rock_1", Vector2i(2, 1)], [&"stone_2", Vector2i(5, 6)]],
		DEAD_FREE: [[&"stone_0", Vector2i(1, 4)]],
		DEAD_GUARD: [[&"rock_0", Vector2i(4, 0)]],
		BOSS: [[&"rock_0", Vector2i(4, 3)], [&"stone_1", Vector2i(11, 3)], [&"rock_1", Vector2i(17, 6)], [&"stone_2", Vector2i(5, 7)], [&"stone_0", Vector2i(18, 0)], [&"rock_1", Vector2i(12, 7)]],
	},
	&"wolf": {
		MAIN_A: [[&"stump", Vector2i(2, 1)], [&"stone_1", Vector2i(2, 5)]],
		MAIN_B: [[&"moss_rock_1", Vector2i(5, 2)]],
		DEAD_FREE: [[&"stone_0", Vector2i(1, 1)]],
		DEAD_GUARD: [[&"stump", Vector2i(6, 0)]],
		BOSS: [[&"stump", Vector2i(4, 3)], [&"stone_1", Vector2i(11, 3)], [&"moss_rock_1", Vector2i(17, 6)], [&"stone_0", Vector2i(5, 7)], [&"stone_2", Vector2i(18, 0)], [&"stump", Vector2i(12, 7)]],
	},
}
## Floor, flecks, wall, wall's edge: the cave's rock and the den's earth.
const COLOURS: Dictionary[StringName, Array] = {
	&"bear": [Color("5d5048"), Color("695b52"), Color("524640"), Color("3b322f"), Color("4a403b")],
	&"wolf": [Color("6a5138"), Color("775c40"), Color("5c4630"), Color("44331f"), Color("54402a")],
}
## The light in a den, by day and by night alike.
const LIGHT: Color = Color(0.78, 0.76, 0.84)
const CURTAIN: float = 4000.0

var _island: Island
## The den she is in, or &"" in none; the room of it she is in (-1 in a
## hallway) and the last room she was in.
var here: StringName = &""
var spot: int = -1
var last_room: int = ENTRY
## The undead put out in the den she is in, each with its room and its
## number there, and whether the den was troubled as she came in.
var _undead: Array[Array] = []
var _kept: bool = false
## For the day, not saved: the rooms of each den she has stepped into, the
## undead of each room she has beaten and the mushrooms she has picked.
var _seen: Dictionary[StringName, Array] = {&"bear": [], &"wolf": []}
var _down: Dictionary[StringName, Dictionary] = {&"bear": {}, &"wolf": {}}
var _picked: Dictionary[StringName, Dictionary] = {&"bear": {}, &"wolf": {}}
var _day: int = -1
## The mushrooms out in the den she is in: the piece, its room, its number.
var _forage: Array[Array] = []
## What stands about, by den: the picture and its room.
var _things: Dictionary[StringName, Array] = {&"bear": [], &"wolf": []}
## The den's own animal, by the way out of each entry room.
var _friends: Dictionary[StringName, Node2D] = {}
## The way out of each boss room.
var _far_ways: Dictionary[StringName, DenMouth] = {}
var _limits: Array[int] = []
var _night: bool = false


func setup(island: Island) -> void:
	_island = island
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Drawn only while she is in a den.
	visible = false
	for which: StringName in FLOORS:
		for strip: Rect2i in strips(which):
			for y: int in range(strip.position.y, strip.end.y):
				for x: int in range(strip.position.x, strip.end.x):
					island.grid.set_point_solid(Vector2i(x, y), false)
		for room: int in THINGS[which]:
			for thing: Array in THINGS[which][room]:
				var piece: StringName = thing[0]
				var cell: Vector2i = thing[1]
				island.grid.set_point_solid(floor_of(which, room).position + cell, true)
				var picture: Node2D = Node2D.new()
				picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				picture.visible = false
				picture.position = foot(which, Vector2(cell) + Vector2(0.5, 1.0), room) + Vector2(0, -6.0)
				picture.draw.connect(func() -> void: PixelLook.draw(picture, piece, Vector2.ZERO, 0.0))
				island.entities.add_child(picture)
				_things[which].append([picture, room])
		var out: DenMouth = DenMouth.make(DenMouth.Kind.OUT, island, which)
		out.position = foot(which, Vector2(DOOR_COLUMN + 0.5, 0.0), ENTRY)
		island.entities.add_child(out)
		var far: DenMouth = DenMouth.make(DenMouth.Kind.OUT, island, which)
		far.far = true
		far.position = foot(which, Vector2(DOOR_COLUMN + 0.5, 0.0), BOSS)
		island.entities.add_child(far)
		_far_ways[which] = far
		# The den's own bear or wolf, beside the way out: a picture, no more.
		var friend: Node2D = Node2D.new()
		friend.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		friend.visible = false
		friend.position = friend_spot(which)
		friend.draw.connect(_draw_friend.bind(friend, which))
		island.entities.add_child(friend)
		_friends[which] = friend


## A room's floor on the island's map, in cells.
static func floor_of(which: StringName, room: int) -> Rect2i:
	var cells: Rect2i = ROOMS[which][room]
	return Rect2i(FLOORS[which].position + cells.position, cells.size)


## Every strip of a den's floor on the island's map: its rooms, then its
## hallways.
static func strips(which: StringName) -> Array[Rect2i]:
	var all: Array[Rect2i] = []
	for room: int in (ROOMS[which] as Array).size():
		all.append(floor_of(which, room))
	for hall: Array in HALLS[which]:
		var cells: Rect2i = hall[0]
		all.append(Rect2i(FLOORS[which].position + cells.position, cells.size))
	return all


## A place in a den, in the world: `at` in cells from the top left of one of
## its rooms, the boss room unless another is named.
static func foot(which: StringName, at: Vector2, room: int = BOSS) -> Vector2:
	return (Vector2(floor_of(which, room).position) + at) * Biome.CELL


## Where she is put down coming in: the entry room's floor before the way out.
func entry(which: StringName) -> Vector2:
	return foot(which, Vector2(DOOR_COLUMN + 0.5, 0.5), ENTRY)


## Where a debug build's 'Inside' button puts her down in the boss room: by
## the hallway's mouth in its west wall.
func boss_entry(which: StringName) -> Vector2:
	return foot(which, Vector2(1.0, 4.0), BOSS)


static func friend_spot(which: StringName) -> Vector2:
	return foot(which, Vector2(DOOR_COLUMN + 2.6, 0.95), ENTRY)


## The den a place is in, or &"" if it is in none.
func room_at(world_pos: Vector2) -> StringName:
	for which: StringName in FLOORS:
		var room: Rect2i = FLOORS[which].grow(3)
		if Rect2(Vector2(room.position * Biome.CELL), Vector2(room.size * Biome.CELL)).has_point(world_pos):
			return which
	return &""


## The room of a den a place is in, counting the cell before each of its
## openings, or -1 for a hallway.
static func spot_at(which: StringName, world_pos: Vector2) -> int:
	if not FLOORS.has(which):
		return -1
	var cell: Vector2 = world_pos / Biome.CELL
	for room: int in (ROOMS[which] as Array).size():
		if Rect2(floor_of(which, room)).grow(1.0).has_point(cell):
			return room
	return -1


## Whether she has stepped into a room of a den today.
func seen(which: StringName, room: int) -> bool:
	return _seen[which].has(room)


## How many undead a room of a den holds while the den is troubled.
static func holds(which: StringName, room: int) -> int:
	if room == BOSS:
		return POSTS.size() + 1
	return (PACKS[which].get(room, []) as Array).size()


## How many of a room's undead she has beaten today.
func beaten(which: StringName, room: int) -> int:
	return (_down[which].get(room, []) as Array).size()


## The undead still standing in the den she is in, or those of one room.
func undead(room: int = -1) -> Array[Undead]:
	var left: Array[Undead] = []
	var still: Array[Array] = []
	for entry_of: Array in _undead:
		if is_instance_valid(entry_of[0]) and not (entry_of[0] as Undead).is_queued_for_deletion():
			still.append(entry_of)
			if room == -1 or entry_of[1] == room:
				left.append(entry_of[0] as Undead)
	_undead = still
	return left


## The mushrooms still lying in the den she is in.
func mushrooms() -> Array[Forage]:
	var left: Array[Forage] = []
	for entry_of: Array in _forage:
		if _lies(entry_of[0]):
			left.append(entry_of[0] as Forage)
	return left


## Whether a mushroom put out here still lies there, not picked.
static func _lies(piece: Variant) -> bool:
	return is_instance_valid(piece) and not (piece as Node).is_queued_for_deletion() and (piece as Node).is_in_group(&"interactable")


## The den's own animal's picture in a den (for whoever is looking).
func friend(which: StringName) -> Node2D:
	return _friends.get(which)


## The way out of a den's boss room.
func far_way(which: StringName) -> DenMouth:
	return _far_ways.get(which)


## She has been knocked out here: the room she fell in is whole again when
## she comes back (PlayerHealth).
func fell() -> void:
	if here != &"":
		_down[here].erase(last_room)


## The rooms and hallways of the den she is in as the mini-map draws them:
## each strip in cells from the den's top left, and whether it is shown.
func map_strips() -> Array[Array]:
	var all: Array[Array] = []
	if here == &"":
		return all
	for room: int in (ROOMS[here] as Array).size():
		all.append([ROOMS[here][room], seen(here, room)])
	for hall: Array in HALLS[here]:
		all.append([hall[0], _hall_shown(here, hall)])
	return all


func _hall_shown(which: StringName, hall: Array) -> bool:
	for room: int in hall[1]:
		if seen(which, room):
			return true
	return false


func _process(_delta: float) -> void:
	if not is_instance_valid(_island) or _island.player == null:
		return
	if _day != GameState.day:
		# A new morning: every room dark and whole again.
		_day = GameState.day
		for which: StringName in FLOORS:
			_seen[which].clear()
			_down[which].clear()
			_picked[which].clear()
	var now: StringName = room_at(_island.player.position)
	if now != here:
		if here != &"":
			_leave()
		here = now
		if here != &"":
			_enter()
	if here == &"":
		return
	spot = spot_at(here, _island.player.position)
	if spot != -1:
		last_room = spot
		if not seen(here, spot):
			_see(spot)
	if _night != DayClock.is_night():
		_night = DayClock.is_night()
		queue_redraw()
	if _kept and not GameState.den_troubled(here):
		# Cleared some other way (a debug build's button): they go.
		_kept = false
		for one: Undead in undead():
			one.queue_free()
		_undead.clear()
		_friends[here].visible = false
		queue_redraw()
	elif _kept and beaten(here, BOSS) >= holds(here, BOSS):
		_kept = false
		GameState.clear_den(here)
		# Whatever is left in the other rooms falls with them.
		for one: Undead in undead():
			one.hit(999, Vector2.ZERO)
		queue_redraw()
		# Its home is its own again: it goes out.
		var one: Node2D = _friends[here]
		var out: Tween = one.create_tween()
		out.tween_interval(0.6)
		out.tween_property(one, "position", foot(here, Vector2(DOOR_COLUMN + 0.5, 0.3), ENTRY), 1.1)
		out.parallel().tween_property(one, "modulate:a", 0.0, 1.1)
		out.tween_callback(func() -> void: one.visible = false)


func _enter() -> void:
	visible = true
	_night = DayClock.is_night()
	var camera: Camera2D = _island.player.camera
	# The dens are past the map's edge: the view must not stop there.
	_limits = [camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom]
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	camera.reset_smoothing()
	var one: Node2D = _friends[here]
	one.position = friend_spot(here)
	one.modulate.a = 1.0
	one.visible = GameState.den_troubled(here)
	_kept = GameState.den_troubled(here)
	spot = spot_at(here, _island.player.position)
	last_room = spot if spot != -1 else ENTRY
	# What she has seen is as she left it, but for the undead she beat.
	for room: int in _seen[here]:
		_fill(room)
	for thing: Array in _things[here]:
		(thing[0] as Node2D).visible = seen(here, thing[1])
	queue_redraw()


func _leave() -> void:
	visible = false
	for one: Undead in undead():
		one.queue_free()
	_undead.clear()
	_note_picked()
	for entry_of: Array in _forage:
		if is_instance_valid(entry_of[0]):
			(entry_of[0] as Node).queue_free()
	_forage.clear()
	for thing: Array in _things[here]:
		(thing[0] as Node2D).visible = false
	_kept = false
	_friends[here].visible = false
	spot = -1
	if _limits.size() == 4:
		var camera: Camera2D = _island.player.camera
		camera.limit_left = _limits[0]
		camera.limit_top = _limits[1]
		camera.limit_right = _limits[2]
		camera.limit_bottom = _limits[3]
		camera.reset_smoothing()
	_limits.clear()


## She steps into a room for the first time today: it is lit, and what is
## in it is put out.
func _see(room: int) -> void:
	_seen[here].append(room)
	_fill(room)
	for thing: Array in _things[here]:
		if thing[1] == room:
			(thing[0] as Node2D).visible = true
	queue_redraw()


## A room's undead that she has not beaten today, at their posts, while the
## den is troubled; and the mushrooms she has not picked.
func _fill(room: int) -> void:
	if _kept:
		var middle: Vector2 = Vector2(FLOORS[here].get_center()) * Biome.CELL
		var kind: StringName = DenAnimal.UNDEAD_KINDS[here]
		var posts: Array = PACKS[here].get(room, [])
		if room == BOSS:
			posts = POSTS.duplicate()
			posts.append(BOSS_POST)
		for i: int in posts.size():
			if (_down[here].get(room, []) as Array).has(i):
				continue
			var boss: bool = room == BOSS and i == POSTS.size()
			var who: Undead = Undead.new()
			_island.entities.add_child(who)
			who.place(_island, BOSSES[here] if boss else kind, here, foot(here, posts[i], room), middle)
			who.notice_cells = BOSS_NOTICE if boss else NOTICE
			who.leash_cells = 80.0
			who.zone = room
			who._facing = -1.0
			who.crumbled.connect(_on_crumbled.bind(here, room, i))
			_undead.append([who, room, i])
	if CACHES[here].has(room):
		var pile: Array = CACHES[here][room]
		for i: int in int(pile[1]):
			if (_picked[here].get(room, []) as Array).has(i):
				continue
			var piece: Forage = Forage.new()
			piece.item = &"mushroom"
			piece.picture = Forage.MUSHROOMS[i % Forage.MUSHROOMS.size()]
			# A small heap: a ring of them round the middle one.
			var off: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / (int(pile[1]) - 1.0)) * Vector2(40.0, 26.0)
			piece.position = (foot(here, pile[0], room) + off).round()
			_island.entities.add_child(piece)
			_forage.append([piece, room, i])


func _on_crumbled(_who: Undead, which: StringName, room: int, number: int) -> void:
	if not _down[which].has(room):
		_down[which][room] = []
	if not (_down[which][room] as Array).has(number):
		(_down[which][room] as Array).append(number)


## The mushrooms picked since she came in are picked for the day.
func _note_picked() -> void:
	for entry_of: Array in _forage:
		if _lies(entry_of[0]):
			continue
		if not _picked[here].has(entry_of[1]):
			_picked[here][entry_of[1]] = []
		if not (_picked[here][entry_of[1]] as Array).has(entry_of[2]):
			(_picked[here][entry_of[1]] as Array).append(entry_of[2])


func _draw_friend(canvas: Node2D, which: StringName) -> void:
	var picture: Texture2D = DenAnimal.PICTURES[which][0]
	var extent: Vector2 = picture.get_size()
	var scale_by: float = (Wolf.tall_now if which == &"wolf" else Bear.height) / extent.y
	canvas.draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	canvas.draw_circle(Vector2.ZERO, extent.x * scale_by * 0.42, Color(0, 0, 0, 0.2))
	# It faces into the room.
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale_by, scale_by))
	canvas.draw_texture(picture, Vector2(-roundf(extent.x / 2.0), 2.0 - extent.y))
	canvas.draw_set_transform(Vector2.ZERO)


## How much of a thing there is at a cell and a salt, from 0 to 1, the same
## each time.
static func _chance(x: int, y: int, salt: int) -> float:
	return float(absi((x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)) % 1000) / 1000.0


func _draw() -> void:
	if here == &"":
		return
	# Black hides the sea round the den and every room not yet seen.
	draw_rect(Rect2(Vector2(FLOORS[here].position * Biome.CELL), Vector2(FLOORS[here].size * Biome.CELL)).grow(CURTAIN), Color.BLACK)
	var colours: Array = COLOURS[here]
	var salt: int = 1 if here == &"bear" else 2
	var origin: Vector2 = Vector2(FLOORS[here].position * Biome.CELL)
	# What is shown: each room she has seen, and each hallway off one. A
	# hallway that runs across has a back wall; one that runs up has none.
	var floors: Array[Rect2] = []
	var across: Array[bool] = []
	var is_room: Array[bool] = []
	for room: int in (ROOMS[here] as Array).size():
		if seen(here, room):
			var cells: Rect2i = ROOMS[here][room]
			floors.append(Rect2(origin + Vector2(cells.position * Biome.CELL), Vector2(cells.size * Biome.CELL)))
			across.append(true)
			is_room.append(true)
	for hall: Array in HALLS[here]:
		if _hall_shown(here, hall):
			var cells: Rect2i = hall[0]
			floors.append(Rect2(origin + Vector2(cells.position * Biome.CELL), Vector2(cells.size * Biome.CELL)))
			across.append(cells.size.x > cells.size.y)
			is_room.append(false)
	# The rock all round: a hallway's ends are left open to the dark.
	for i: int in floors.size():
		var floor_rect: Rect2 = floors[i]
		if is_room[i]:
			draw_rect(Rect2(floor_rect.position - Vector2(16, WALL + 16), floor_rect.size + Vector2(32, WALL + 32)), colours[3])
		elif across[i]:
			draw_rect(Rect2(floor_rect.position - Vector2(0, WALL + 16), floor_rect.size + Vector2(0, WALL + 32)), colours[3])
		else:
			draw_rect(Rect2(floor_rect.position - Vector2(16, 0), floor_rect.size + Vector2(32, 0)), colours[3])
	# The back walls, with their uneven foot and a few seams or roots.
	for i: int in floors.size():
		if not across[i]:
			continue
		var floor_rect: Rect2 = floors[i]
		draw_rect(Rect2(floor_rect.position - Vector2(0, WALL), Vector2(floor_rect.size.x, WALL)), colours[4])
		for x: int in int(floor_rect.size.x / 16.0):
			var luck: float = _chance(int(floor_rect.position.x / 16.0) + x, int(floor_rect.position.y / 16.0), salt + 6)
			draw_rect(Rect2(floor_rect.position + Vector2(x * 16, -8.0 - roundf(luck * 2.0) * 4.0), Vector2(16, 8.0 + roundf(luck * 2.0) * 4.0)), colours[3])
			if luck > 0.72:
				draw_rect(Rect2(floor_rect.position + Vector2(x * 16 + 4, -WALL + 12.0 + roundf(luck * 30.0)), Vector2(4, 36.0 + roundf(luck * 28.0))), colours[3])
			elif luck < 0.2 and here == &"wolf":
				# Roots hang down the den's wall.
				draw_rect(Rect2(floor_rect.position + Vector2(x * 16 + 4, -WALL), Vector2(4, 28.0 + roundf(luck * 220.0))), Color("8a6a44"))
	# The floors, over the walls where a hallway comes through one, with
	# flecks in big pixels.
	for floor_rect: Rect2 in floors:
		draw_rect(floor_rect, colours[0])
		for y: int in int(floor_rect.size.y / 16.0):
			for x: int in int(floor_rect.size.x / 16.0):
				var luck: float = _chance(int(floor_rect.position.x / 16.0) + x, int(floor_rect.position.y / 16.0) + y, salt)
				if luck < 0.16:
					draw_rect(Rect2(floor_rect.position + Vector2(x * 16, y * 16), Vector2(16, 8) if luck < 0.1 else Vector2(8, 8)), colours[1] if luck < 0.08 else colours[2])
	# The way out of the entry room: daylight, or the night, in its back
	# wall. And of the boss room, once the den is no longer troubled.
	var doors: Array[Vector2] = []
	if seen(here, ENTRY):
		doors.append(foot(here, Vector2(DOOR_COLUMN + 0.5, 0.0), ENTRY))
	if seen(here, BOSS) and not GameState.den_troubled(here):
		doors.append(foot(here, Vector2(DOOR_COLUMN + 0.5, 0.0), BOSS))
	var sky: Color = Color("2c3558") if DayClock.is_night() else Color("ffeeb8")
	for door: Vector2 in doors:
		draw_rect(Rect2(door + Vector2(-40, -96), Vector2(80, 96)), Color("2a2220"))
		draw_rect(Rect2(door + Vector2(-32, -80), Vector2(64, 80)), sky)
		draw_rect(Rect2(door + Vector2(-24, -88), Vector2(48, 8)), sky)
		draw_rect(Rect2(door + Vector2(-32, -20), Vector2(64, 20)), sky.darkened(0.12))
