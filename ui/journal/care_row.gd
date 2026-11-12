class_name CareRow
extends Control
## One animal's line on the bedtime card.

const SIZE: Vector2 = Vector2(380, 64)

var record: Dictionary
## True: show today's unmet needs. False: show care-day dots.
var show_needs: bool = true
## The newest dot was earned last night: draw it glowing.
var just_advanced: bool = false

var _species: SpeciesData
var _time: float = 0.0


func _ready() -> void:
	custom_minimum_size = SIZE
	_species = GameState.species_by_id(record.species_id)
	var holder: Node2D = Node2D.new()
	holder.position = Vector2(44, 58)
	add_child(holder)
	var visual: Node2D = _species.visual_scene.instantiate()
	holder.add_child(visual)
	visual.scale = Vector2.ONE * _species.visual_scale
	visual.call(&"set_species", _species)
	GameState.dress(visual, record)
	visual.call(&"set_healing", CareSystem.progress(record, _species.care_days))


func _process(delta: float) -> void:
	_time += delta
	if just_advanced:
		queue_redraw()


func _draw() -> void:
	var x: float = 120.0
	var y: float = size.y / 2.0
	if record.status == "ready":
		Emote.draw_heart(self, Vector2(x + 10.0, y - 4.0), 30.0, Color("ff6f8f"))
		return
	if show_needs:
		# Today's dots, then a tick if the day will count, or what it wants now.
		var target: int = CareSystem.daily_target(record)
		var cared: bool = CareSystem.is_cared_for(record)
		for i: int in target:
			var dot: Vector2 = Vector2(x + 10.0 + i * 30.0, y)
			var filled: Color = Color("ffc93f") if cared else Color("ff8fa8")
			draw_circle(dot, 10.0, filled if i < record.met_today else Color("e8dfcf"))
		var after: float = x + target * 30.0 + 22.0
		if cared:
			draw_line(Vector2(after, y), Vector2(after + 10, y + 10), Color("5fb760"), 6.0, true)
			draw_line(Vector2(after + 10, y + 10), Vector2(after + 30, y - 12), Color("5fb760"), 6.0, true)
		elif not record.needs_today.is_empty():
			var center: Vector2 = Vector2(after + 16.0, y)
			draw_circle(center, 21.0, Color("efe6d6"))
			NeedIcons.draw(self, record.needs_today[0], center)
		return
	for i: int in _species.care_days:
		var center: Vector2 = Vector2(x + 14.0 + i * 40.0, y)
		var filled: bool = i < record.care_days_done
		var newest: bool = just_advanced and i == record.care_days_done - 1
		if newest:
			draw_circle(center, 17.0 + sin(_time * 5.0) * 3.0, Color(1.0, 0.8, 0.3, 0.5))
		draw_circle(center, 13.0, Color("ff8fa8") if filled else Color("e8dfcf"))
