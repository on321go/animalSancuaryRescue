class_name Resident
extends Interactable
## A rescued animal living at the sanctuary. It asks for one thing at a time
## with a picture bubble, and tapping it walks the player over to help. The
## waits between needs grow as it settles in (see CareSystem). Three needs
## met, shown as dots, finish a stage's care round; then it mends, shown as
## a ring that fills. Colour comes back as stages add up.

const CARE_SECONDS: float = 1.6

## How often a wandering duckling heads for a duck pond instead.
const POND_CHANCE: float = 0.4

## The saved record for this animal, owned by GameState.
var record: Dictionary
var species: SpeciesData
var visual: Node2D
## Where it may roam once it is well enough to play (world pixels).
var roam_rect: Rect2

## The barn, told by the sanctuary: the ground outside its doors, the floor
## just inside them, and where animals walk about in there.
var barn_out: Vector2
var barn_in: Vector2
var barn_roam: Rect2

var _bubbles: Node2D
## In the barn. It goes in and comes out by itself, whenever its record's
## "barn" says it should be where it is not.
var _inside: bool = false
var _busy: bool = false
## Sitting in the wagon, ready to go to town.
var _riding: bool = false
## Asked, from the notice board's card, to wait in the wagon: on its way
## there, out of the barn first if it is in it.
var _wagon_wanted: bool = false
var _roam_tween: Tween
var _yard: Node
var _home: Vector2
var _roam_wait: float = 2.0
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Outside with a bear out: scared, on its bed, and not to be cared for until
## the bear has gone. Its mending keeps running.
var _cowering: bool = false
## Outside in a storm: on its bed under a shelter bubble, wanting a roof. It
## can still be cared for, and its mending keeps running.
var _huddling: bool = false


func setup(animal_record: Dictionary, world_pos: Vector2, roam: Rect2) -> void:
	record = animal_record
	species = GameState.species_by_id(record.species_id)
	position = world_pos
	_home = world_pos
	roam_rect = roam


func _ready() -> void:
	pick_offset = Vector2(0, -20)
	add_to_group(&"resident")
	visual = species.visual_scene.instantiate()
	add_child(visual)
	visual.scale = Vector2.ONE * species.visual_scale
	visual.call(&"set_species", species)
	GameState.dress(visual, record)
	_bubbles = Node2D.new()
	_bubbles.position = Vector2(0, -AnimalVisualPlaceholder.top(species) - 30.0)
	_bubbles.z_index = 5
	_bubbles.draw.connect(_draw_bubbles)
	add_child(_bubbles)
	Events.brush_finished.connect(_on_brush_finished)
	Events.adoption_completed.connect(_on_adoption_completed)
	Events.healing_advanced.connect(_on_healing_advanced)
	# A piece put down where it stands in the barn: it moves off at once.
	Events.furniture_moved.connect(func(_id: StringName) -> void:
		if _inside and not HomeRoom.barn_free().has(Vector2i(((position - HomeRoom.barn_roam().position) / Biome.CELL).floor())):
			_roam_wait = 0.0
	)
	_rng.randomize()
	refresh()


## Whether it is in the barn right now.
func is_inside() -> bool:
	return _inside


## It was in the barn when the day began: it starts there.
func start_inside() -> void:
	_inside = true
	position = _barn_spot()


func _barn_spot() -> Vector2:
	return HomeRoom.barn_spot()


## Called into the barn, or sent back out: hop to the door on this side,
## and carry on from the other side of it.
func _change_place() -> void:
	_busy = true
	if _roam_tween:
		_roam_tween.kill()
	var going_in: bool = not _inside
	var door: Vector2 = barn_out if going_in else barn_in
	if visual.has_method(&"face"):
		visual.call(&"face", door.x - position.x)
	visual.call(&"play", &"hop")
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", door, maxf(0.2, position.distance_to(door) / 220.0))
	tween.tween_callback(func() -> void:
		_inside = going_in
		position = barn_in if going_in else barn_out
		if going_in:
			_busy = false
			_roam_wait = randf_range(0.0, 0.6)
			refresh()
		elif _wagon_wanted:
			# Out of the barn on its way to the wagon.
			_busy = false
		else:
			_go_home()
	)


func progress() -> float:
	return CareSystem.progress(record, species.care_days)


func is_playful() -> bool:
	return progress() >= 0.66


## Match the look to the record.
func refresh() -> void:
	visual.call(&"set_healing", progress())
	visual.call(&"play", _resting_animation())
	_bubbles.queue_redraw()


func _resting_animation() -> StringName:
	return &"sleep" if progress() < 0.34 else &"idle"


## Scared of a bear that is out, and keeping to its bed.
func is_scared() -> bool:
	return _cowering


## Left outside in a storm, keeping to its bed and wanting a roof.
func is_huddling() -> bool:
	return _huddling


