class_name Hen
extends Interactable
## One of a coop's hens. By day she potters about near her coop, on the
## sanctuary's own land; at dusk she walks in, and in the morning she is out
## again. She is walked through and needs no care. A tap gives a hop and a
## heart. She is Joey's picture, moved by code like every other animal.

const PICTURE: String = "res://art/farm/pixel/hen.png"
## How far from the coop she wanders, and how fast she walks.
const ROAM: float = Biome.CELL * 3.0
const SPEED: float = 60.0

## Where she goes in and comes out: the ground in front of her coop.
var home: Vector2
## True while she is in the coop for the night.
var inside: bool = false

var _sanctuary: Sanctuary
var _walk: Tween
var _wait: float = 1.0
var _time: float = 0.0
var _facing: float = 1.0
var _moving: bool = false
## Falls from 1 to 0 after a tap: the happy hop.
var _happy: float = 0.0
## True while the player is on the way to her: she waits.
var _held: bool = false

static var _texture: Texture2D


static func make(at: Vector2, sanctuary: Sanctuary) -> Hen:
	var hen: Hen = Hen.new()
	hen.home = at
	hen.position = at
	hen._sanctuary = sanctuary
	return hen


func _init() -> void:
	pick_offset = Vector2(0, -26)
	pick_radius = 34.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	add_to_group(&"hen")
	_wait = randf_range(0.5, 2.5)
	_facing = 1.0 if randf() < 0.5 else -1.0
	if DayClock.is_dusk():
		_set_inside(true)


func is_hit(world_pos: Vector2) -> bool:
	return not inside and super.is_hit(world_pos)


func on_targeted() -> void:
	_held = true
	_stop()


func on_untargeted() -> void:
	_held = false


func _on_interact(by: Player) -> void:
	_held = false
	if inside:
		return
	_facing = signf(by.position.x - position.x) if absf(by.position.x - position.x) > 1.0 else _facing
	_happy = 1.0
	_wait = 1.6
	var emote: Emote = Emote.new()
	emote.kind = Emote.Kind.HEART
	emote.position = Vector2(0, -_picture().get_height() - 12.0)
	add_child(emote)


func _process(delta: float) -> void:
	_time += delta
	_happy = maxf(0.0, _happy - delta * 0.8)
	if inside:
		# Out again in the morning.
		if not DayClock.is_dusk():
			_set_inside(false)
		return
	queue_redraw()
	if _moving or _held:
		return
	if DayClock.is_dusk():
		_go(home, _set_inside.bind(true))
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(2.0, 5.0)
		for _try: int in 8:
			var target: Vector2 = home + Vector2(randf_range(-ROAM, ROAM), randf_range(-ROAM, ROAM))
			if _clear_way(target):
				_go(target)
				break


## True when she can walk straight there over the sanctuary's open ground.
## The cell she stands on does not count: she starts at the coop's foot.
func _clear_way(target: Vector2) -> bool:
	var from_cell: Vector2i = _sanctuary.cell_at(position)
	var steps: int = maxi(1, ceili(position.distance_to(target) / 16.0))
	for i: int in range(1, steps + 1):
		var at: Vector2 = position.lerp(target, float(i) / steps)
		if _sanctuary.cell_at(at) != from_cell and not _sanctuary.hen_ground(at):
			return false
	return _sanctuary.hen_ground(target)


func _go(target: Vector2, then: Callable = Callable()) -> void:
	_stop()
	if absf(target.x - position.x) > 1.0:
		_facing = signf(target.x - position.x)
	_moving = true
	_walk = create_tween()
	_walk.tween_property(self, "position", target, maxf(0.05, position.distance_to(target) / SPEED))
	_walk.tween_callback(func() -> void:
		_moving = false
		if then.is_valid():
			then.call()
	)


func _stop() -> void:
	if _walk and _walk.is_valid():
		_walk.kill()
	_moving = false


func _set_inside(now_inside: bool) -> void:
	_stop()
	inside = now_inside
	visible = not inside
	position = home
	_wait = randf_range(0.5, 2.5)


func _draw() -> void:
	super._draw()
	var picture: Texture2D = _picture()
	var extent: Vector2 = picture.get_size()
	var lift: float = 0.0
	var squash: float = 1.0
	if _happy > 0.0:
		lift = absf(sin(_time * 8.0)) * 14.0 * _happy
	elif _moving:
		lift = absf(sin(_time * 9.0)) * 6.0
	else:
		squash = 1.0 + sin(_time * 2.5) * 0.03
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, extent.x * 0.36, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, -roundf(lift)), 0.0, Vector2(_facing, squash))
	draw_texture(picture, Vector2(-roundf(extent.x / 2.0), 1.0 - extent.y))
	draw_set_transform(Vector2.ZERO)


static func _picture() -> Texture2D:
	if _texture == null:
		_texture = load(PICTURE)
	return _texture
