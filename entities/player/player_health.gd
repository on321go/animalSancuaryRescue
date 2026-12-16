class_name PlayerHealth
extends Node2D
## The player's pool of health (Design Bible: 'The health pool'). Only an
## undead's swipe takes from it (Undead): a bear's or a wolf's visit never
## does. It is GameState.max_health() for her level, whatever her class, and
## nothing of it is saved: it is full each morning, after a load and on a new
## level, and it comes back by itself once she has gone REGEN_AFTER seconds
## unhit.
##
## It is shown as a small green bar over her head while she is below full or
## within SHOW_CELLS of an undead. Hit, she flashes red, the part lost
## flashes white and drops, and under a quarter the bar pulses.
##
## Emptied, she is knocked out and never killed: she falls where she stands,
## the pals along and the Hunter's dog at her side (her pals from home with
## none along) run up and pull her a little way towards home, the screen
## goes dark and she wakes at the sanctuary by the pal space with the pool
## full. She loses nothing and no time passes.

const MERCY: float = 0.6
const REGEN_AFTER: float = 6.0
const REGEN_RATE: float = 2.0
const SHOW_CELLS: float = 12.0
const LOW: float = 0.25
const FLASH: float = 0.3
const BAR: Vector2 = Vector2(56, 8)
const BAR_AT: Vector2 = Vector2(0, -112)
const HURT_TINT: Color = Color(1.0, 0.72, 0.68)
## Knocked out: how long she lies before help comes, how long they take to
## reach her, how far and how long they pull her, and the fades.
const LIE_SECONDS: float = 0.5
const RUN_SECONDS: float = 0.8
const DRAG_CELLS: float = 1.5
const DRAG_SECONDS: float = 0.9
const FADE_SECONDS: float = 0.45
## A helper farther off than this turns up this far away, on the way home.
const HELP_CELLS: float = 9.0
const NOTE_PALS: String = "Your pals brought you home"
const NOTE_DOG: String = "Your dog brought you home"
const NOTE_ALONE: String = "You woke at the sanctuary"

## Sent as she falls, and as she wakes at the sanctuary.
signal knocked_out
signal woke

var health: float = 0.0
## Knocked out and not yet awake.
var out: bool = false
## For whoever is counting: swipes that took from the pool, times knocked
## out, who helped last time and what the note said.
var hits: int = 0
var knock_outs: int = 0
var helpers: int = 0
var note: String = ""

var _top: int = 0
var _unhit: float = REGEN_AFTER
var _mercy: float = 0.0
var _flash: float = 0.0
var _lost_from: float = 0.0
var _near: bool = false
var _near_think: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	z_index = 2
	_top = GameState.max_health()
	health = _top


func top() -> int:
	return _top


## Whether a swipe can land just now: not while she is out, and not in the
## moment after another has landed.
func can_be_hit() -> bool:
	return not out and _mercy <= 0.0


## Whether the bar is showing.
func shown() -> bool:
	var who: Player = get_parent() as Player
	return who != null and not who.is_driving() and (health < _top or _near)


func fill() -> void:
	health = _top
	_unhit = REGEN_AFTER


## A swipe has landed: `amount` is taken. False if it could not land.
func hurt(amount: int) -> bool:
	if not can_be_hit():
		return false
	hits += 1
	_lost_from = health
	health = maxf(0.0, health - amount)
	_flash = FLASH
	_mercy = MERCY
	_unhit = 0.0
	var who: Player = get_parent() as Player
	if who != null:
		who.visual.modulate = HURT_TINT
		var red: Tween = who.visual.create_tween()
		red.tween_property(who.visual, "modulate", Color.WHITE, 0.25)
	if health <= 0.0:
		_fall()
	return true