func _on_interact(by: Player) -> void:
	if _busy:
		return
	if _cowering:
		# Too scared for care until the bear has gone.
		_emote(Emote.Kind.UNSURE)
		return
	if _riding:
		# In the wagon: a tap is still just a closer look. Getting out again
		# is a button on its card.
		by.reach(global_position, 0.5)
		_emote(Emote.Kind.HEART)
		Events.animal_card_requested.emit(record.uid)
		return
	if record.needs_today.is_empty() or record.status == "ready":
		# Nothing needed: a friendly hello. Tapping never sends it anywhere.
		by.reach(position)
		_emote(Emote.Kind.HEART)
		visual.call(&"play", &"happy")
		get_tree().create_timer(0.9).timeout.connect(refresh)
		# Then a closer look: its card.
		get_tree().create_timer(0.6).timeout.connect(
			Events.animal_card_requested.emit.bind(record.uid)
		)
		return
	_busy = true
	var need: String = record.needs_today[0]
	if need == "dirty":
		# Opens the Bath and Brush close-up; _on_brush_finished picks it up.
		Events.brush_requested.emit(record.uid)
		return
	match need:
		"hungry":
			by.show_action(TrustEncounter.Action.TREAT, position)
			visual.call(&"play", &"eat")
		_:
			# Lonely: sit together for a moment.
			by.show_action(TrustEncounter.Action.WAIT, position)
			visual.call(&"play", &"happy")
	if visual.has_method(&"face"):
		visual.call(&"face", by.position.x - position.x)
	get_tree().create_timer(CARE_SECONDS).timeout.connect(_finish_care.bind(need, by))


func is_riding() -> bool:
	return _riding


## Ready for a home, with a parked wagon that has a seat to spare.
func can_hop_in() -> bool:
	if _busy or _riding or _inside or record.status != "ready":
		return false
	var wagon: Wagon = get_tree().get_first_node_in_group(&"wagon") as Wagon
	return wagon != null and wagon.is_parked() and wagon.has_free_seat()


## On its way to the wagon, sent from the notice board's card.
func is_wagon_bound() -> bool:
	return _wagon_wanted


## Sent to the wagon from the notice board's card: it runs over and takes a
## seat, coming out of the barn first if it is in there. The caller sees to
## it that there is a seat; if there is none when it arrives it goes home.
func send_to_wagon() -> bool:
	var wagon: Wagon = get_tree().get_first_node_in_group(&"wagon") as Wagon
	if _riding or _wagon_wanted or record.status != "ready" or wagon == null or not wagon.is_parked():
		return false
	_wagon_wanted = true
	# Out of the barn first: _process sees to both.
	record.erase("barn")
	return true


## Sent back to its bed from the card: out of the wagon, at home.
func send_home() -> bool:
	if not can_hop_out():
		return false
	_hop_out()
	return true


## Ready for a home, at home and not in the wagon: could be kept as a pal.
func can_become_pal() -> bool:
	return not _busy and not _riding and record.status == "ready"


## Only gets out at home; anywhere else it stays put for the ride.
func can_hop_out() -> bool:
	return _riding and not _busy and global_position.distance_to(_home) < Biome.CELL * 14.0


## The ride button on the animal card: into the wagon, or back out at home.
func toggle_ride() -> void:
	if can_hop_out():
		_hop_out()
	elif can_hop_in():
		_hop_in(get_tree().get_first_node_in_group(&"wagon") as Wagon)


## Ready for a home: run to the wagon and jump in for the trip to town.
func _hop_in(wagon: Wagon) -> void:
	_busy = true
	if _roam_tween:
		_roam_tween.kill()
	_yard = get_parent()
	if visual.has_method(&"face"):
		visual.call(&"face", wagon.position.x - position.x)
	visual.call(&"play", &"hop")
	var beside: Vector2 = wagon.position + Vector2(40.0 if position.x > wagon.position.x else -40.0, 6.0)
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", beside, maxf(0.2, position.distance_to(beside) / 220.0))
	tween.tween_callback(_take_seat.bind(wagon))


func _take_seat(wagon: Wagon) -> void:
	_busy = false
	_wagon_wanted = false
	visual.call(&"play", &"idle")
	if not is_instance_valid(wagon) or not wagon.seat(self):
		# Someone took the seat, or the wagon drove off: back to bed.
		_go_home()
		return
	_riding = true
	if not GameState.travelling.has(record.uid):
		GameState.travelling.append(record.uid)
	_emote(Emote.Kind.BIG_HEART)


func _hop_out() -> void:
	var wagon: Wagon = get_parent() as Wagon
	_riding = false
	GameState.travelling.erase(record.uid)
	var from: Vector2 = global_position
	if wagon:
		wagon.unseat(self)
	get_parent().remove_child(self)
	_yard.add_child(self)
	global_position = from
	_go_home()


