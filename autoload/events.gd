extends Node
## Global signal bus. Holds no state.
## Systems emit here; UI and other systems listen here.

@warning_ignore_start("unused_signal")
signal animal_found(species_id: StringName)
signal encounter_started(animal: Animal)
signal encounter_ended(animal: Animal)
signal trust_changed(animal_uid: String, trust: float)
signal trust_filled(animal_uid: String)
signal trip_end_requested
signal trip_finished(rescued: int)
signal animal_rescued(animal_uid: String)
signal need_met(animal_uid: String, need: StringName)
signal day_ended(day: int)
signal healing_advanced(animal_uid: String, progress: float)
signal animal_ready(animal_uid: String)
signal adoption_completed(animal_uid: String, adopter_id: StringName, grade: int)
signal tokens_changed(tokens: int)
signal buildable_placed(buildable_id: StringName, cell: Vector2i)
@warning_ignore_restore("unused_signal")