func _process(delta: float) -> void:
	_time += delta
	var now: int = GameState.max_health()
	if now != _top:
		# A level grows the pool and fills it.
		if now > _top:
			health = now
		_top = now
		health = minf(health, _top)
	_mercy = maxf(0.0, _mercy - delta)
	_flash = maxf(0.0, _flash - delta)
	if not out:
		_unhit += delta
		if _unhit >= REGEN_AFTER and health < _top:
			health = minf(_top, health + REGEN_RATE * delta)
	_near_think -= delta
	if _near_think <= 0.0:
		_near_think = 0.25
		_near = Undead.near(get_tree(), global_position, SHOW_CELLS)
	queue_redraw()


## Knocked out. The animals bring her home.
func _fall() -> void:
	var who: Player = get_parent() as Player
	var island: Island = who._biome as Island if who != null else null
	if who == null or island == null:
		fill()
		return
	out = true
	knock_outs += 1
	who.input_enabled = false
	knocked_out.emit()
	var tip: Tween = who.visual.create_tween()
	tip.tween_property(who.visual, "rotation", PI / 2.0, 0.25).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(LIE_SECONDS).timeout
	if not is_inside_tree():
		return
	var spot: Vector2 = wake_spot(island)
	var home_way: Vector2 = (spot - who.position).normalized() if spot != who.position else Vector2.RIGHT
	if island.in_den():
		# In a den home is by the way out, and the room she fell in is whole
		# again when she comes back.
		island.den_room.fell()
		var out_at: Vector2 = island.den_room.entry(island.den_room.room_at(who.position))
		home_way = (out_at - who.position).normalized() if out_at.distance_to(who.position) > 8.0 else Vector2.LEFT
	# Who helps: the pals along and the dog at her side; with none, the pals
	# from home.
	var along: Array[Node2D] = []
	var from_home: Array[Node2D] = []
	for node: Node in get_tree().get_nodes_in_group(&"pal"):
		var pal: Pal = node as Pal
		if pal == null:
			continue
		if pal.mode == Pal.Mode.ALONG:
			along.append(pal)
		else:
			from_home.append(pal)
	var dog: Dog = Dog.find(get_tree())
	var has_dog: bool = dog != null and dog.mode == Dog.Mode.SIDE
	if has_dog:
		along.append(dog)
	var helping: Array[Node2D] = along if not along.is_empty() else from_home
	helpers = helping.size()
	note = NOTE_ALONE if helping.is_empty() else (NOTE_DOG if has_dog and helping.size() == 1 else NOTE_PALS)
	for i: int in helping.size():
		var one: Node2D = helping[i]
		one.set_process(false)
		one.modulate.a = 1.0
		var pal: Pal = one as Pal
		if pal != null:
			if pal._roam_tween:
				pal._roam_tween.kill()
			if pal.charging != Pal.Charge.NONE:
				pal._end_charge()
			pal._set_moving(true, true)
			pal._face(who.position.x - pal.position.x)
		if one.position.distance_to(who.position) > HELP_CELLS * Biome.CELL:
			one.position = who.position + home_way.rotated((i - (helping.size() - 1) / 2.0) * 0.3) * HELP_CELLS * Biome.CELL
		var beside: Vector2 = who.position + home_way * 44.0 + home_way.orthogonal() * (i - (helping.size() - 1) / 2.0) * 40.0
		var run: Tween = one.create_tween()
		run.tween_property(one, "position", beside, RUN_SECONDS).set_ease(Tween.EASE_OUT)
	if not helping.is_empty():
		await get_tree().create_timer(RUN_SECONDS).timeout
		if not is_inside_tree():
			return
		# They pull her a little way towards home, as far as there is ground.
		var pull: Vector2 = Vector2.ZERO
		for i: int in range(1, int(DRAG_CELLS * 4.0) + 1):
			var at: Vector2 = who.position + home_way * Biome.CELL * i / 4.0
			if not island.is_walkable(island.world_to_cell(at)):
				break
			pull = at - who.position
		for one: Node2D in [who] + helping:
			var drag: Tween = one.create_tween()
			drag.tween_property(one, "position", one.position + pull, DRAG_SECONDS)
		await get_tree().create_timer(DRAG_SECONDS - FADE_SECONDS).timeout
		if not is_inside_tree():
			return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 5
	var dark: ColorRect = ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dark)
	island.add_child(layer)
	var fade: Tween = layer.create_tween()
	fade.tween_property(dark, ^"color:a", 1.0, FADE_SECONDS)
	await fade.finished
	if not is_inside_tree():
		return
	# Home: her, whoever follows her, the pals and the dog, and the wagon if
	# it was left out.
	who.visual.rotation = 0.0
	for one: Node2D in helping:
		one.set_process(true)
		var pal: Pal = one as Pal
		if pal != null:
			pal._set_moving(false, true)
			if pal.mode != Pal.Mode.ALONG:
				pal.position = pal._home
	island._arrive_at(spot)
	var cell: Vector2i = island.world_to_cell(spot)
	if island.wagon and island.wagon.is_parked() and not island.sanctuary.contains(island.wagon.position):
		island.wagon.position = island.cell_to_world(island.nearest_walkable(cell + Vector2i(2, 1)))
	for node: Node in get_tree().get_nodes_in_group(&"animal"):
		var animal: Animal = node as Animal
		if animal and animal.befriended and animal.get_parent() == island.entities:
			animal.teleport(island.cell_to_world(island.nearest_walkable(cell + Vector2i(-1, 1))))
	fill()
	_mercy = 0.0
	out = false
	Events.journey_noted.emit(note)
	var clear: Tween = layer.create_tween()
	clear.tween_interval(0.15)
	clear.tween_property(dark, ^"color:a", 0.0, FADE_SECONDS)
	await clear.finished
	layer.queue_free()
	if not is_inside_tree():
		return
	who.input_enabled = true
	woke.emit()


