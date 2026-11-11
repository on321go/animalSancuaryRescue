class_name BrushGame
extends Control
## Bath and Brush: a close-up of one animal with smudges to rub away.
## Swipe (or tap) on a smudge to clean it; each one bursts into sparkles.
## It cannot be failed and has no timer. The arrow leaves without finishing,
## and the animal simply stays dirty until next time.

## How big the animal is drawn, whatever its size in the world.
const CLOSE_UP_SCALE: float = 5.6
const SMUDGE_COUNT: int = 5
const SMUDGE_RADIUS: float = 26.0
const BRUSH_RADIUS: float = 44.0
## Pixels of rubbing needed to clean one smudge.
const RUB_DISTANCE: float = 240.0
## A tap cleans this much of a smudge, so swiping is not required.
const TAP_CLEAN: float = 0.34

var _record: Dictionary
var _species: SpeciesData
var _holder: Node2D
var _visual: Node2D
var _overlay: Control
var _back: IconButton
## Each smudge: { "at": Vector2 (screen), "dirt": float 1..0, "seed": float }
var _smudges: Array[Dictionary] = []
## Each sparkle: { "at", "velocity", "life" }
var _sparkles: Array[Dictionary] = []
var _brushing: bool = false
var _pointer: Vector2
var _done: bool = false
## Axis of a hidden trait found out by this bath, or "".
var _discovery: String = ""
var _done_time: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_holder = Node2D.new()
	add_child(_holder)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_back = IconButton.new()
	_back.icon = &"back"
	_back.custom_minimum_size = Vector2(96, 96)
	_back.position = Vector2(24, 24)
	_back.size = Vector2(96, 96)
	_back.pressed.connect(_leave)
	add_child(_back)
	Events.brush_requested.connect(open)


func open(animal_uid: String) -> void:
	_record = GameState.animals[animal_uid]
	_discovery = ""
	_species = GameState.species_by_id(_record.species_id)
	if is_instance_valid(_visual):
		_visual.queue_free()
	_visual = _species.visual_scene.instantiate()
	_holder.add_child(_visual)
	_holder.scale = Vector2.ONE * CLOSE_UP_SCALE
	_holder.position = _animal_feet()
	_visual.call(&"set_species", _species)
	GameState.dress(_visual, _record)
	_visual.call(&"set_healing", CareSystem.progress(_record, _species.care_days))
	_visual.call(&"play", &"idle")
	_place_smudges()
	_sparkles.clear()
	_done = false
	_brushing = false
	_back.visible = true
	_set_player_input(false)
	visible = true
	queue_redraw()


func smudges_left() -> int:
	var count: int = 0
	for smudge: Dictionary in _smudges:
		if smudge.dirt > 0.0:
			count += 1
	return count


func _animal_feet() -> Vector2:
	return Vector2(size.x / 2.0, size.y / 2.0 + 200.0)


## Smudges sit on the animal's body and head, in close-up screen positions.
func _place_smudges() -> void:
	_smudges.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	# Spots on the placeholder, in the visual's own coordinates: chest, belly,
	# back, tail and ears. Nothing over the face, so its eyes stay visible.
	# The top spot sits on the ears, or on the crown of the head without long ears.
	var top: Vector2 = Vector2(3, -56)
	match _species.ear_shape:
		SpeciesData.EarShape.POINTY:
			top = Vector2(4, -47)
		SpeciesData.EarShape.NONE:
			top = Vector2(2, -44)
	var patches: Array[Array] = [
		[Vector2(6, -20), 5.0], [Vector2(-2, -7), 6.0], [Vector2(-10, -18), 5.0],
		[Vector2(-17, -11), 3.0], [top, 3.0 if top.y > -50.0 else 4.0],
	]
	var attempts: int = 0
	while _smudges.size() < SMUDGE_COUNT and attempts < 400:
		attempts += 1
		var patch: Array = patches[_smudges.size() % patches.size()]
		var local: Vector2 = (
			(patch[0] as Vector2)
			+ Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf() * (patch[1] as float)
		)
		var at: Vector2 = _animal_feet() + local * CLOSE_UP_SCALE
		var crowded: bool = false
		for other: Dictionary in _smudges:
			if (other.at as Vector2).distance_to(at) < SMUDGE_RADIUS * 1.3:
				crowded = true
		if not crowded or attempts > 300:
			_smudges.append({"at": at, "dirt": 1.0, "seed": rng.randf() * TAU})


func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_brushing = click.pressed
		_pointer = click.position
		if click.pressed:
			_rub(click.position, RUB_DISTANCE * TAP_CLEAN)
		_overlay.queue_redraw()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and _brushing:
		_pointer = motion.position
		_rub(motion.position, motion.relative.length())


## Clean whatever is under the brush by an amount of rubbing, in pixels.
func _rub(at: Vector2, distance: float) -> void:
	for smudge: Dictionary in _smudges:
		if smudge.dirt <= 0.0:
			continue
		if (smudge.at as Vector2).distance_to(at) > SMUDGE_RADIUS + BRUSH_RADIUS * 0.6:
			continue
		smudge.dirt = maxf(0.0, smudge.dirt - distance / RUB_DISTANCE)
		if smudge.dirt <= 0.0:
			_burst(smudge.at, 9)
			_visual.call(&"play", &"hop")
			get_tree().create_timer(0.35).timeout.connect(_settle)
	if smudges_left() == 0 and not _done:
		_finish()


func _settle() -> void:
	if not _done and is_instance_valid(_visual):
		_visual.call(&"play", &"idle")