## Its bed or waiting spot has changed: hop over to the new one.
func move_home(world_pos: Vector2, roam: Rect2) -> void:
	_home = world_pos
	roam_rect = roam
	if _riding or _inside:
		return
	if _roam_tween:
		_roam_tween.kill()
	_go_home()


## A newcomer: start where it got out of the wagon and hop to its bed.
func arrive_from(world_pos: Vector2) -> void:
	position = world_pos
	_go_home()
	_emote(Emote.Kind.BIG_HEART)


## Adopted: it lives in town now, so it leaves the wagon and the sanctuary.
func _on_adoption_completed(animal_uid: String, _adopter_id: StringName, _grade: int) -> void:
	if animal_uid != record.uid:
		return
	var wagon: Wagon = get_parent() as Wagon
	if wagon:
		wagon.unseat(self)
	queue_free()


func _go_home() -> void:
	_busy = true
	visual.call(&"play", &"hop")
	if visual.has_method(&"face"):
		visual.call(&"face", _home.x - position.x)
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", _home, maxf(0.2, position.distance_to(_home) / 220.0))
	tween.tween_callback(func() -> void:
		_busy = false
		refresh()
	)


func _on_brush_finished(animal_uid: String, completed: bool) -> void:
	if animal_uid != record.uid:
		return
	if completed:
		_finish_care("dirty", null)
	else:
		_busy = false
		refresh()


## A stage ended while it was here to be seen: its colour steps up.
func _on_healing_advanced(animal_uid: String, _progress: float) -> void:
	if animal_uid != record.uid:
		return
	_emote(Emote.Kind.BIG_HEART)
	if not _busy and not _riding:
		refresh()
	else:
		visual.call(&"set_healing", progress())


func _finish_care(need: String, by: Player) -> void:
	_busy = false
	CareSystem.clear_need(record, need, GameState.play_seconds)
	Events.need_met.emit(record.uid, StringName(need))
	_emote(Emote.Kind.BIG_HEART if record.needs_today.is_empty() else Emote.Kind.HEART)
	if is_instance_valid(by):
		by.clear_action()
	refresh()


func _process(delta: float) -> void:
	_time += delta
	# The next need appears when its time comes, including time spent away.
	if not _busy and CareSystem.update(record, GameState.play_seconds, _rng):
		refresh()
	_bubbles.queue_redraw()
	if not _busy and not _riding and barn_roam.has_area() and bool(record.get("barn", false)) != _inside:
		_change_place()
		return
	if _wagon_wanted and not _busy and not _riding and not _inside:
		# Sent to the wagon: off it goes, if the wagon is still there to take it.
		var wagon: Wagon = get_tree().get_first_node_in_group(&"wagon") as Wagon
		if wagon and wagon.is_parked() and wagon.has_free_seat():
			_cowering = false
			_huddling = false
			visual.position.x = 0.0
			_hop_in(wagon)
		else:
			# No seat after all, or the wagon has gone: back to bed.
			_wagon_wanted = false
			if position.distance_to(_home) > 4.0:
				_go_home()
		return
	if _cowering and (_inside or _riding or not GameState.bear_out):
		_cowering = false
		visual.position.x = 0.0
		refresh()
	if GameState.bear_out and not _busy and not _riding and not _inside:
		# A bear is out: to its bed, and it stays there. In the barn all is calm.
		if not _cowering:
			_cowering = true
			if _roam_tween:
				_roam_tween.kill()
			_emote(Emote.Kind.UNSURE)
			if position.distance_to(_home) > 4.0:
				_go_home()
			else:
				visual.call(&"play", _resting_animation())
		# It trembles where it sits.
		visual.position.x = roundf(sin(_time * 38.0) * 1.5)
		return
	if _riding or _inside or not Weather.storm:
		_huddling = false
	elif not _busy:
		# A storm: to its bed, and it stays there until the bell or the end.
		if not _huddling:
			_huddling = true
			if _roam_tween:
				_roam_tween.kill()
			if position.distance_to(_home) > 4.0:
				_go_home()
			else:
				visual.call(&"play", _resting_animation())
		return
	# In the barn everyone walks about; outside, those well enough to play.
	if _busy or _riding or not (is_playful() or _inside):
		return
	# Well enough to potter about the pen.
	_roam_wait -= delta
	if _roam_wait <= 0.0:
		_roam_wait = randf_range(2.5, 5.0)
		var target: Vector2 = Vector2(
			randf_range(roam_rect.position.x + 24.0, roam_rect.end.x - 24.0),
			randf_range(roam_rect.position.y + 40.0, roam_rect.end.y - 16.0)
		)
		if _inside:
			target = _barn_spot()
		# A duckling goes for a paddle now and then, if there is a duck pond.
		var ponds: Array[Node] = get_tree().get_nodes_in_group(&"duck_pond")
		if not _inside and species.id == &"duckling" and not ponds.is_empty() and randf() < POND_CHANCE:
			target = (ponds.pick_random() as Node2D).global_position + Vector2(0, 4)
			_roam_wait = randf_range(7.0, 11.0)
		if visual.has_method(&"face"):
			visual.call(&"face", target.x - position.x)
		visual.call(&"play", &"hop")
		_roam_tween = create_tween()
		# In the barn it walks round what stands there.
		var from: Vector2 = position
		for corner: Vector2 in (HomeRoom.barn_way(position, target) if _inside else PackedVector2Array([target])):
			_roam_tween.tween_property(self, "position", corner, maxf(0.05, from.distance_to(corner) / 80.0))
			from = corner
		_roam_tween.tween_callback(func() -> void: visual.call(&"play", _resting_animation()))


