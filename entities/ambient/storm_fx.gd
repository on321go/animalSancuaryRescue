class_name StormFx
extends Node2D
## What a storm adds to the rain: a lightning strike now and then, with a
## brief pale flash of the whole view, and gusts of wind crossing it. The two
## pictures are from the PVFX Foundry effects pack (CC0), its hard-edged
## versions, drawn at twice their size like the packs' other pieces. It
## lives on a layer of its own over the world and under the HUD, so the
## day's light does not dim it: lightning is as white at night as by day.
## Nothing is drawn indoors. A strike only ever lands on open ground, well
## away from the player, any animal or person, the sanctuary and the town.

const STRIKE: Texture2D = preload("res://art/effects/pixel/lightning_strike.png")
const GUST: Texture2D = preload("res://art/effects/pixel/wind_gust.png")
## A frame's size in its sheet, the frames in it, and seconds a frame.
const STRIKE_SIZE: Vector2 = Vector2(96, 128)
const STRIKE_FRAMES: int = 18
const STRIKE_FRAME: float = 0.08
## The foot of the bolt in its frame.
const STRIKE_PIVOT: Vector2 = Vector2(38, 118)
const GUST_SIZE: Vector2 = Vector2(96, 48)
const GUST_FRAMES: int = 13
const GUST_FRAME: float = 0.1
## Both sheets are eight frames across.
const ACROSS: int = 8
## A pack pixel is two of the world's.
const BIG: float = 2.0
## Seconds between strikes, and between gusts.
const STRIKE_EVERY: Vector2 = Vector2(8.0, 20.0)
const GUST_EVERY: Vector2 = Vector2(2.5, 6.0)
## How far a gust drifts left a second, with the rain.
const GUST_DRIFT: float = 150.0
## How far a strike keeps from the player, and from anyone or anything else.
const OFF_PLAYER: float = 300.0
const OFF_OTHERS: float = 220.0
## The flash: how pale, and how long it takes to go.
const FLASH: float = 0.3
const FLASH_SECONDS: float = 0.4
const KEEP_OFF: Array[StringName] = [&"interactable", &"animal", &"resident", &"hen", &"chick", &"pal", &"townsperson", &"wagon", &"hiding_place", &"coop"]

## Strikes so far, and the flash now, from 1 down to 0.
var struck: int = 0
var flash: float = 0.0

## Each [where, seconds old].
var _strikes: Array[Array] = []
var _gusts: Array[Array] = []
var _next_strike: float = 3.0
var _next_gust: float = 1.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Whether the storm shows where the player is: not indoors.
func showing() -> bool:
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	return Weather.storm_amount > 0.5 and island != null and not island.under_roof()


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta / FLASH_SECONDS)
	for list: Array[Array] in [_strikes, _gusts]:
		for one: Array in list:
			one[1] += delta
	_strikes = _strikes.filter(func(one: Array) -> bool: return one[1] < STRIKE_FRAMES * STRIKE_FRAME)
	_gusts = _gusts.filter(func(one: Array) -> bool: return one[1] < GUST_FRAMES * GUST_FRAME)
	if showing():
		_next_strike -= delta
		if _next_strike <= 0.0:
			strike()
		_next_gust -= delta
		if _next_gust <= 0.0:
			_next_gust = randf_range(GUST_EVERY.x, GUST_EVERY.y)
			var view: Rect2 = _view()
			_gusts.append([view.position + Vector2(randf_range(0.2, 1.0), randf_range(0.1, 0.9)) * view.size, 0.0])
	elif not _strikes.is_empty() or not _gusts.is_empty():
		_strikes.clear()
		_gusts.clear()
		flash = 0.0
	queue_redraw()


## Lightning now: the flash, and a bolt where there is open ground in view
## for one. Returns where it landed, or Vector2.INF with nowhere safe.
func strike() -> Vector2:
	_next_strike = randf_range(STRIKE_EVERY.x, STRIKE_EVERY.y)
	flash = 1.0
	struck += 1
	var at: Vector2 = _open_ground()
	if at != Vector2.INF:
		_strikes.append([at, 0.0])
	return at


## The part of the world on the screen.
func _view() -> Rect2:
	return get_canvas_transform().affine_inverse() * get_viewport_rect()


func _open_ground() -> Vector2:
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	if island == null:
		return Vector2.INF
	var view: Rect2 = _view().grow(-90.0)
	if not view.has_area():
		return Vector2.INF
	var others: Array[Vector2] = []
	for group: StringName in KEEP_OFF:
		for node: Node in get_tree().get_nodes_in_group(group):
			var thing: Node2D = node as Node2D
			if thing:
				others.append(thing.global_position)
	for _try: int in 24:
		# Low enough in the view that the whole bolt is on the screen.
		var at: Vector2 = view.position + Vector2(randf(), randf()) * view.size
		at.y = maxf(at.y, minf(view.position.y + STRIKE_PIVOT.y * BIG - 90.0, view.end.y))
		var cell: Vector2i = island.world_to_cell(at)
		if not island.is_walkable(cell) or Island.PIXEL_WET.has(island.terrain_at(cell)):
			continue
		if island.player and at.distance_to(island.player.global_position) < OFF_PLAYER:
			continue
		if island.sanctuary and island.sanctuary.rect_world().grow(OFF_OTHERS).has_point(at):
			continue
		if island.town and island.town.contains(at):
			continue
		if others.any(func(other: Vector2) -> bool: return other.distance_to(at) < OFF_OTHERS):
			continue
		return island.cell_to_world(cell)
	return Vector2.INF


func _frame(size: Vector2, index: int) -> Rect2:
	return Rect2(Vector2(index % ACROSS, index / ACROSS) * size, size)


func _draw() -> void:
	# Gusts are lit like the world they blow across.
	# Gusts are lit like the world they blow across, but only half as much,
	# so they still read in a storm's light and at night.
	var lit: Color = Color.WHITE.lerp(DayClock.light() * Weather.light(), 0.5)
	for gust: Array in _gusts:
		var index: int = mini(int(gust[1] / GUST_FRAME), GUST_FRAMES - 1)
		var at: Vector2 = (gust[0] as Vector2) - Vector2(gust[1] * GUST_DRIFT, 0.0)
		# The picture blows right; the rain is driven left, so it is turned.
		draw_set_transform((at / BIG).round() * BIG, 0.0, Vector2(-BIG, BIG))
		draw_texture_rect_region(GUST, Rect2(-GUST_SIZE / 2.0, GUST_SIZE), _frame(GUST_SIZE, index), lit)
	draw_set_transform(Vector2.ZERO)
	if flash > 0.0:
		draw_rect(_view().grow(8.0), Color(0.93, 0.96, 1.0, FLASH * flash))
	for bolt: Array in _strikes:
		var index: int = mini(int(bolt[1] / STRIKE_FRAME), STRIKE_FRAMES - 1)
		draw_texture_rect_region(STRIKE, Rect2((bolt[0] as Vector2) - STRIKE_PIVOT * BIG, STRIKE_SIZE * BIG), _frame(STRIKE_SIZE, index))