func _finish() -> void:
	_done = true
	_brushing = false
	_back.visible = false
	_visual.call(&"play", &"happy")
	for i: int in 5:
		_burst(_animal_feet() + Vector2(randf_range(-140, 140), randf_range(-260, -40)), 8)
	# A good bath can teach the player something about the animal.
	_discovery = GameState.discover_trait(_record)
	_done_time = 0.0
	if _discovery != "":
		_burst(_discovery_at(), 14)
	get_tree().create_timer(3.0 if _discovery != "" else 1.6).timeout.connect(_close.bind(true))


func _discovery_at() -> Vector2:
	return Vector2(size.x / 2.0 + 250.0, size.y / 2.0 - 90.0)


func _leave() -> void:
	_close(false)


func _close(completed: bool) -> void:
	if not visible:
		return
	visible = false
	_set_player_input(true)
	Events.brush_finished.emit(_record.uid, completed)


func _burst(at: Vector2, count: int) -> void:
	for i: int in count:
		_sparkles.append(
			{
				"at": at,
				"velocity": Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60.0, 190.0),
				"life": randf_range(0.5, 0.9),
			}
		)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _done:
		_done_time += delta
	for sparkle: Dictionary in _sparkles:
		sparkle.at += sparkle.velocity * delta
		sparkle.velocity *= 0.94
		sparkle.life -= delta
	_sparkles = _sparkles.filter(func(sparkle: Dictionary) -> bool: return sparkle.life > 0.0)
	_overlay.queue_redraw()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


## Behind the animal: a soft backdrop and a rug.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("cfeaf2"))
	var feet: Vector2 = _animal_feet()
	for i: int in 7:
		var bubble: Vector2 = Vector2(size.x * (0.08 + 0.14 * i), size.y * (0.2 + 0.12 * ((i * 3) % 4)))
		draw_circle(bubble, 18.0 + 6.0 * (i % 3), Color(1, 1, 1, 0.45))
	draw_set_transform(feet + Vector2(0, 8), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 250.0, Color("9cc7d6"))
	draw_circle(Vector2.ZERO, 215.0, Color("f6efe0"))
	draw_set_transform(Vector2.ZERO)


## In front of the animal: smudges, sparkles, the tally and the brush.
func _draw_overlay() -> void:
	var canvas: Control = _overlay
	for smudge: Dictionary in _smudges:
		if smudge.dirt <= 0.0:
			continue
		var at: Vector2 = smudge.at
		var radius: float = SMUDGE_RADIUS * (0.55 + 0.45 * smudge.dirt)
		var mud: Color = Color(0.45, 0.33, 0.22, 0.35 + 0.55 * smudge.dirt)
		for i: int in 4:
			var blob: Vector2 = Vector2.RIGHT.rotated(smudge.seed + TAU * i / 4.0) * radius * 0.45
			canvas.draw_circle(at + blob, radius * 0.62, mud)
		canvas.draw_circle(at, radius * 0.7, mud)
	for sparkle: Dictionary in _sparkles:
		var arm: float = 9.0 * clampf(sparkle.life * 2.0, 0.0, 1.0)
		var glow: Color = Color(1.0, 0.86, 0.3, clampf(sparkle.life * 2.0, 0.0, 1.0))
		canvas.draw_line(sparkle.at - Vector2(arm, 0), sparkle.at + Vector2(arm, 0), glow, 3.0, true)
		canvas.draw_line(sparkle.at - Vector2(0, arm), sparkle.at + Vector2(0, arm), glow, 3.0, true)
	# Tally along the top: one dot per smudge, a star once it is clean.
	var total: int = _smudges.size()
	var cleaned: int = total - smudges_left()
	for i: int in total:
		var dot: Vector2 = Vector2(size.x / 2.0 + (i - (total - 1) / 2.0) * 46.0, 62.0)
		if i < cleaned:
			_draw_star(canvas, dot, 17.0, Color("ffc93f"))
		else:
			canvas.draw_circle(dot, 11.0, Color(0.45, 0.33, 0.22, 0.55))
	if _done and _discovery != "":
		# Something new about this animal: its picture pops up beside it.
		var pop: float = clampf(_done_time * 3.0, 0.0, 1.0)
		var grow: float = pop * (1.0 + 0.06 * sin(_time * 6.0))
		var at: Vector2 = _discovery_at()
		for i: int in 8:
			var ray: Vector2 = Vector2.RIGHT.rotated(_time * 0.8 + TAU * i / 8.0)
			canvas.draw_line(at + ray * 84.0 * grow, at + ray * 106.0 * grow, Color("ffc93f"), 6.0, true)
		TraitIcons.draw(canvas, _discovery, _record.traits[_discovery], at, 2.4 * grow)
		if pop >= 1.0:
			var font: Font = get_theme_default_font()
			var text: String = TraitIcons.label(_record.traits[_discovery])
			var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			canvas.draw_string(font, at + Vector2(-width / 2.0, 116), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("5a4a42"))
	if _brushing and not _done:
		# The brush follows the finger, offset so the finger does not hide it.
		var head: Vector2 = _pointer + Vector2(0, -6)
		canvas.draw_rect(Rect2(head + Vector2(-30, -16), Vector2(60, 20)), Color("d98a5f"))
		for i: int in 7:
			var x: float = head.x - 26.0 + i * 8.6
			canvas.draw_line(Vector2(x, head.y + 4), Vector2(x, head.y + 20), Color("fff3d6"), 4.0, true)
		canvas.draw_line(head + Vector2(30, -6), head + Vector2(74, -30), Color("b9693f"), 10.0, true)


static func _draw_star(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 10:
		var r: float = radius if i % 2 == 0 else radius * 0.45
		points.append(center + Vector2.UP.rotated(TAU * i / 10.0) * r)
	canvas.draw_colored_polygon(points, color)