## The mending mark: a pale disc that fills clockwise from the top as the
## wait runs, in big pixels' colours. Shared with the card and the bedtime row.
static func draw_mending(canvas: CanvasItem, center: Vector2, radius: float, part: float) -> void:
	canvas.draw_circle(center, radius + 1.5, Color(1, 1, 1, 0.9))
	canvas.draw_circle(center, radius, Color("d9d2c4"))
	if part > 0.01:
		# A thick arc at half the radius is a filled slice.
		canvas.draw_arc(center, radius / 2.0, -PI / 2.0, -PI / 2.0 + TAU * part, 32, Color("ffc93f"), radius)
	canvas.draw_arc(center, radius, 0.0, TAU, 24, Color("c9a03a"), 1.5, true)


## The shelter bubble: a little house, for an animal that wants a roof.
static func draw_shelter(canvas: CanvasItem, center: Vector2) -> void:
	canvas.draw_circle(center + Vector2(0, 2), 18.0, Color(0, 0, 0, 0.12))
	canvas.draw_circle(center, 18.0, Color(1, 1, 1, 0.97))
	canvas.draw_rect(Rect2(center + Vector2(-8, -1), Vector2(16, 11)), Color("f2dfb4"))
	canvas.draw_rect(Rect2(center + Vector2(-2, 3), Vector2(5, 7)), Color("8a5a34"))
	canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-12, -1), center + Vector2(0, -12), center + Vector2(12, -1)]), Color("c8553d"))


func _emote(kind: Emote.Kind) -> void:
	var emote: Emote = Emote.new()
	emote.kind = kind
	emote.position = Vector2(4, -AnimalVisualPlaceholder.top(species) - 62.0)
	add_child(emote)


## Picture bubbles: one per unmet need, or a sparkling heart when ready.
func _draw_bubbles() -> void:
	if _cowering:
		return
	var needs: Array = record.needs_today
	var bob: float = sin(_time * 3.0) * 2.0
	if _huddling:
		draw_shelter(_bubbles, Vector2(0, bob - 46.0))
	if record.status == "ready":
		Emote.draw_heart(_bubbles, Vector2(0, bob - 4.0), 20.0, Color("ff6f8f"))
		for i: int in 4:
			var angle: float = _time * 1.5 + TAU * i / 4.0
			var spark: Vector2 = Vector2(0, bob - 6.0) + Vector2.RIGHT.rotated(angle) * 24.0
			_bubbles.draw_circle(spark, 2.5 + sin(_time * 6.0 + i) * 1.2, Color("ffe27a"))
		return
	if CareSystem.is_mending(record):
		draw_mending(_bubbles, Vector2(0, 32.0), 11.0, CareSystem.mend_progress(record, GameState.play_seconds))
		return
	# This round's care: one dot per need met, up to the target.
	var target: int = CareSystem.daily_target(record)
	var done: bool = CareSystem.is_cared_for(record)
	for i: int in target:
		var dot: Vector2 = Vector2((i - (target - 1) / 2.0) * 13.0, 34.0)
		_bubbles.draw_circle(dot, 5.5, Color(1, 1, 1, 0.9))
		var filled: Color = Color("ffc93f") if done else Color("ff8fa8")
		_bubbles.draw_circle(dot, 4.0, filled if i < record.met_today else Color("d9d2c4"))
	for i: int in needs.size():
		var center: Vector2 = Vector2((i - (needs.size() - 1) / 2.0) * 44.0, bob)
		_bubbles.draw_circle(center + Vector2(0, 2), 20.0, Color(0, 0, 0, 0.12))
		_bubbles.draw_circle(center, 20.0, Color(1, 1, 1, 0.97))
		_bubbles.draw_colored_polygon(
			PackedVector2Array(
				[center + Vector2(-6, 17), center + Vector2(6, 17), center + Vector2(0, 28)]
			),
			Color(1, 1, 1, 0.97)
		)
		NeedIcons.draw(_bubbles, needs[i], center)
