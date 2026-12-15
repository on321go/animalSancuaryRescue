extends Node
## Global signal bus. Holds no state.
## Systems emit here; UI and other systems listen here.

@warning_ignore_start("unused_signal")
signal animal_found(species_id: StringName)
signal trust_changed(animal_uid: String, trust: float)
signal trust_filled(animal_uid: String)
signal animal_card_requested(animal_uid: String)
signal expedition_requested
signal fast_travel_requested(destination: StringName)
signal board_requested
signal mailbox_opened
signal helpers_changed
## Something went in the bag (added = true), or there was no room (false).
signal bag_changed(added: bool)
## The bag was tipped into the supply shed. `added` is item -> how many.
signal shed_opened(added: Dictionary)
signal adopter_visited(adopter_id: StringName)
signal trip_end_requested
signal trip_finished(rescued: int)
signal animal_rescued(animal_uid: String)
signal brush_requested(animal_uid: String)
signal brush_finished(animal_uid: String, completed: bool)
signal need_met(animal_uid: String, need: StringName)
signal sleep_requested
signal day_ended(day: int)
signal morning_started(day: int)
signal healing_advanced(animal_uid: String, progress: float)
signal animal_ready(animal_uid: String)
signal adoption_completed(animal_uid: String, adopter_id: StringName, grade: int)
## A ready animal was kept as a pal instead of going to a home.
signal pal_kept(animal_uid: String)
## A pal was told to come along, or to stay home.
signal pal_along_changed(animal_uid: String)
## A pal was petted or given a treat, and that made it happy for today.
signal pal_cheered(animal_uid: String)
signal tokens_changed(tokens: int)
signal plan_bought(buildable_id: StringName)
## A plan was picked up out in the world.
signal plan_found(buildable_id: StringName)
signal shop_opened
## The "for sale" sign in a field was tapped; and a field was bought.
signal land_sign_opened
signal land_bought
## The cottage for sale in town was tapped; and it was bought.
signal home_sign_opened
signal home_bought
## Mushrooms were picked or spent.
signal purse_changed(mushrooms: int)
## The shopkeeper was tapped; and a piece of furniture was bought.
signal store_opened
signal furniture_bought(id: StringName)
## A closed door to a room not yet added was tapped; and a room was added.
signal room_door_opened(room: int)
## An empty or growing garden bed was tapped: the row of crops opens over it.
signal crop_row_opened(bed: GardenBed)
signal room_bought
## Something was bought with mushrooms at its card, so it is time to
## celebrate: what is "home", "room" or "furniture", and id is the piece.
signal bought_at_card(what: StringName, id: StringName)
## A level was reached ("level") or a phase completed ("phase"), so it is
## time to celebrate. `level` is the level the player is now at.
signal journey_reached(what: StringName, level: int)
## One of phase 1's checklist was ticked (see GameState.CHECKLIST).
signal list_ticked(item: StringName)
## The keepsake at the gate was tapped: show the Journey page in the bag.
## Phase 2: a bear has been spotted (the warning shows); it has gone again,
## scared off or not.
signal bear_spotted
signal bear_gone(scared: bool)
## A wolf has howled for the first time (its card shows). It leaving is
## bear_gone too.
signal wolf_spotted
## A storm is warned of for the first time (its card shows), and a storm has
## broken.
signal storm_spotted
signal storm_broke
## A note for the top of the screen, like a tick's.
signal journey_noted(text: String)
## The elder was tapped; and a class was learned, or changed, at her card.
signal elder_visited
signal class_learned(which: StringName)
## 'Train again' was pressed on her card; the dens were marked on the map.
signal training_asked
signal training_finished
signal dens_marked
## The Bear Cave (&"bear") or the Wolf Den (&"wolf") was found.
signal den_found(which: StringName)
## A den's undead are all defeated (GameState.clear_den).
signal den_cleared(which: StringName)
signal journey_requested
## A piece of furniture was put somewhere else in the home.
signal furniture_moved(id: StringName)
## The player wants to choose a bed for an animal.
signal bed_pick_requested(animal_uid: String)
signal buildable_placed(buildable_id: StringName, cell: Vector2i)
## A cart was built and hitched to the wagon. 1 = the small cart, 2 = the big.
signal cart_built(cart: int)
@warning_ignore_restore("unused_signal")
