class_name Chick
extends Interactable
## One of a coop's chicks. By day it trots after one of the coop's hens,
## never far from her; when she goes in at dusk it is in with her, and out
## again with her in the morning. It is walked through and needs no care.
## A tap gives a hop and a heart. Drawn in big pixels, like an egg.

## One drawn pixel, in the game's pixels: the packs' size.
const DOT: float = 2.0
## Facing right: outline, down, a wing's shade, the eye, beak and feet.
const CHICK: PackedStringArray = [
	"..kkkk....",
	".kyyyyk...",
	"kyyyyeyk..",
	"kyyyyyyook",
	"kyyhhyyk..",
	".kyyyyyk..",
	"..kkkkk...",
	"...o.o....",
]
const INK: Dictionary[String, Color] = {
	"k": Color("7a5a16"), "y": Color("ffd84a"), "h": Color("e8b62e"), "e": Color("3a2a20"), "o": Color("f28c38"),
}
## How near its hen it keeps, and how fast it runs to keep up.
const NEAR: float = 30.0
const SPEED: float = 90.0

## The hen it follows.
var leader: Hen
var inside: bool = false

var _sanctuary: Sanctuary
var _walk: Tween
var _wait: float = 0.5
var _time: float = 0.0
var _facing: float = 1.0
var _moving: bool = false
var _happy: float = 0.0
var _held: bool = false


static func make(behind: Hen, sanctuary: Sanctuary) -> Chick:
	var chick: Chick = Chick.new()
	chick.leader = behind
	chick.position = behind.position
	chick._sanctuary = sanctuary
	return chick


## A chick with the middle of its feet on `foot`, facing right or left.
static func draw_chick(canvas: CanvasItem, foot: Vector2, facing: float = 1.0, dot: float = DOT) -> void:
	var wide: int = CHICK[0].length()
	for y: int in CHICK.size():
		for x: int in wide:
			var letter: String = CHICK[y][x if facing > 0.0 else wide - 1 - x]
			if letter != ".":
				canvas.draw_rect(Rect2(foot + Vector2(x - wide / 2.0, y - CHICK.size()) * dot, Vector2(dot, dot)), INK[letter])


func _init() -> void:
	pick_offset = Vector2(0, -8)
	pick_radius = 20.0


func _ready() -> void:
	add_to_group(&"chick")
	_wait = randf_range(0.2, 1.2)
	_follow_inside()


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
	emote.position = Vector2(0, -CHICK.size() * DOT - 12.0)
	add_child(emote)


func _process(delta: float) -> void:
	if leader == null or not is_instance_valid(leader):
		return
	_time += delta
	_happy = maxf(0.0, _happy - delta * 0.8)
	_follow_inside()
	if inside:
		return
	queue_redraw()
	if _moving or _held:
		return
	_wait -= delta
	# It runs after her at once when she has got away, and potters otherwise.
	if _wait <= 0.0 or position.distance_to(leader.position) > NEAR * 1.6:
		_wait = randf_range(0.8, 2.4)
		var target: Vector2 = leader.position + Vector2(randf_range(-NEAR, NEAR), randf_range(-NEAR * 0.6, NEAR * 0.6))
		if not _sanctuary.hen_ground(target) or leader.hidden_at(target, 12.0, 0.0):
			target = leader.position
		_go(target)


## In the coop while its hen is, and out beside her when she comes out.
func _follow_inside() -> void:
	if leader == null or not is_instance_valid(leader) or inside == leader.inside:
		return
	_stop()
	inside = leader.inside
	visible = not inside
	position = leader.position


func _go(target: Vector2) -> void:
	_stop()
	if absf(target.x - position.x) > 1.0:
		_facing = signf(target.x - position.x)
	_moving = true
	_walk = create_tween()
	_walk.tween_property(self, "position", target, maxf(0.05, position.distance_to(target) / SPEED))
	_walk.tween_callback(func() -> void: _moving = false)


func _stop() -> void:
	if _walk and _walk.is_valid():
		_walk.kill()
	_moving = false


func _draw() -> void:
	super._draw()
	var lift: float = 0.0
	if _happy > 0.0:
		lift = absf(sin(_time * 9.0)) * 10.0 * _happy
	elif _moving:
		lift = absf(sin(_time * 14.0)) * 3.0
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO)
	draw_chick(self, Vector2(0, -roundf(lift)), _facing)
