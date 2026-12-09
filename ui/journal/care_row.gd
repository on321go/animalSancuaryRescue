class_name CareRow
extends Control
## One animal's line on the bedtime card.

const SIZE: Vector2 = Vector2(380, 64)

var record: Dictionary

var _species: SpeciesData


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


func _process(_delta: float) -> void:
	if CareSystem.is_mending(record):
		queue_redraw()


## The stages done, then what it wants now or that it is mending. The same
## before and after the night, which changes nothing here.
func _draw() -> void:
	var x: float = 120.0
	var y: float = size.y / 2.0
	if record.status == "ready":
		Emote.draw_heart(self, Vector2(x + 10.0, y - 4.0), 30.0, Color("ff6f8f"))
		return
	var mending: bool = CareSystem.is_mending(record)
	for i: int in _species.care_days:
		var center: Vector2 = Vector2(x + 14.0 + i * 40.0, y)
		if mending and i == record.care_days_done:
			Resident.draw_mending(self, center, 13.0, CareSystem.mend_progress(record, GameState.play_seconds))
		else:
			draw_circle(center, 13.0, Color("ff8fa8") if i < record.care_days_done else Color("e8dfcf"))
	if not mending and not record.needs_today.is_empty():
		var center: Vector2 = Vector2(x + _species.care_days * 40.0 + 32.0, y)
		draw_circle(center, 21.0, Color("efe6d6"))
		NeedIcons.draw(self, record.needs_today[0], center)
