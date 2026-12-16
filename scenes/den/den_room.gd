class_name DenRoom
extends Node2D
## The boss rooms of the Bear Cave and the Wolf Den (Design Bible: 'The
## dens' boss rooms'): one room each for now, standing out at sea on the
## island's map like the home and the shop: in the sea south of Morgan Town. Going in and out
## moves the player there and back (Island.enter_den, leave_den). It is not
## 'indoors': she fights here as she does outside.
##
## While its den is troubled, a room holds six of the den's undead and, at
## its far end, the Bone Bear or the Bone Wolf (Undead). They are put out as
## she comes in and are gone when she leaves, so a room left partway is
## whole on her return. The last one down clears the den
## (GameState.clear_den). The den's own bear or wolf waits by the way out,
## untouched and in no group, and walks out when the room is clear.

## Each room's floor, in cells. Far enough from the home's rooms and from
## each other that nothing of one shows on a screen in another.
const FLOORS: Dictionary[StringName, Rect2i] = {&"bear": Rect2i(262, 134, 22, 8), &"wolf": Rect2i(306, 134, 22, 8)}
## Where the way out is along the back wall, in cells from the floor's left.
const DOOR_COLUMN: int = 1
## The back wall's height, in pixels.
const WALL: float = 116.0
## Where the six stand and where the boss stands, in cells from the floor's
## top left corner; how near each notices her.
const POSTS: Array[Vector2] = [Vector2(7.5, 2.4), Vector2(8.5, 6.2), Vector2(10.5, 0.9), Vector2(13.5, 1.8), Vector2(14.5, 6.0), Vector2(16.5, 3.8)]
const BOSS_POST: Vector2 = Vector2(19.8, 4.2)
const NOTICE: float = 4.5
const BOSS_NOTICE: float = 5.0
const BOSSES: Dictionary[StringName, StringName] = {&"bear": &"bone_bear", &"wolf": &"bone_wolf"}
## What stands about each floor: the piece and its cell. Each fills its cell.
const THINGS: Dictionary[StringName, Array] = {
	&"bear": [[&"rock_0", Vector2i(4, 3)], [&"stone_1", Vector2i(11, 3)], [&"rock_1", Vector2i(17, 6)], [&"stone_2", Vector2i(5, 7)], [&"stone_0", Vector2i(18, 0)], [&"rock_1", Vector2i(12, 7)]],
	&"wolf": [[&"stump", Vector2i(4, 3)], [&"stone_1", Vector2i(11, 3)], [&"moss_rock_1", Vector2i(17, 6)], [&"stone_0", Vector2i(5, 7)], [&"stone_2", Vector2i(18, 0)], [&"stump", Vector2i(12, 7)]],
}
## Floor, flecks, wall, wall's edge: the cave's rock and the den's earth.
const COLOURS: Dictionary[StringName, Array] = {
	&"bear": [Color("5d5048"), Color("695b52"), Color("524640"), Color("3b322f"), Color("4a403b")],
	&"wolf": [Color("6a5138"), Color("775c40"), Color("5c4630"), Color("44331f"), Color("54402a")],
}
## The light in a room, by day and by night alike.
const LIGHT: Color = Color(0.78, 0.76, 0.84)
const CURTAIN: float = 4000.0

var _island: Island
## The room she is in, or &"" in none.
var here: StringName = &""
## The undead put out in the room she is in, and whether any were.
var _undead: Array[Undead] = []
var _kept: bool = false
## The den's own animal, by the way out of each room.
var _friends: Dictionary[StringName, Node2D] = {}
var _limits: Array[int] = []
var _night: bool = false


