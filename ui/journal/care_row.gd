class_name CareRow
extends Control
## One animal's line on the bedtime card.

var record: Dictionary
## True: show today's unmet needs. False: show care-day dots.
var show_needs: bool = true
## The newest dot was earned last night: draw it glowing.
var just_advanced: bool = false

var _species: SpeciesData
var _time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(380, 64)
	_species = GameState.species_by_id(record.species_id)
	var holder: Node2D = Node2D.new()
	holder.position = Vector2(44, 58)
	add_child(holder)
	var visual: Node2D = _species.visual_scene.instantiate()
	holder.add_child(visual)
	visual.scale = Vector2.ONE * _species.visual_scale
	visual.call(&"set_species", _species)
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
		if record.needs_today.is_empty():
			# All cared for today: a tick.
			draw_line(Vector2(x, y), Vector2(x + 10, y + 10), Color("5fb760"), 6.0, true)
			draw_line(Vector2(x + 10, y + 10), Vector2(x + 30, y - 12), Color("5fb760"), 6.0, true)
		for i: int in record.needs_today.size():
			var center: Vector2 = Vector2(x + 18.0 + i * 50.0, y)
			draw_circle(center, 21.0, Color("efe6d6"))
			NeedIcons.draw(self, record.needs_today[i], center)
		return
	for i: int in _species.care_days:
		var center: Vector2 = Vector2(x + 14.0 + i * 40.0, y)
		var filled: bool = i < record.care_days_done
		var newest: bool = just_advanced and i == record.care_days_done - 1
		if newest:
			draw_circle(center, 17.0 + sin(_time * 5.0) * 3.0, Color(1.0, 0.8, 0.3, 0.5))
		draw_circle(center, 13.0, Color("ff8fa8") if filled else Color("e8dfcf"))