## Where she wakes: on the ground just below the middle of the pal space.
static func wake_spot(island: Island) -> Vector2:
	var sanctuary: Sanctuary = island.sanctuary
	var rect: Rect2i = sanctuary.pal_rect
	var at: Vector2 = sanctuary.position + Vector2(rect.position.x + rect.size.x / 2.0, rect.end.y + 1.0) * Biome.CELL
	return island.cell_to_world(island.nearest_walkable(island.world_to_cell(at)))


func _draw() -> void:
	if out:
		# Stars going round over her where she lies.
		for i: int in 3:
			var turn: float = _time * 4.0 + i * TAU / 3.0
			var star: Vector2 = (Vector2(56, -34) + Vector2(cos(turn) * 18.0, sin(turn) * 7.0)).round()
			draw_rect(Rect2(star - Vector2(4, 4), Vector2(8, 8)), Color("5a4a42"))
			draw_rect(Rect2(star - Vector2(2, 2), Vector2(4, 4)), Color("ffc93f"))
		return
	if not shown():
		return
	var corner: Vector2 = (BAR_AT - Vector2(BAR.x / 2.0, 0.0)).round()
	draw_rect(Rect2(corner - Vector2(2, 2), BAR + Vector2(4, 4)), Color("5a4a42"))
	draw_rect(Rect2(corner, BAR), Color("fff7e8"))
	var part: float = clampf(health / maxf(1.0, _top), 0.0, 1.0)
	if _flash > 0.0:
		draw_rect(Rect2(corner, Vector2(roundf(BAR.x * clampf(_lost_from / maxf(1.0, _top), 0.0, 1.0)), BAR.y)), Color.WHITE)
	var green: Color = Color("5fbf5f")
	if part <= LOW:
		green = green.lerp(Color("ff6f8f"), 0.5 + 0.5 * sin(_time * 10.0))
	if part > 0.0:
		draw_rect(Rect2(corner, Vector2(maxf(2.0, roundf(BAR.x * part)), BAR.y)), green)