func setup(island: Island) -> void:
	_island = island
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Drawn only while she is in a room.
	visible = false
	for which: StringName in FLOORS:
		var floor_cells: Rect2i = FLOORS[which]
		for y: int in range(floor_cells.position.y, floor_cells.end.y):
			for x: int in range(floor_cells.position.x, floor_cells.end.x):
				island.grid.set_point_solid(Vector2i(x, y), false)
		for thing: Array in THINGS[which]:
			var piece: StringName = thing[0]
			var cell: Vector2i = thing[1]
			island.grid.set_point_solid(floor_cells.position + cell, true)
			var picture: Node2D = Node2D.new()
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picture.position = foot(which, Vector2(cell) + Vector2(0.5, 1.0)) + Vector2(0, -6.0)
			picture.draw.connect(func() -> void: PixelLook.draw(picture, piece, Vector2.ZERO, 0.0))
			island.entities.add_child(picture)
		var out: DenMouth = DenMouth.make(DenMouth.Kind.OUT, island, which)
		out.position = foot(which, Vector2(DOOR_COLUMN + 0.5, 0.0))
		island.entities.add_child(out)
		# The den's own bear or wolf, beside the way out: a picture, no more.
		var friend: Node2D = Node2D.new()
		friend.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		friend.visible = false
		friend.position = friend_spot(which)
		friend.draw.connect(_draw_friend.bind(friend, which))
		island.entities.add_child(friend)
		_friends[which] = friend


## A place in a room, in the world: `at` in cells from its floor's top left.
static func foot(which: StringName, at: Vector2) -> Vector2:
	return (Vector2(FLOORS[which].position) + at) * Biome.CELL


## Where she is put down coming in: the floor before the way out.
func entry(which: StringName) -> Vector2:
	return foot(which, Vector2(DOOR_COLUMN + 0.5, 0.5))


static func friend_spot(which: StringName) -> Vector2:
	return foot(which, Vector2(DOOR_COLUMN + 2.6, 0.95))


## The room a place is in, or &"" if it is in none.
func room_at(world_pos: Vector2) -> StringName:
	for which: StringName in FLOORS:
		var room: Rect2i = FLOORS[which].grow(3)
		if Rect2(Vector2(room.position * Biome.CELL), Vector2(room.size * Biome.CELL)).has_point(world_pos):
			return which
	return &""


## The undead still standing in the room she is in.
func undead() -> Array[Undead]:
	var left: Array[Undead] = []
	for one: Undead in _undead:
		if is_instance_valid(one) and not one.is_queued_for_deletion():
			left.append(one)
	_undead = left
	return left


## The den's own animal's picture in a room (for whoever is looking).
func friend(which: StringName) -> Node2D:
	return _friends.get(which)


func _process(_delta: float) -> void:
	if not is_instance_valid(_island) or _island.player == null:
		return
	var now: StringName = room_at(_island.player.position)
	if now != here:
		if here != &"":
			_leave()
		here = now
		if here != &"":
			_enter()
	if here == &"":
		return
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
	elif _kept and undead().is_empty():
		_kept = false
		GameState.clear_den(here)
		# Its home is its own again: it goes out.
		var one: Node2D = _friends[here]
		var out: Tween = one.create_tween()
		out.tween_interval(0.6)
		out.tween_property(one, "position", foot(here, Vector2(DOOR_COLUMN + 0.5, 0.3)), 1.1)
		out.parallel().tween_property(one, "modulate:a", 0.0, 1.1)
		out.tween_callback(func() -> void: one.visible = false)


func _enter() -> void:
	visible = true
	_night = DayClock.is_night()
	queue_redraw()
	var camera: Camera2D = _island.player.camera
	# The rooms are past the map's edge: the view must not stop there.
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
	if not GameState.den_troubled(here):
		return
	_kept = true
	var middle: Vector2 = foot(here, Vector2(FLOORS[here].size) / 2.0)
	var kind: StringName = DenAnimal.UNDEAD_KINDS[here]
	for i: int in POSTS.size() + 1:
		var boss: bool = i == POSTS.size()
		var who: Undead = Undead.new()
		_island.entities.add_child(who)
		who.place(_island, BOSSES[here] if boss else kind, here, foot(here, BOSS_POST if boss else POSTS[i]), middle)
		who.notice_cells = BOSS_NOTICE if boss else NOTICE
		who.leash_cells = 60.0
		who._facing = -1.0
		_undead.append(who)


func _leave() -> void:
	visible = false
	for one: Undead in undead():
		one.queue_free()
	_undead.clear()
	_kept = false
	_friends[here].visible = false
	if _limits.size() == 4:
		var camera: Camera2D = _island.player.camera
		camera.limit_left = _limits[0]
		camera.limit_top = _limits[1]
		camera.limit_right = _limits[2]
		camera.limit_bottom = _limits[3]
		camera.reset_smoothing()
	_limits.clear()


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
	# Black hides the sea round the rooms.
	for which: StringName in FLOORS:
		draw_rect(Rect2(Vector2(FLOORS[which].position * Biome.CELL), Vector2(FLOORS[which].size * Biome.CELL)).grow(CURTAIN), Color.BLACK)
	for which: StringName in FLOORS:
		var colours: Array = COLOURS[which]
		var floor_rect: Rect2 = Rect2(Vector2(FLOORS[which].position * Biome.CELL), Vector2(FLOORS[which].size * Biome.CELL))
		# The rock all round, the back wall, the floor.
		draw_rect(Rect2(floor_rect.position - Vector2(16, WALL + 16), floor_rect.size + Vector2(32, WALL + 32)), colours[3])
		draw_rect(Rect2(floor_rect.position - Vector2(0, WALL), Vector2(floor_rect.size.x, WALL)), colours[4])
		draw_rect(floor_rect, colours[0])
		# Flecks on the floor and cracks in the wall, in big pixels.
		for y: int in int(floor_rect.size.y / 16.0):
			for x: int in int(floor_rect.size.x / 16.0):
				var luck: float = _chance(x, y, 1 if which == &"bear" else 2)
				if luck < 0.16:
					draw_rect(Rect2(floor_rect.position + Vector2(x * 16, y * 16), Vector2(16, 8) if luck < 0.1 else Vector2(8, 8)), colours[1] if luck < 0.08 else colours[2])
		for x: int in int(floor_rect.size.x / 16.0):
			var luck: float = _chance(x, 0, 7 if which == &"bear" else 8)
			# The wall's foot, uneven, and a few seams up it.
			draw_rect(Rect2(floor_rect.position + Vector2(x * 16, -8.0 - roundf(luck * 2.0) * 4.0), Vector2(16, 8.0 + roundf(luck * 2.0) * 4.0)), colours[3])
			if luck > 0.72:
				draw_rect(Rect2(floor_rect.position + Vector2(x * 16 + 4, -WALL + 12.0 + roundf(luck * 30.0)), Vector2(4, 36.0 + roundf(luck * 28.0))), colours[3])
			elif luck < 0.2 and which == &"wolf":
				# Roots hang down the den's wall.
				draw_rect(Rect2(floor_rect.position + Vector2(x * 16 + 4, -WALL), Vector2(4, 28.0 + roundf(luck * 220.0))), Color("8a6a44"))
		# The way out: daylight, or the night, in the back wall.
		var door: Vector2 = floor_rect.position + Vector2((DOOR_COLUMN + 0.5) * Biome.CELL, 0.0)
		var sky: Color = Color("2c3558") if DayClock.is_night() else Color("ffeeb8")
		draw_rect(Rect2(door + Vector2(-40, -96), Vector2(80, 96)), Color("2a2220"))
		draw_rect(Rect2(door + Vector2(-32, -80), Vector2(64, 80)), sky)
		draw_rect(Rect2(door + Vector2(-24, -88), Vector2(48, 8)), sky)
		draw_rect(Rect2(door + Vector2(-32, -20), Vector2(64, 20)), sky.darkened(0.12))
