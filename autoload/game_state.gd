extends Node
## Everything that gets saved. See the Technical Plan, "Data model".

## Adopters in town, in house order. Their data lives in data/adopters/<id>.tres.
const ADOPTER_IDS: Array[String] = [
	"baker", "gardener", "keeper", "librarian", "fisher", "teacher", "carpenter", "mailcarrier",
]

## Every kind of animal that can be rescued. Their data lives in
## data/species/<id>.tres. A wish that names a kind picks from all of these,
## so a kind added here is wished for from then on.
const SPECIES_IDS: Array[String] = ["bunny", "kitten", "duckling", "hedgehog", "owl", "fox"]
## In a wish that names a kind: how much more a townsperson's own favourite
## kinds count, and a kind that nobody on the board is asking for.
const WISH_FAVOURITE: float = 2.0
const WISH_UNASKED: float = 4.0

## The bag: how many slots it has, and how many of one thing fit in a slot.
const BAG_SLOTS: int = 6
## Points for each level (Design Bible: 'Powers by level and the level
## points (step C)'): an adoption to a townsperson is one, a bear or a wolf
## turned away two. In phase 1 only adoptions give points, so a level is ten
## homes there, as it always was.
const POINTS_PER_LEVEL: int = 10
const POINTS_ADOPTION: int = 1
const POINTS_VISIT: int = 2
## Points for finding the Bear Cave or the Wolf Den, and what a note calls each.
const POINTS_DEN: int = 2
const DEN_NAMES: Dictionary[StringName, String] = {&"wolf": "Wolf Den", &"bear": "Bear Cave"}
## The undead at the dens (Design Bible: 'Undead targets'): what clearing a
## den gives the first time, what it gives again, and how many mornings
## later the den is troubled again.
const POINTS_CLEAR: int = 3
const POINTS_CLEAR_AGAIN: int = 1
const CLEAR_REWARD: int = 5
const DEN_BACK_DAYS: int = 2
## The levels a class's second and third powers come at.
const POWER_LEVELS: Array[int] = [5, 7]
## The player's pool of health (Design Bible: 'The health pool'): this at
## level 1, and this much more with each level.
const HEALTH_BASE: int = 10
const HEALTH_PER_LEVEL: int = 2
## Each class's powers, in the order they come (PlayerAttack's names). The
## Hunter's third is her dog (Design Bible: 'The Hunter's dog, as decided').
const CLASS_POWERS: Dictionary[StringName, Array] = {
	&"hunter": [&"arrow", &"trap", &"dog"],
	&"mage": [&"ice", &"wind", &"blink"],
	&"warrior": [&"charge", &"stomp", &"sweep"],
}
const POWER_NAMES: Dictionary[StringName, String] = {
	&"arrow": "Whistling arrow", &"trap": "Shock trap", &"dog": "Your dog", &"ice": "Ice", &"wind": "Wind", &"blink": "Blink",
	&"charge": "Charge", &"stomp": "Stomp", &"sweep": "Sweep",
}
## Homes to find by the end of each phase (phase 1 first).
## A new game is level 1; the farm opens at level 2, with the tenth home.
const FARM_LEVEL: int = 2
const PHASE_GOALS: Array[int] = [20]
## Phase 1's checklist, in the order the Journey page lists it. Phase 1 is
## complete when every one is ticked, whichever comes last.
const CHECKLIST: Array[StringName] = [&"homes", &"mushrooms", &"home", &"furniture", &"garden"]
const CHECKLIST_LABELS: Dictionary[StringName, String] = {
	&"homes": "Find 20 homes",
	&"mushrooms": "Pick 30 mushrooms",
	&"home": "Buy a home in town",
	&"furniture": "Buy a piece of furniture",
	&"garden": "Build and plant a garden bed",
}
const MUSHROOMS_GOAL: int = 30
## Phase 2's list, under 'Phase 1 complete': attacks to defend the sanctuary
## from, and two rows that nothing ticks yet.
const ATTACKS_GOAL: int = 2
## What turning a bear away pays, in Heart Tokens.
const BEAR_REWARD: int = 3
## The bear's ring: its parts to begin with, one more for every so many bears
## turned away, and the most it grows to.
const BEAR_RING: int = 6
const BEAR_RING_EVERY: int = 2
const BEAR_RING_MOST: int = 9
## Seconds of play from the end of the first visit to the second, and the
## least and most from the end of any later one to the next.
const BEAR_SECOND_AFTER: float = 900.0
const BEAR_RETURN: Vector2 = Vector2(1800.0, 2700.0)
## The wolf's ring: its parts to begin with and the most it grows to, one
## more for every BEAR_RING_EVERY predators turned away, like the bear's.
const WOLF_RING: int = 4
const WOLF_RING_MOST: int = 6
## Seconds of play from the end of the first bear visit before a wolf may
## come, and the least and most from the end of a wolf's visit before the
## next may. It comes as the next dusk after that begins.
const WOLF_FIRST_AFTER: float = 600.0
const WOLF_RETURN: Vector2 = Vector2(1200.0, 1800.0)
## Seconds from the howl before the wolf walks out: time to lay food.
const WOLF_LEAD: float = 20.0
## The most eggs a wolf takes from a coop, and the most lures out at once.
const WOLF_TAKES: int = 3
const LURES_MOST: int = 3
const PHASE_2_LABELS: Array[String] = [
	"Defend the sanctuary",
	"Learn a class",
	"Find the Wolf Den and Bear Cave",
	"Clear the dens",
]
const BAG_STACK: int = 10

## Everything that can be built, in the order the tray shows it. Their data
## lives in data/buildables/<id>.tres. The shop sells the plan for each.
const BUILDABLE_IDS: Array[StringName] = [
	&"fence", &"fence_v", &"path", &"lantern", &"bed", &"comfy_bed", &"pen_small", &"pen_big",
	&"duck_pond", &"cart_small", &"cart_big", &"garden_bed", &"coop",
]
## The carts that hitch to the wagon, in the order they are built: the small
## cart, then its upgrade to the big one. They are not placed anywhere.
const CART_IDS: Array[StringName] = [&"cart_small", &"cart_big"]
## Animals that ride in the cart: with none, the small one, the big one.
const CART_SEATS: Array[int] = [0, 3, 5]
## Plans that are never sold: each lies somewhere in the world to be found.
const FOUND_PLANS: Array[StringName] = [&"duck_pond"]
## The sanctuary's land, in cells from its corner: the land it starts with,
## then the fields that can be bought, in the order they are sold.
const LAND_AREAS: Array[Rect2i] = [Rect2i(0, 0, 20, 15), Rect2i(0, -8, 20, 8), Rect2i(0, 15, 20, 8)]
## Heart Tokens for each field after the first.
const LAND_PRICES: Array[int] = [20, 40]
## The pen the sanctuary starts with: a big pen, in cells from its corner.
const STARTER_PEN: Vector2i = Vector2i(2, 2)
const BED_IDS: Array[StringName] = [&"bed", &"comfy_bed"]
## Plain beds the first pen starts with, in cells from the sanctuary's corner.
const STARTER_BEDS: Array[Vector2i] = [
	Vector2i(3, 2), Vector2i(5, 4), Vector2i(7, 2), Vector2i(5, 2), Vector2i(3, 4), Vector2i(7, 4),
]

## The farm's garden bed, and how many can stand at the sanctuary.
const GARDEN_BED: StringName = &"garden_bed"
const GARDEN_BEDS_MAX: int = 6
## Carrots a ready bed gives. The stock starts at CARROTS_START when the farm
## opens, never falls below CARROTS_FLOOR and holds at most CARROTS_MAX.
const BED_CARROTS: int = 5
const CARROTS_START: int = 30
const CARROTS_FLOOR: int = 3
const CARROTS_MAX: int = 60
## What a bed can grow. Carrots go into their stock; the others are goods the
## shopkeeper buys, kept in the bag's farm pocket, CROP_MAX of each at most.
const CARROT: StringName = &"carrot"
const CROPS: Array[StringName] = [&"carrot", &"strawberry", &"tomato", &"pumpkin"]
## The mornings each takes to grow, what a harvest gives, and the mushrooms
## the shopkeeper pays for one.
const CROP_MORNINGS: Dictionary[StringName, int] = {&"carrot": 1, &"strawberry": 1, &"tomato": 2, &"pumpkin": 3}
const CROP_YIELD: Dictionary[StringName, int] = {&"carrot": BED_CARROTS, &"strawberry": 3, &"tomato": 4, &"pumpkin": 2}
const CROP_PRICE: Dictionary[StringName, int] = {&"strawberry": 1, &"tomato": 2, &"pumpkin": 8}
const CROP_MAX: int = 20

## The farm's coop, how many can stand at the sanctuary and the hens in each.
## A hen lays an egg each morning; a coop holds COOP_EGGS_MAX and then lays no
## more until it is emptied. The shopkeeper pays EGG_PRICE mushrooms an egg.
const COOP: StringName = &"coop"
const COOPS_MAX: int = 2
const COOP_HENS: int = 2
const COOP_EGGS_MAX: int = 6
## Chicks: COOP_CHICKS hatch together CHICK_HATCH mornings after a coop is
## built, and CHICK_GROWS mornings later they are hens. The coop then has
## five hens, holds two eggs a hen, and hatches no more.
const COOP_CHICKS: int = 3
const CHICK_HATCH: int = 2
const CHICK_GROWS: int = 7
const EGG_PRICE: int = 2

## Waiting spots beside the first pen, for animals with no bed.
const BASE_WAITING_CAPACITY: int = 4
## How many pals the pal space at the sanctuary holds.
const PAL_SPOTS: int = 3
## How many pals can come along on an outing at once.
const PALS_ALONG_MAX: int = 3

var day: int = 1
## Seconds the game has been open and running. Need timers are measured on
## this, so nothing happens while the game is closed.
var play_seconds: float = 0.0
## Seconds between looks at who has finished mending.
const HEAL_CHECK: float = 0.5
var _heal_wait: float = 0.0
## Expeditions finished so far. Varies the biome layout between trips.
var expeditions: int = 0
## Waiting spots. Rescue trips stop when every bed and waiting spot is taken.
var waiting_capacity: int = BASE_WAITING_CAPACITY
## Foraged berries in the bag. A special treat for wild animals.
var berries: int = 0
## Carrots in stock, or -1 while they are endless: until the farm opens.
var carrots: int = -1
## Eggs collected from the coops, carried in the bag until they are sold.
var eggs: int = 0
## Strawberries, tomatoes and pumpkins harvested and not yet sold.
var crops: Dictionary[StringName, int] = {}
## Animals given a home with a townsperson. Keeping a pal is not one.
var homes_found: int = 0
## What levels go by: see POINTS_PER_LEVEL. Saved; a save from before
## points has its homes found and two for each attack defended.
var points: int = 0
## A level for every POINTS_PER_LEVEL points, and the phase the player is
## in: 1 until phase 1's list is done. Saved, so that a later build
## can tell a level just reached from one reached before.
var level: int = 1
var phase: int = 1
## The level and the phase that have had their celebration. A save that is
## ahead of these (one from before celebrations) is owed one.
var celebrated_level: int = 1
var celebrated_phase: int = 1
## The level the last celebration started from: a level's banner names a
## power that came with any level since. Not saved.
var celebrated_from: int = 1
## Phase 2. The shovel by the barn doors has been taken; attacks turned away;
## the first warning of a bear has been given.
var has_shovel: bool = false
var attacks_defended: int = 0
var bear_warned: bool = false
## A bear is about: warned of, and until it has left. Not saved: a night's
## sleep ends a visit. `bear_out` once it has walked out of the woods. Both
## are true for a wolf as well (`wolf_about` says which), so whoever keeps
## clear of a bear keeps clear of a wolf.
var bear_about: bool = false
var bear_out: bool = false
var wolf_about: bool = false
## The class the player has learned: &"" for none, &"hunter", &"mage" or &"warrior".
## The elder teaches it (learn_class) and it is saved; a debug build's
## settings can set it too ('Class'). With a class learned its powers join
## the shovel in a bear's or a wolf's visit, in their harmless forms (Design
## Bible: 'The Hunter's powers in a bear's and a wolf's visit' and 'The
## Mage's powers in a bear's and a wolf's visit').
var learned_class: StringName = &""
## The elder's training was finished, or turned down (finish_training), and
## she has marked the dens on the map (mark_dens). Both are saved.
var trained: bool = false
var dens_marked: bool = false
## The dens found (find_den): &"bear", &"wolf". Saved. Both found ticks the
## Journey page's row.
var dens_found: Array[StringName] = []
## A save from before the dens were built had them marked: the wolf's ring
## was in Kind Woods then, and a note is owed that it has moved
## (tell_dens_moved). Not saved: dens_found in the save means it was said.
var dens_moved_owed: bool = false
## The day each den was last cleared of undead (clear_den): &"bear", &"wolf".
## Saved. A den that is not in it has never been cleared.
var den_cleared_on: Dictionary[StringName, int] = {}
## A save from before the undead, with the dens marked, is owed one note
## (tell_dens_troubled). Not saved: den_cleared_on in the save means it was said.
var dens_trouble_owed: bool = false
## The powers that came with a level and that the elder has shown, or was
## told 'Not now' for (PlayerAttack's names). Saved. Her mark is back while
## one the player has is not among them.
var powers_shown: Array[StringName] = []
## The first howl's card has been shown; wolf visits over; the time played
## after which the next wolf comes with a dusk (below zero: none is on its
## way); when the wolf about now howled. The first three are saved.
var wolf_warned: bool = false
var wolf_visits: int = 0
var wolf_due: float = -1.0
var wolf_howled: float = 0.0
## Eggs laid down as lures and not yet eaten or taken back: they are still
## the player's, and are saved with the eggs in the bag.
var lures_out: int = 0
## Visits that have ended, however they ended, and the play_seconds at which
## the next bear comes by itself (below zero: none is on its way).
var bear_visits: int = 0
var bear_due: float = -1.0
## Mushrooms picked in all, spent or not, and the checklist's ticks. A tick
## once earned is kept.
var mushrooms_picked: int = 0
var ticked: Array[StringName] = []
var tokens: int = 0:
	set(value):
		tokens = max(value, 0)
		Events.tokens_changed.emit(tokens)
## Picked mushrooms: the money of the shops. They go straight into a purse
## that has no limit, not into the bag or the shed.
var purse: int = 0:
	set(value):
		purse = max(value, 0)
		Events.purse_changed.emit(purse)
## Furniture bought for the player's home, by id (see Furniture). A second
## copy of a piece has a number after its id (chair#2), and so everywhere
## else a piece is named: where it stands, its room, put away, turned.
var furniture: Array[StringName] = []
## Where the player has moved pieces to in the home: id -> cell from the
## room's top left corner. A piece not listed stands where Furniture says.
var home_layout: Dictionary[StringName, Vector2i] = {}
## The rooms added to the home, by number: 1 is east of the first room, 2
## west of it, 3 east of room 1 (see HomeRoom.NEIGHBOURS). The first room,
## 0, comes with the home.
var home_extra: Array[int] = []
## How many rooms the home has.
var home_rooms: int:
	get:
		return 1 + home_extra.size()
## Which room each piece is in, if not the first: id -> room.
var home_room_of: Dictionary[StringName, int] = {}
## Pieces put away: owned, but not standing in the room. What is bought at
## the shop arrives here, for the player to place.
var home_stored: Array[StringName] = []
## Pieces turned round to face the other way.
var home_flipped: Array[StringName] = []
var materials: Dictionary[StringName, int] = {}
## Building materials put away in the supply shed at the sanctuary. It has
## no limit, and build mode draws from it.
var shed: Dictionary[StringName, int] = {}
## What the cottage for sale in Morgan Town costs, in picked mushrooms.
const HOME_PRICE: int = 30
## Whether the player has bought it.
var home_owned: bool = false
## Set when the player goes to bed there, so the next morning starts there.
## Not saved: a game opened again starts at the sanctuary.
var wake_in_home: bool = false
## The same for the bed in the room at the sanctuary.
var wake_at_sanctuary: bool = false
## The cart hitched to the wagon: 0 = none, 1 = the small cart, 2 = the big.
var cart: int = 0
## Things built at the sanctuary: { id, x, y }, in cells from its corner.
var placed: Array[Dictionary] = []
## Pens built at the sanctuary: { id, x, y }, x and y being the top-left
## cell. Kept apart from `placed` because beds stand inside them.
var pens: Array[Dictionary] = []
## How many extra fields have been bought.
var land: int = 0
## Plans the player owns: ids of things they know how to build.
var plans: Array[StringName] = []
## AnimalInstance records keyed by uid. Plain dictionaries so they save as JSON.
var animals: Dictionary[String, Dictionary] = {}
var unlocks: Array[StringName] = []
## What each adopter is wishing for: adopter id -> { wishes, posted_day }.
## An adopter with no entry has just adopted and has no wish until morning.
var requests: Dictionary[String, Dictionary] = {}
## Postcards waiting in the mailbox: { uid, adopter_id, tokens }.
var mailbox: Array[Dictionary] = []
## Extra help finding animals, each switched on or off in the settings.
## The hiding bush always shakes; these add to that. They belong to the
## player, not to one game, so a new game keeps them. "joystick" is kept with
## them for the same reason: off is tap to move, on is the stick (MoveStick).
var helpers: Dictionary[StringName, bool] = {&"tracks": false, &"rings": false, &"joystick": false}
## Uids of Ready animals sitting in the wagon for a trip to town.
var travelling: Array[String] = []

var _next_animal_number: int = 1
## Species ids still to turn up before any repeats.
var _species_bag: Array[StringName] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _dusk_seen: bool = false


func _ready() -> void:
	_rng.randomize()
	_seed_pen()
	_seed_beds()
	refresh_requests()


func _process(delta: float) -> void:
	play_seconds += delta
	# A bear comes back by itself when its time has come, by day: one due at
	# dusk or at night waits for the morning.
	# Neither a bear nor a wolf comes while a storm is warned of or here.
	if bear_due >= 0.0 and play_seconds >= bear_due and not bear_about and not DayClock.is_dusk() and not Weather.storm_near():
		call_bear()
	# A wolf whose time has come arrives with the howl as a dusk begins,
	# never while a bear is about.
	var dusk: bool = DayClock.is_dusk()
	if dusk and not _dusk_seen and DayClock.day_seconds < DayClock.DUSK_AT + 5.0 and wolf_due >= 0.0 and play_seconds >= wolf_due and not Weather.storm_near():
		call_wolf()
	_dusk_seen = dusk
	_heal_wait -= delta
	if _heal_wait <= 0.0:
		_heal_wait = HEAL_CHECK
		heal()


## Move every healing animal on with the time played, wherever the player is.
func heal() -> void:
	for record: Dictionary in animals.values():
		if record.status != "healing":
			continue
		var needed: int = species_by_id(record.species_id).care_days
		var result: Dictionary = CareSystem.advance(record, needed, play_seconds, _rng)
		if result.advanced:
			Events.healing_advanced.emit(record.uid, CareSystem.progress(record, needed))
		if result.ready:
			Events.animal_ready.emit(record.uid)


# --- The bag ----------------------------------------------------------------


## How many of something the player is carrying. Berries live in the bag
## with the building materials.
func item_count(item: StringName) -> int:
	if item == &"egg":
		return eggs
	return berries if item == &"berry" else materials.get(item, 0)


## The bag as it is laid out: one [item, count] per slot in use. A full
## stack of something spills into another slot.
func bag_stacks() -> Array[Array]:
	var stacks: Array[Array] = []
	for item: StringName in ItemIcons.ORDER:
		var left: int = item_count(item)
		while left > 0:
			stacks.append([item, mini(left, BAG_STACK)])
			left -= BAG_STACK
	return stacks


func slots_used() -> int:
	return bag_stacks().size()


## Whether one more of something fits: in a part-filled stack, or a free slot.
func can_carry(item: StringName) -> bool:
	if item == &"mushroom":
		return true
	return item_count(item) % BAG_STACK != 0 or slots_used() < BAG_SLOTS


## Put something in the bag. Returns false, and changes nothing, if there
## is no room.
func add_item(item: StringName) -> bool:
	if not can_carry(item):
		Events.bag_changed.emit(false)
		return false
	if item == &"berry":
		berries += 1
	elif item == &"mushroom":
		purse += 1
		mushrooms_picked += 1
		check_list()
	else:
		materials[item] = materials.get(item, 0) + 1
	Events.bag_changed.emit(true)
	return true


## Tip every building material in the bag into the supply shed. Berries stay
## in the bag. Returns what went in, by item; empty if there was nothing.
func stow_bag() -> Dictionary[StringName, int]:
	var moved: Dictionary[StringName, int] = {}
	for item: StringName in materials:
		if materials[item] > 0:
			moved[item] = materials[item]
			shed[item] = shed.get(item, 0) + materials[item]
	materials.clear()
	if not moved.is_empty():
		Events.bag_changed.emit(true)
	return moved


# --- Building ---------------------------------------------------------------


func buildable_by_id(buildable_id: StringName) -> BuildableData:
	return load("res://data/buildables/%s.tres" % buildable_id) as BuildableData


func owns_plan(buildable_id: StringName) -> bool:
	return plans.has(buildable_id)


## The things the player can build, in tray order.
func owned_buildables() -> Array[StringName]:
	var owned: Array[StringName] = []
	for buildable_id: StringName in BUILDABLE_IDS:
		# A cart is in the tray only while it is the next one to build.
		if owns_plan(buildable_id) and CART_IDS.find(buildable_id) in [-1, cart]:
			owned.append(buildable_id)
	return owned


## False for a plan the shop does not offer just now. Only one cart plan is
## on sale at a time: the small cart, then, once that is owned, the big one.
## The garden bed's and the coop's are sold once the farm is open.
func plan_on_sale(buildable_id: StringName) -> bool:
	if buildable_id == GARDEN_BED or buildable_id == COOP:
		return farm_open()
	var step: int = CART_IDS.find(buildable_id)
	return step < 0 or owns_plan(CART_IDS[0]) == (step == 1)


func cart_seats() -> int:
	return CART_SEATS[cart]


## Build the next cart onto the wagon, paid for from the shed. False, and
## nothing changes, without its plan, out of turn, or if the shed cannot pay.
func build_cart(buildable_id: StringName) -> bool:
	var data: BuildableData = buildable_by_id(buildable_id)
	if data == null or not owns_plan(buildable_id) or CART_IDS.find(buildable_id) != cart:
		return false
	if not BuildRules.pay(data.cost_materials, shed):
		return false
	cart += 1
	Events.cart_built.emit(cart)
	return true


## Buy a plan with Heart Tokens. Returns false, and changes nothing, if it
## is already owned or costs more than the player has.
func buy_plan(buildable_id: StringName) -> bool:
	var data: BuildableData = buildable_by_id(buildable_id)
	if data == null or owns_plan(buildable_id) or tokens < data.cost_tokens or FOUND_PLANS.has(buildable_id):
		return false
	if not plan_on_sale(buildable_id):
		return false
	plans.append(buildable_id)
	tokens -= data.cost_tokens
	Events.plan_bought.emit(buildable_id)
	return true


func is_bed(buildable_id: StringName) -> bool:
	return BED_IDS.has(buildable_id)


func bed_count() -> int:
	var count: int = 0
	for piece: Dictionary in placed:
		if is_bed(StringName(piece.id)):
			count += 1
	return count


## The bed an animal sleeps in, as a cell, or (-1, -1) if it has none.
func bed_of(record: Dictionary) -> Vector2i:
	var bed: Array = record.get("bed", [])
	return Vector2i(int(bed[0]), int(bed[1])) if bed.size() == 2 else Vector2i(-1, -1)


## Uid of the animal in care whose bed is on a cell, or "".
func sleeper_at(cell: Vector2i) -> String:
	for uid: String in animals:
		var record: Dictionary = animals[uid]
		if (record.status == "healing" or record.status == "ready") and bed_of(record) == cell:
			return uid
	return ""


## Turn a plain bed into a comfy one where it stands: the plain bed's
## materials come back and the comfy bed's are paid. Needs the comfy plan.
func upgrade_bed(cell: Vector2i) -> bool:
	var index: int = placed_at(cell)
	var comfy: BuildableData = buildable_by_id(&"comfy_bed")
	var plain: BuildableData = buildable_by_id(&"bed")
	if index < 0 or placed[index].id != "bed" or not owns_plan(&"comfy_bed"):
		return false
	BuildRules.refund(plain.cost_materials, shed)
	if not BuildRules.pay(comfy.cost_materials, shed):
		BuildRules.pay(plain.cost_materials, shed)
		return false
	placed[index].id = "comfy_bed"
	return true


# --- Land -------------------------------------------------------------------


## Whether a cell is on land the sanctuary owns.
func on_land(cell: Vector2i) -> bool:
	for i: int in land + 1:
		if LAND_AREAS[i].has_point(cell):
			return true
	return false


## One rectangle round all the land owned.
func land_bounds() -> Rect2i:
	var bounds: Rect2i = LAND_AREAS[0]
	for i: int in range(1, land + 1):
		bounds = bounds.merge(LAND_AREAS[i])
	return bounds


## The field for sale next, or an empty rectangle when all are owned.
func land_for_sale() -> Rect2i:
	return LAND_AREAS[land + 1] if land < LAND_PRICES.size() else Rect2i()


## Its price in Heart Tokens, or -1 when there is none left.
func land_price() -> int:
	return LAND_PRICES[land] if land < LAND_PRICES.size() else -1


## Buy the next field. Returns false, and changes nothing, if there is none
## left or it costs more than the player has.
func buy_land() -> bool:
	var price: int = land_price()
	if price < 0 or tokens < price:
		return false
	land += 1
	tokens -= price
	Events.land_bought.emit()
	return true


# --- Pens -------------------------------------------------------------------


## The cells a pen covers.
func pen_rect(pen: Dictionary) -> Rect2i:
	var data: BuildableData = buildable_by_id(StringName(pen.id))
	return Rect2i(Vector2i(int(pen.x), int(pen.y)), data.footprint if data else Vector2i.ONE)


## Which pen covers a cell: its place in `pens`, or -1.
func pen_at(cell: Vector2i) -> int:
	for i: int in pens.size():
		if pen_rect(pens[i]).has_point(cell):
			return i
	return -1


## Build a pen with its top-left corner on a cell, paid for from the shed.
## Whether it fits there is the sanctuary's business.
func build_pen(buildable_id: StringName, corner: Vector2i) -> bool:
	var data: BuildableData = buildable_by_id(buildable_id)
	if data == null or not owns_plan(buildable_id) or not BuildRules.pay(data.cost_materials, shed):
		return false
	pens.append({"id": String(buildable_id), "x": corner.x, "y": corner.y})
	Events.buildable_placed.emit(buildable_id, corner)
	return true


## Moving is free. Beds inside stay where they are.
func move_pen(index: int, corner: Vector2i) -> void:
	pens[index].x = corner.x
	pens[index].y = corner.y


## Take a pen away. Every material it cost goes back into the shed.
func unbuild_pen(index: int) -> void:
	var data: BuildableData = buildable_by_id(StringName(pens[index].id))
	if data:
		BuildRules.refund(data.cost_materials, shed)
	pens.remove_at(index)


func _seed_pen() -> void:
	pens.append({"id": "pen_big", "x": STARTER_PEN.x, "y": STARTER_PEN.y})


func _seed_beds() -> void:
	for cell: Vector2i in STARTER_BEDS:
		if placed_at(cell) < 0:
			placed.append({"id": "bed", "x": cell.x, "y": cell.y})


## Pick up a plan found out in the world. Returns false if already owned.
func find_plan(buildable_id: StringName) -> bool:
	if owns_plan(buildable_id) or buildable_by_id(buildable_id) == null:
		return false
	plans.append(buildable_id)
	Events.plan_found.emit(buildable_id)
	return true


## Which built thing stands on a cell: its place in `placed`, or -1.
func placed_at(cell: Vector2i) -> int:
	for i: int in placed.size():
		if int(placed[i].x) == cell.x and int(placed[i].y) == cell.y:
			return i
	return -1


## Build something on a free cell, paid for from the shed. Returns false,
## and changes nothing, if the shed cannot pay or the cell is taken.
func build(buildable_id: StringName, cell: Vector2i) -> bool:
	var data: BuildableData = buildable_by_id(buildable_id)
	if data == null or not owns_plan(buildable_id) or placed_at(cell) >= 0:
		return false
	if no_more(buildable_id):
		return false
	if not BuildRules.pay(data.cost_materials, shed):
		return false
	placed.append({"id": String(buildable_id), "x": cell.x, "y": cell.y})
	if buildable_id == COOP:
		# The hens lay from the next morning.
		placed[-1].laid = day
		# And the count to its chicks starts.
		placed[-1].brood = day
	Events.buildable_placed.emit(buildable_id, cell)
	return true


## Moving is free.
func move_built(from: Vector2i, to: Vector2i) -> bool:
	var index: int = placed_at(from)
	if index < 0 or placed_at(to) >= 0:
		return false
	# Whoever sleeps in a bed goes with it.
	var sleeper: String = sleeper_at(from)
	if sleeper != "":
		animals[sleeper].bed = [to.x, to.y]
	placed[index].x = to.x
	placed[index].y = to.y
	return true


## Take something away. Every material it cost goes back into the shed.
func unbuild(cell: Vector2i) -> bool:
	var index: int = placed_at(cell)
	# A bed someone sleeps in stays until they have somewhere else.
	if index < 0 or sleeper_at(cell) != "":
		return false
	var data: BuildableData = buildable_by_id(StringName(placed[index].id))
	if data:
		BuildRules.refund(data.cost_materials, shed)
	placed.remove_at(index)
	return true


func helper_on(helper: StringName) -> bool:
	return helpers.get(helper, false)


func set_helper(helper: StringName, on: bool) -> void:
	helpers[helper] = on
	Events.helpers_changed.emit()


# --- The player's home ------------------------------------------------------


## Picked mushrooms the player has: what is in the purse.
func mushrooms_owned() -> int:
	return purse


## Buy the cottage with mushrooms from the purse. Returns false, and changes
## nothing, if it is owned or there are too few.
func buy_home() -> bool:
	if home_owned or purse < HOME_PRICE:
		return false
	purse -= HOME_PRICE
	home_owned = true
	Events.home_bought.emit()
	check_list()
	return true


## Whether the player has at least one of a piece.
func owns_furniture(id: StringName) -> bool:
	return furniture_count(id) > 0


## How many of a piece the player has, with what the home started with.
func furniture_count(id: StringName) -> int:
	var piece: StringName = Furniture.sold_as(id)
	var count: int = 0
	# The town home's own pieces count once it is the player's.
	for entry: Dictionary in Furniture.STARTER + Furniture.SANCTUARY + Furniture.BARN:
		if Furniture.sold_as(entry.id) == piece and (home_owned or entry.has("room")):
			count += 1
	for copy: StringName in furniture:
		if Furniture.sold_as(copy) == piece:
			count += 1
	return count


## How many beds stand in the home, not put away; or in the room at the
## sanctuary.
func beds_out(sanctuary: bool = false) -> int:
	var count: int = 0
	for id: StringName in home_pieces():
		if Furniture.is_bed(id) and (furniture_room(id) == HomeRoom.SANCTUARY) == sanctuary:
			count += 1
	return count


## Whether a piece may be put away: it is out, and it is not the last bed
## standing in its building, which is needed to sleep in.
func can_store(id: StringName) -> bool:
	if home_stored.has(id) or not home_pieces().has(id):
		return false
	return not Furniture.is_bed(id) or beds_out(furniture_room(id) == HomeRoom.SANCTUARY) > 1


## Every piece out in the home or the room at the sanctuary: what they
## started with and what has been bought, less what is put away.
func home_pieces() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Dictionary in Furniture.STARTER + Furniture.SANCTUARY + Furniture.BARN:
		if not home_stored.has(entry.id):
			ids.append(entry.id)
	for id: StringName in furniture:
		if not home_stored.has(id):
			ids.append(id)
	return ids


## The cell a piece stands on in the home.
func furniture_cell(id: StringName) -> Vector2i:
	return home_layout.get(id, Furniture.item(id).get("cell", Vector2i.ZERO))


## The room a piece is in: 0 is the first.
func furniture_room(id: StringName) -> int:
	return home_room_of.get(id, Furniture.item(id).get("room", 0))


## Put a piece somewhere else in the home, or out into it if it was put
## away; in the room it is in if no room is given. The room says whether
## it may.
func move_furniture(id: StringName, cell: Vector2i, room: int = -1) -> void:
	home_layout[id] = cell
	if room >= 0:
		home_room_of[id] = room
	home_stored.erase(id)
	Events.furniture_moved.emit(id)


func owns_room(room: int) -> bool:
	return room == 0 or room == HomeRoom.SANCTUARY or room == HomeRoom.BARN or home_extra.has(room)


## What a room costs to add, in mushrooms; -1 if there is no such room.
func room_price(room: int) -> int:
	return Furniture.price(StringName("room_%d" % (room + 1)))


## Add a room to the home with mushrooms from the purse. Returns false, and
## changes nothing, if there is no home, it has the room already, the room
## it would open off is not there yet, or there are too few mushrooms.
func buy_room(room: int = 1) -> bool:
	var cost: int = room_price(room)
	if not home_owned or owns_room(room) or cost < 0 or purse < cost or not HomeRoom.joins_owned(room):
		return false
	purse -= cost
	home_extra.append(room)
	Events.room_bought.emit()
	return true


## Put a piece away. The last bed standing stays out: it is needed to
## sleep in.
func store_furniture(id: StringName) -> bool:
	if not can_store(id):
		return false
	home_stored.append(id)
	Events.furniture_moved.emit(id)
	return true


## Turn a piece round to face the other way, or back.
func flip_furniture(id: StringName) -> void:
	if home_flipped.has(id):
		home_flipped.erase(id)
	else:
		home_flipped.append(id)
	Events.furniture_moved.emit(id)


## Buy a piece of furniture for the home with mushrooms from the purse.
## Returns false, and changes nothing, if the player
## has Furniture.LIMIT of it already, the shop does not sell it or there
## are too few mushrooms.
func buy_furniture(id: StringName) -> bool:
	var cost: int = Furniture.price(id)
	if cost < 0 or furniture_count(id) >= Furniture.LIMIT or purse < cost:
		return false
	purse -= cost
	var copy: StringName = _new_copy(id)
	furniture.append(copy)
	home_stored.append(copy)   # it waits to be placed
	Events.furniture_bought.emit(copy)
	check_list()
	return true


## An id for one more of a piece: the piece's own if no copy has it, or else
## with the lowest number none has.
func _new_copy(id: StringName) -> StringName:
	var taken: Array[StringName] = furniture.duplicate()
	for entry: Dictionary in Furniture.STARTER + Furniture.SANCTUARY + Furniture.BARN:
		taken.append(entry.id)
	if not taken.has(id):
		return id
	var number: int = 2
	while taken.has(StringName("%s#%d" % [id, number])):
		number += 1
	return StringName("%s#%d" % [id, number])


# --- Saving -----------------------------------------------------------------


func _rooms_to_save() -> Dictionary:
	var plain: Dictionary = {}
	for id: StringName in home_room_of:
		plain[String(id)] = home_room_of[id]
	return plain


func _layout_to_save() -> Dictionary:
	var plain: Dictionary = {}
	for id: StringName in home_layout:
		plain[String(id)] = [home_layout[id].x, home_layout[id].y]
	return plain


## Everything worth keeping, as plain data that survives JSON.
func to_save() -> Dictionary:
	var bag: Array[String] = []
	for species_id: StringName in _species_bag:
		bag.append(String(species_id))
	var unlocked: Array[String] = []
	for unlock: StringName in unlocks:
		unlocked.append(String(unlock))
	var stock: Dictionary = {}
	for material: StringName in materials:
		stock[String(material)] = materials[material]
	var owned: Array[String] = []
	for plan: StringName in plans:
		owned.append(String(plan))
	var stored: Dictionary = {}
	for material: StringName in shed:
		stored[String(material)] = shed[material]
	return {
		"day": day,
		"play_seconds": play_seconds,
		"expeditions": expeditions,
		"waiting_capacity": waiting_capacity,
		"berries": berries,
		"carrots": carrots,
		"eggs": eggs + lures_out,
		"crops": _crops_to_save(),
		"tokens": tokens,
		"homes_found": homes_found,
		"points": points,
		"level": level,
		"phase": phase,
		"celebrated_level": celebrated_level,
		"levels_from_one": true,
		"celebrated_phase": celebrated_phase,
		"has_shovel": has_shovel,
		"attacks_defended": attacks_defended,
		"learned_class": String(learned_class),
		"trained": trained,
		"dens_marked": dens_marked,
		"dens_found": dens_found.map(func(den: StringName) -> String: return String(den)),
		"den_cleared_on": _den_days(),
		"powers_shown": powers_shown.map(func(power: StringName) -> String: return String(power)),
		"bear_warned": bear_warned,
		"bear_visits": bear_visits,
		"bear_due": bear_due,
		"wolf_warned": wolf_warned,
		"wolf_visits": wolf_visits,
		"wolf_due": wolf_due,
		"mushrooms_picked": mushrooms_picked,
		"ticked": ticked.map(func(item: StringName) -> String: return String(item)),
		"materials": stock,
		"purse": purse,
		"furniture": furniture.map(func(id: StringName) -> String: return String(id)),
		"home_layout": _layout_to_save(),
		"home_extra": home_extra,
		"home_room_of": _rooms_to_save(),
		"home_stored": home_stored.map(func(id: StringName) -> String: return String(id)),
		"home_flipped": home_flipped.map(func(id: StringName) -> String: return String(id)),
		"shed": stored,
		"cart": cart,
		"placed": placed,
		"plans": owned,
		"starter_beds": true,
		"pens": pens,
		"land": land,
		"home_owned": home_owned,
		"animals": animals,
		"unlocks": unlocked,
		"requests": requests,
		"mailbox": mailbox,
		"next_animal_number": _next_animal_number,
		"species_bag": bag,
		"helpers": {"tracks": helper_on(&"tracks"), "rings": helper_on(&"rings"), "joystick": helper_on(&"joystick")},
	}


## Put a saved game back. Anything missing from the save keeps its default,
## so an older save still loads after new things are added.
func load_save(data: Dictionary) -> void:
	reset()
	day = int(data.get("day", day))
	play_seconds = float(data.get("play_seconds", play_seconds))
	expeditions = int(data.get("expeditions", expeditions))
	# Never less than the sanctuary starts with.
	waiting_capacity = maxi(int(data.get("waiting_capacity", 0)), BASE_WAITING_CAPACITY)
	berries = int(data.get("berries", berries))
	_next_animal_number = int(data.get("next_animal_number", _next_animal_number))
	var stock: Dictionary = data.get("materials", {})
	for material: String in stock:
		materials[StringName(material)] = int(stock[material])
	var stored: Dictionary = data.get("shed", {})
	for material: String in stored:
		shed[StringName(material)] = int(stored[material])
	cart = clampi(int(data.get("cart", 0)), 0, CART_IDS.size())
	placed.clear()
	for piece: Dictionary in data.get("placed", []):
		placed.append({"id": String(piece.id), "x": int(piece.x), "y": int(piece.y)})
		# The day a garden bed was planted.
		if piece.has("planted"):
			placed[-1].planted = int(piece.planted)
			# What grows in it; a bed from before other crops grows carrots.
			if piece.has("crop") and CROPS.has(StringName(piece.crop)):
				placed[-1].crop = String(piece.crop)
		# A coop: the eggs waiting in it, and the day they were last counted.
		if piece.has("laid"):
			placed[-1].laid = int(piece.laid)
			placed[-1].eggs = int(piece.get("eggs", 0))
			# The day the count to its chicks started; a coop from before
			# chicks starts counting now (below, once the day is known).
			if piece.has("brood"):
				placed[-1].brood = int(piece.brood)
		# A save from before plans were sold keeps the know-how for what it built.
		if not data.has("plans") and not plans.has(StringName(piece.id)):
			plans.append(StringName(piece.id))
	for plan: String in data.get("plans", []):
		plans.append(StringName(plan))
	# A save from before beds could be picked up gets the first pen's beds.
	if not data.has("starter_beds"):
		_seed_beds()
	land = clampi(int(data.get("land", 0)), 0, LAND_PRICES.size())
	home_owned = bool(data.get("home_owned", false))
	# A save from before the purse kept its mushrooms in the bag and the shed.
	purse = int(data.get("purse", 0)) + materials.get(&"mushroom", 0) + shed.get(&"mushroom", 0)
	materials.erase(&"mushroom")
	shed.erase(&"mushroom")
	furniture.clear()
	for id: String in data.get("furniture", []):
		furniture.append(StringName(id))
	home_extra.clear()
	for room: Variant in data.get("home_extra", []):
		home_extra.append(int(room))
	# A save from when there was one room to add, bought at the shop.
	if int(data.get("home_rooms", 1)) >= 2 and home_extra.is_empty():
		home_extra.append(1)
	home_room_of.clear()
	var room_of: Dictionary = data.get("home_room_of", {})
	for id: String in room_of:
		home_room_of[StringName(id)] = int(room_of[id])
	home_stored.clear()
	for id: String in data.get("home_stored", []):
		home_stored.append(StringName(id))
	home_flipped.clear()
	for id: String in data.get("home_flipped", []):
		home_flipped.append(StringName(id))
	home_layout.clear()
	var layout: Dictionary = data.get("home_layout", {})
	for id: String in layout:
		home_layout[StringName(id)] = Vector2i(int(layout[id][0]), int(layout[id][1]))
	wake_in_home = false
	wake_at_sanctuary = false
	# And one from before pens could be built gets the first pen.
	pens.clear()
	if not data.has("pens"):
		_seed_pen()
	for pen: Dictionary in data.get("pens", []):
		pens.append({"id": String(pen.id), "x": int(pen.x), "y": int(pen.y)})
	var saved_animals: Dictionary = data.get("animals", {})
	for uid: String in saved_animals:
		animals[uid] = saved_animals[uid]
	for unlock: String in data.get("unlocks", []):
		unlocks.append(StringName(unlock))
	if data.has("requests"):
		requests.clear()
		var saved_requests: Dictionary = data.requests
		for adopter_id: String in saved_requests:
			requests[adopter_id] = saved_requests[adopter_id]
	for card: Dictionary in data.get("mailbox", []):
		mailbox.append(card)
	for species_id: String in data.get("species_bag", []):
		_species_bag.append(StringName(species_id))
	tokens = int(data.get("tokens", 0))
	# A save from before homes were counted starts from the animals adopted.
	homes_found = int(data.get("homes_found", animals_with_status(&"adopted").size()))
	# Levels go by points. A save from before points has its homes found and
	# two for each attack defended. A save from when levels started at 0 has
	# had the celebrations it had: each is one higher now.
	points = int(data.get("points", homes_found * POINTS_ADOPTION + int(data.get("attacks_defended", 0)) * POINTS_VISIT))
	level = level_for(points)
	phase = int(data.get("phase", phase_for(homes_found)))
	celebrated_level = int(data.get("celebrated_level", 0)) + (0 if data.has("levels_from_one") else 1)
	celebrated_phase = int(data.get("celebrated_phase", 1))
	has_shovel = bool(data.get("has_shovel", false))
	attacks_defended = int(data.get("attacks_defended", 0))
	learned_class = StringName(String(data.get("learned_class", "")))
	trained = bool(data.get("trained", false))
	dens_marked = bool(data.get("dens_marked", false))
	dens_found.clear()
	for den: String in data.get("dens_found", []):
		dens_found.append(StringName(den))
	dens_moved_owed = dens_marked and not data.has("dens_found")
	den_cleared_on.clear()
	var cleared_on: Dictionary = data.get("den_cleared_on", {})
	for den: String in cleared_on:
		den_cleared_on[StringName(den)] = int(cleared_on[den])
	dens_trouble_owed = dens_marked and not data.has("den_cleared_on")
	powers_shown.clear()
	for power: String in data.get("powers_shown", []):
		powers_shown.append(StringName(power))
	celebrated_from = celebrated_level
	bear_warned = bool(data.get("bear_warned", false))
	bear_about = false
	bear_out = false
	bear_visits = int(data.get("bear_visits", 1 if attacks_defended > 0 else 0))
	bear_due = float(data.get("bear_due", -1.0))
	# Warned of a bear and none on its way (a save from before bears came
	# back, or one left in the middle of a visit): one comes as after a first.
	if bear_warned and bear_due < 0.0:
		bear_due = play_seconds + BEAR_SECOND_AFTER
	wolf_about = false
	lures_out = 0
	wolf_warned = bool(data.get("wolf_warned", false))
	wolf_visits = int(data.get("wolf_visits", 0))
	wolf_due = float(data.get("wolf_due", -1.0))
	# A bear has been faced and no wolf is on its way (a save from before
	# wolves, or one left in the middle of a wolf's visit): one may come
	# after a while.
	if bear_visits > 0 and wolf_due < 0.0:
		wolf_due = play_seconds + WOLF_FIRST_AFTER
	# A save from before the checklist counts the mushrooms it holds, and has
	# the ticks for what it has done. One that has had phase 1's celebration
	# stays complete; any other is in phase 1 until its list is done.
	mushrooms_picked = int(data.get("mushrooms_picked", purse))
	ticked.clear()
	for item: String in data.get("ticked", []):
		if CHECKLIST.has(StringName(item)):
			ticked.append(StringName(item))
	if celebrated_phase < 2:
		phase = 1
	_tick_list(true)
	# A save whose farm opened before carrots were counted gets its stock now.
	carrots = int(data.get("carrots", -1))
	_open_carrot_stock()
	for piece: Dictionary in placed:
		if piece.id == String(COOP) and not piece.has("brood"):
			piece.brood = day
	eggs = int(data.get("eggs", 0))
	var harvest: Dictionary = data.get("crops", {})
	for crop: String in harvest:
		if CROP_PRICE.has(StringName(crop)):
			crops[StringName(crop)] = clampi(int(harvest[crop]), 0, CROP_MAX)
	var saved_helpers: Dictionary = data.get("helpers", {})
	for helper: String in saved_helpers:
		if helpers.has(StringName(helper)):
			helpers[StringName(helper)] = bool(saved_helpers[helper])


## A brand new game.
func reset() -> void:
	day = 1
	homes_found = 0
	points = 0
	level = 1
	phase = 1
	celebrated_level = 1
	celebrated_phase = 1
	celebrated_from = 1
	powers_shown.clear()
	has_shovel = false
	attacks_defended = 0
	learned_class = &""
	trained = false
	dens_marked = false
	dens_found.clear()
	dens_moved_owed = false
	den_cleared_on.clear()
	dens_trouble_owed = false
	bear_warned = false
	bear_about = false
	bear_out = false
	bear_visits = 0
	bear_due = -1.0
	wolf_about = false
	wolf_warned = false
	wolf_visits = 0
	wolf_due = -1.0
	lures_out = 0
	mushrooms_picked = 0
	ticked.clear()
	play_seconds = 0.0
	expeditions = 0
	waiting_capacity = BASE_WAITING_CAPACITY
	berries = 0
	carrots = -1
	eggs = 0
	crops.clear()
	materials.clear()
	shed.clear()
	cart = 0
	placed.clear()
	pens.clear()
	_seed_pen()
	land = 0
	home_owned = false
	wake_in_home = false
	wake_at_sanctuary = false
	purse = 0
	furniture.clear()
	home_layout.clear()
	home_stored.clear()
	home_flipped.clear()
	home_extra.clear()
	home_room_of.clear()
	plans.clear()
	animals.clear()
	unlocks.clear()
	requests.clear()
	mailbox.clear()
	travelling.clear()
	_next_animal_number = 1
	_species_bag.clear()
	tokens = 0
	_seed_beds()
	refresh_requests()


## Add a newly rescued animal. Returns its uid.
## What makes one animal itself: decided the moment it is found in the wild,
## and carried into its record when it is rescued.
func new_identity(species: SpeciesData) -> Dictionary:
	return {
		# Its own colour, as a hex string so it saves as JSON.
		"coat": species.random_coat().to_html(false),
		# One value per axis; only the revealed axes are known to the player.
		"traits": Matchmaking.roll_traits(_rng),
		"revealed": Matchmaking.roll_revealed(_rng),
		"nickname": AnimalNames.pick(_rng),
	}


func add_rescued(species: SpeciesData, identity: Dictionary = {}) -> String:
	if identity.is_empty():
		identity = new_identity(species)
	var uid: String = "%s_%d" % [species.id, _next_animal_number]
	_next_animal_number += 1
	animals[uid] = {
		"uid": uid,
		"species_id": String(species.id),
		"nickname": identity.nickname,
		"coat": identity.coat,
		"traits": identity.traits,
		"revealed": identity.revealed,
		"care_days_done": 0,
		"status": "healing",
		"adopter_id": "",
		"rescued_on_day": day,
	}
	# A newcomer asks for something within seconds, so there is care to give on day one.
	CareSystem.start_care(animals[uid], play_seconds, _rng)
	return uid


## Which animal is hiding out there this trip. Every species in the pool
## turns up once, in a random order, before any comes round again. Species
## in `avoid` (already out on this trip) are passed over where possible.
func next_species(pool: Array[SpeciesData], avoid: Array[StringName] = []) -> SpeciesData:
	if _species_bag.is_empty():
		for species: SpeciesData in pool:
			_species_bag.append(species.id)
		# Fisher-Yates, on our own generator.
		for i: int in range(_species_bag.size() - 1, 0, -1):
			var j: int = _rng.randi_range(0, i)
			var swap: StringName = _species_bag[i]
			_species_bag[i] = _species_bag[j]
			_species_bag[j] = swap
	var pick: int = _species_bag.size() - 1
	while pick > 0 and _species_bag[pick] in avoid:
		pick -= 1
	var wanted: StringName = _species_bag.pop_at(pick)
	for species: SpeciesData in pool:
		if species.id == wanted:
			return species
	return pool[0]


func adopter_by_id(adopter_id: String) -> AdopterData:
	return load("res://data/adopters/%s.tres" % adopter_id) as AdopterData


## Called each morning (and at the start). Adopters with no wish get a new
## one. If everyone still had one, the oldest is swapped for something new.
func refresh_requests() -> void:
	var any_empty: bool = false
	var oldest: String = ""
	for adopter_id: String in ADOPTER_IDS:
		if not requests.has(adopter_id):
			any_empty = true
			_post_request(adopter_id)
		elif oldest == "" or requests[adopter_id].posted_day < requests[oldest].posted_day:
			oldest = adopter_id
	if not any_empty and oldest != "":
		_post_request(oldest)


## Called each morning: adopted pets write home.
func deliver_post() -> void:
	for record: Dictionary in animals_with_status(&"adopted"):
		if Matchmaking.sends_postcard(record, day, _rng):
			mailbox.append({
				"uid": record.uid,
				"adopter_id": String(record.adopter_id),
				"tokens": _rng.randi_range(1, 3),
			})


## A finished mini-game may teach the player a hidden trait. Returns the
## axis found out, or "".
func discover_trait(record: Dictionary) -> String:
	return Matchmaking.roll_discovery(record, _rng)


## How much each kind of animal counts when a townsperson's new wish names
## a kind: every kind they have room for, their favourites (the kinds in
## their own wish pool) more, and more again for a kind that nobody else on
## the board is asking for.
func wish_kinds(adopter_id: String) -> Dictionary:
	var adopter: AdopterData = adopter_by_id(adopter_id)
	var asked: Dictionary = {}
	for other: String in requests:
		if other != adopter_id:
			for wish: Dictionary in requests[other].wishes:
				if wish.axis == "species":
					asked[wish.value] = true
	var kinds: Dictionary = {}
	for species_id: String in SPECIES_IDS:
		var species: SpeciesData = species_by_id(species_id)
		if species == null or species.size > adopter.max_size:
			continue
		var counts: float = 1.0
		if adopter.wish_pool.has("species:" + species_id):
			counts *= WISH_FAVOURITE
		if not asked.has(species_id):
			counts *= WISH_UNASKED
		kinds[species_id] = counts
	return kinds


func _post_request(adopter_id: String) -> void:
	requests[adopter_id] = {
		"wishes": Matchmaking.roll_wishes(adopter_by_id(adopter_id).wish_pool, _rng, wish_kinds(adopter_id)),
		"posted_day": day,
	}


## Give an animal a home. Always succeeds if that adopter has a wish today.
## Returns Matchmaking.grade()'s result, or {} if they have none.
func adopt(animal_uid: String, adopter_id: String) -> Dictionary:
	if not requests.has(adopter_id) or not animals.has(animal_uid):
		return {}
	var record: Dictionary = animals[animal_uid]
	var result: Dictionary = Matchmaking.grade(record, requests[adopter_id].wishes)
	record.status = "adopted"
	record.adopter_id = adopter_id
	record.adopted_on_day = day
	# Its new family knows it through and through.
	record.revealed = Matchmaking.AXES.duplicate()
	requests.erase(adopter_id)
	travelling.erase(animal_uid)
	tokens += result.tokens
	homes_found += 1
	points += POINTS_ADOPTION
	level = level_for(points)
	_open_carrot_stock()
	_tick_list()
	var reached: StringName = _mark_celebrated()
	Events.adoption_completed.emit(animal_uid, StringName(adopter_id), result.grade)
	if reached != &"":
		Events.journey_reached.emit(reached, level)
	return result


## What is owed a celebration: "phase" when a phase has been completed since
## the last one, else "level" when a level has been reached, else "". When a
## home found completes the phase, the phase's is the only one.
func celebration_owed() -> StringName:
	if phase > celebrated_phase:
		return &"phase"
	return &"level" if level > celebrated_level else &""


func _mark_celebrated() -> StringName:
	var owed: StringName = celebration_owed()
	if owed != &"":
		celebrated_from = celebrated_level
	celebrated_level = level
	celebrated_phase = phase
	return owed


## A save from before celebrations that is already past a level or a phase
## gets the biggest one it is owed, once, as the game opens.
func celebrate_owed() -> void:
	var owed: StringName = _mark_celebrated()
	if owed != &"":
		Events.journey_reached.emit(owed, level)


# --- Phase 1's checklist ------------------------------------------------------


## Whether a requirement is met as things stand now.
func list_met(item: StringName) -> bool:
	match item:
		&"homes":
			return homes_found >= PHASE_GOALS[0]
		&"mushrooms":
			return mushrooms_picked >= MUSHROOMS_GOAL
		&"home":
			return home_owned
		&"furniture":
			return not furniture.is_empty()
		&"garden":
			return placed.any(func(piece: Dictionary) -> bool: return piece.id == String(GARDEN_BED) and piece.has("planted"))
	return false


func is_ticked(item: StringName) -> bool:
	return ticked.has(item)


## What the Journey page says beside a requirement that is counted: '7 of 20',
## never more than its goal. "" for the others.
func list_count(item: StringName) -> String:
	if item == &"homes":
		return "%d of %d" % [mini(homes_found, PHASE_GOALS[0]), PHASE_GOALS[0]]
	if item == &"mushrooms":
		return "%d of %d" % [mini(mushrooms_picked, MUSHROOMS_GOAL), MUSHROOMS_GOAL]
	return ""


## Tick what has just been done, and complete phase 1 with the last tick.
## `quiet` is for a save being loaded: no notes.
func _tick_list(quiet: bool = false) -> void:
	for item: StringName in CHECKLIST:
		if not ticked.has(item) and list_met(item):
			ticked.append(item)
			if not quiet:
				Events.list_ticked.emit(item)
	if phase == 1 and ticked.size() == CHECKLIST.size():
		phase = 2


## Something on the list may have been done away from an adoption. The
## celebration is sent a moment later, after whatever the purchase itself
## celebrates.
func check_list() -> void:
	_tick_list()
	var reached: StringName = _mark_celebrated()
	if reached != &"":
		_send_reached.call_deferred(reached)


func _send_reached(what: StringName) -> void:
	Events.journey_reached.emit(what, level)


# --- Phase 2: the bear --------------------------------------------------------


## A bear has been spotted: the bear walks out of the woods once the player
## is next outdoors at the sanctuary. The first time the warning's card shows;
## after that a note at the top of the screen. Nothing while one is already
## about.
func call_bear() -> void:
	if bear_about:
		return
	var first: bool = not bear_warned
	bear_about = true
	bear_out = false
	bear_warned = true
	bear_due = -1.0
	if first:
		Events.bear_spotted.emit()
	else:
		Events.journey_noted.emit("!A bear is in the woods")


## How many parts the next bear's ring has: more as bears are turned away.
func bear_ring() -> int:
	return mini(BEAR_RING_MOST, BEAR_RING + attacks_defended / BEAR_RING_EVERY)


## A visit is over, however it ended: the next bear is on its way.
func _bear_visit_over() -> void:
	bear_visits += 1
	bear_due = play_seconds + (BEAR_SECOND_AFTER if bear_visits == 1 else _rng.randf_range(BEAR_RETURN.x, BEAR_RETURN.y))
	# The first bear has been faced: a wolf may come, after a while.
	if wolf_due < 0.0 and wolf_visits == 0:
		wolf_due = play_seconds + WOLF_FIRST_AFTER
	# And storms.
	Weather.bear_faced()


## The bear has gone back to the woods: scared off, which counts as an attack
## defended and pays a few Heart Tokens, or having eaten or found nothing,
## which does neither.
func bear_left(scared: bool) -> void:
	bear_about = false
	bear_out = false
	_bear_visit_over()
	if scared:
		_turned_away("The bear ran off")
	Events.bear_gone.emit(scared)


## The elder teaches a class, or changes it: &"hunter", &"mage" or
## &"warrior". The first
## one learned ticks the Journey page's row, with a note; a change says so.
func learn_class(which: StringName) -> void:
	if which == learned_class or which == &"":
		return
	var first: bool = learned_class == &""
	learned_class = which
	Events.journey_noted.emit(("%s · %s" if first else "%s · now a %s") % [PHASE_2_LABELS[1], class_title()])
	Events.class_learned.emit(which)


## The elder's training is over: finished, or turned down.
func finish_training() -> void:
	if trained:
		return
	trained = true
	Events.training_finished.emit()


## The elder marks where the Wolf Den and the Bear Cave are to be looked for
## (Island.DEN_RINGS): two rings on the mini-map, and a note.
func mark_dens() -> void:
	if dens_marked:
		return
	dens_marked = true
	Events.journey_noted.emit("%s · Marked on your map" % PHASE_2_LABELS[2])
	Events.dens_marked.emit()


## The Bear Cave (&"bear") or the Wolf Den (&"wolf") is found: the player
## came near it (DenAnimal), marked or not. Points and a note; the second
## ticks the Journey page's row.
func find_den(which: StringName) -> void:
	if dens_found.has(which) or not DEN_NAMES.has(which):
		return
	dens_found.append(which)
	add_points(POINTS_DEN)
	if dens_found.size() >= DEN_NAMES.size():
		Events.journey_noted.emit(PHASE_2_LABELS[2])
	Events.journey_noted.emit("Found the %s · %d of %d · +%d points" % [DEN_NAMES[which], dens_found.size(), DEN_NAMES.size(), POINTS_DEN])
	Events.den_found.emit(which)


## An older save's note that the wolf's ring is in Duck Pond now, once.
func tell_dens_moved() -> void:
	if not dens_moved_owed:
		return
	dens_moved_owed = false
	if not dens_found.has(&"wolf"):
		Events.journey_noted.emit("The wolves' mark has moved · Duck Pond, by the lagoon")
	# Saved with dens_found in it, so it is not said again.
	Events.dens_marked.emit()


## den_cleared_on as the save keeps it.
func _den_days() -> Dictionary:
	var days: Dictionary = {}
	for den: StringName in den_cleared_on:
		days[String(den)] = den_cleared_on[den]
	return days


## Whether undead are at a den (Design Bible: 'Undead targets'): from the
## elder's marking of the map until it is cleared, and again DEN_BACK_DAYS
## mornings after that.
func den_troubled(which: StringName) -> bool:
	if phase < 2 or not dens_marked or not DEN_NAMES.has(which):
		return false
	return not den_cleared_on.has(which) or day >= den_cleared_on[which] + DEN_BACK_DAYS


## How many of the dens have been cleared at least once.
func dens_cleared() -> int:
	return den_cleared_on.size()


## A den's undead are all defeated (DenAnimal). The first time: points,
## Heart Tokens and a note, and the second den ticks the Journey page's row.
## A den cleared again gives a point.
func clear_den(which: StringName) -> void:
	if not den_troubled(which):
		return
	var first: bool = not den_cleared_on.has(which)
	den_cleared_on[which] = day
	if first:
		tokens += CLEAR_REWARD
		add_points(POINTS_CLEAR)
		if den_cleared_on.size() >= DEN_NAMES.size():
			Events.journey_noted.emit(PHASE_2_LABELS[3])
		Events.journey_noted.emit("The %s is clear · %d of %d · +%d Heart Tokens · +%d points" % [DEN_NAMES[which], den_cleared_on.size(), DEN_NAMES.size(), CLEAR_REWARD, POINTS_CLEAR])
	else:
		add_points(POINTS_CLEAR_AGAIN)
		Events.journey_noted.emit("The %s is clear again · +%d point" % [DEN_NAMES[which], POINTS_CLEAR_AGAIN])
	Events.den_cleared.emit(which)


## A save from before the undead, with the dens marked: one note, once.
func tell_dens_troubled() -> void:
	if not dens_trouble_owed:
		return
	dens_trouble_owed = false
	Events.journey_noted.emit("!Something is at the dens")
	# Saved with den_cleared_on in it, so it is not said again.
	Events.dens_marked.emit()


## The learned class as the Journey page names it, or "" with none.
func class_title() -> String:
	return String(learned_class).capitalize()


## A predator was turned away: it counts as an attack defended, pays a few
## Heart Tokens, and a note says so in `words`.
func _turned_away(words: String) -> void:
	attacks_defended += 1
	tokens += BEAR_REWARD
	var paid: String = " · +%d Heart Tokens · +%d points" % [BEAR_REWARD, POINTS_VISIT]
	add_points(POINTS_VISIT)
	if attacks_defended == ATTACKS_GOAL:
		Events.journey_noted.emit("Defend the sanctuary from %d attacks" % ATTACKS_GOAL)
		Events.journey_noted.emit(words + paid)
	elif attacks_defended < ATTACKS_GOAL:
		Events.journey_noted.emit("%s · %d of %d%s" % [words, attacks_defended, ATTACKS_GOAL, paid])
	else:
		Events.journey_noted.emit(words + paid)


## The world was built again (a morning): a bear that was out has gone, and
## nothing is counted. One only warned of still comes.
func end_bear_visit() -> void:
	if wolf_about:
		# The wolf is the dusk visitor: a morning ends its visit whether it
		# had walked out or not. Lures still out come back.
		bear_about = false
		bear_out = false
		wolf_about = false
		while lures_out > 0:
			take_back_lure()
		_wolf_visit_over()
	elif bear_out:
		bear_about = false
		bear_out = false
		_bear_visit_over()


# --- Phase 2: the wolf --------------------------------------------------------


## A wolf howls as a dusk begins: it walks out of the woods a little later,
## once the player is outdoors at the sanctuary. The first time the howl's
## card shows; after that a note. Nothing while a predator is already about,
## and no wolf at all with no coop built: it comes for the eggs.
func call_wolf() -> void:
	if bear_about or built_count(COOP) == 0:
		return
	var first: bool = not wolf_warned
	bear_about = true
	bear_out = false
	wolf_about = true
	wolf_warned = true
	wolf_due = -1.0
	wolf_howled = play_seconds
	if first:
		Events.wolf_spotted.emit()
	else:
		Events.journey_noted.emit("!A wolf is howling")


## How many parts the next wolf's ring has: more as predators are turned away.
func wolf_ring() -> int:
	return mini(WOLF_RING_MOST, WOLF_RING + attacks_defended / BEAR_RING_EVERY)


func _wolf_visit_over() -> void:
	wolf_visits += 1
	wolf_due = play_seconds + _rng.randf_range(WOLF_RETURN.x, WOLF_RETURN.y)


## The wolf has gone back to the woods: turned away (scared off, or `fed`
## from lures), which counts and pays like a bear scared off, or having
## taken eggs or found none, which does neither.
func wolf_left(turned: bool, fed: bool = false) -> void:
	bear_about = false
	bear_out = false
	wolf_about = false
	_wolf_visit_over()
	if turned:
		_turned_away("The wolf went home fed" if fed else "The wolf ran off")
	Events.bear_gone.emit(turned)


## The coop a wolf would go for: the one with the most eggs lying, or
## (-1, -1) with no coop built.
func wolf_coop() -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var most: int = -1
	for piece: Dictionary in placed:
		if piece.id != String(COOP):
			continue
		var cell: Vector2i = Vector2i(int(piece.x), int(piece.y))
		if coop_eggs(cell) > most:
			most = coop_eggs(cell)
			best = cell
	return best


## The wolf takes eggs lying at a coop: WOLF_TAKES at most. Returns how many.
func wolf_takes(cell: Vector2i) -> int:
	var waiting: int = coop_eggs(cell)
	var taken: int = mini(waiting, WOLF_TAKES)
	if taken > 0:
		var piece: Dictionary = placed[placed_at(cell)]
		piece.eggs = waiting - taken
		piece.laid = day
	return taken


## Whether an egg can be laid down as a lure now.
func can_lay_lure() -> bool:
	return wolf_about and eggs > 0 and lures_out < LURES_MOST


## An egg leaves the bag to lie as a lure. False, and nothing changed, if
## there is none to lay or enough are out.
func lay_lure() -> bool:
	if not can_lay_lure():
		return false
	eggs -= 1
	lures_out += 1
	Events.bag_changed.emit(true)
	return true


## A lure the wolf never ate goes back into the bag.
func take_back_lure() -> void:
	if lures_out <= 0:
		return
	lures_out -= 1
	eggs += 1
	Events.bag_changed.emit(true)


## The bear ate what grew in a garden bed: the bed is left empty.
func bear_eats(cell: Vector2i) -> void:
	var index: int = placed_at(cell)
	if index >= 0 and placed[index].id == String(GARDEN_BED):
		placed[index].erase("planted")
		placed[index].erase("crop")


## The garden bed a bear would go for: the one furthest grown, or (-1, -1)
## with none planted.
func bear_bed() -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_grown: float = -1.0
	for piece: Dictionary in placed:
		if piece.id != String(GARDEN_BED) or not piece.has("planted"):
			continue
		var cell: Vector2i = Vector2i(int(piece.x), int(piece.y))
		var grown: float = minf(1.0, float(day - int(piece.planted)) / CROP_MORNINGS[bed_crop(cell)])
		if grown > best_grown:
			best_grown = grown
			best = cell
	return best


## Testing only: mushrooms as if picked.
func give_test_mushrooms(count: int) -> void:
	purse += count
	mushrooms_picked += count
	check_list()


## The farm opens at level 2; the keepsake stands at the sanctuary's gate
## once phase 1 is complete.
func farm_open() -> bool:
	return level >= FARM_LEVEL


func has_keepsake() -> bool:
	return phase > 1


# --- The farm: carrots and garden beds --------------------------------------


## Carrots are endless until the farm opens; from then there is a stock.
func _open_carrot_stock() -> void:
	if farm_open() and carrots < 0:
		carrots = CARROTS_START


## A carrot is put down or offered. The stock never falls below its floor, so
## there is always one to give.
func use_carrot() -> void:
	if carrots > CARROTS_FLOOR:
		carrots -= 1


func garden_beds() -> int:
	return built_count(GARDEN_BED)


## How many of a thing stand at the sanctuary.
func built_count(buildable_id: StringName) -> int:
	var count: int = 0
	for piece: Dictionary in placed:
		if piece.id == String(buildable_id):
			count += 1
	return count


## True when no more of a thing may be built: garden beds stop at six, coops
## at two.
func no_more(buildable_id: StringName) -> bool:
	if buildable_id == GARDEN_BED:
		return garden_beds() >= GARDEN_BEDS_MAX
	if buildable_id == COOP:
		return built_count(COOP) >= COOPS_MAX
	return false


## A garden bed's state: &"empty", &"planted" or &"ready", or &"" where no
## bed stands. A bed is ready once its crop's mornings have passed: carrots
## and strawberries the next morning, whenever they were planted.
func bed_state(cell: Vector2i) -> StringName:
	var index: int = placed_at(cell)
	if index < 0 or placed[index].id != String(GARDEN_BED):
		return &""
	if not placed[index].has("planted"):
		return &"empty"
	return &"ready" if day - int(placed[index].planted) >= CROP_MORNINGS[bed_crop(cell)] else &"planted"


## What grows in a bed, or &"" in an empty one or where no bed stands.
func bed_crop(cell: Vector2i) -> StringName:
	var index: int = placed_at(cell)
	if index < 0 or placed[index].id != String(GARDEN_BED) or not placed[index].has("planted"):
		return &""
	return StringName(placed[index].get("crop", String(CARROT)))


## How a bed's crop looks: &"sprout" the day it is planted, &"mid" from its
## second day if it takes more than one morning, &"ready" in fruit.
func bed_stage(cell: Vector2i) -> StringName:
	var state: StringName = bed_state(cell)
	if state != &"planted":
		return state
	return &"mid" if day > int(placed[placed_at(cell)].planted) else &"sprout"


## Plant a bed. It costs nothing. An empty bed takes any crop; a growing one
## takes another crop than its own, and starts over. False otherwise.
func plant_bed(cell: Vector2i, crop: StringName = CARROT) -> bool:
	var state: StringName = bed_state(cell)
	if not CROPS.has(crop) or not (state == &"empty" or (state == &"planted" and bed_crop(cell) != crop)):
		return false
	var piece: Dictionary = placed[placed_at(cell)]
	piece.planted = day
	piece.crop = String(crop)
	check_list()
	return true


## Harvest a ready bed: carrots into the stock, anything else into the farm
## pocket. The bed plants itself again with the same crop. False, and the
## bed stays ready, if there is no room for what it gives.
func harvest_bed(cell: Vector2i) -> bool:
	if bed_state(cell) != &"ready":
		return false
	var crop: StringName = bed_crop(cell)
	if crop == CARROT:
		if carrots + BED_CARROTS > CARROTS_MAX:
			return false
		if carrots >= 0:
			carrots += BED_CARROTS
	else:
		if crop_count(crop) + CROP_YIELD[crop] > CROP_MAX:
			return false
		crops[crop] = crop_count(crop) + CROP_YIELD[crop]
	# The bag bounces: the harvest shows in its pocket.
	if crop != CARROT or carrots >= 0:
		Events.bag_changed.emit(true)
	placed[placed_at(cell)].planted = day
	return true


## How many of a crop wait in the farm pocket to be sold.
func crop_count(crop: StringName) -> int:
	return crops.get(crop, 0)


func _crops_to_save() -> Dictionary:
	var kept: Dictionary = {}
	for crop: StringName in crops:
		kept[String(crop)] = crops[crop]
	return kept


# --- The farm: coops, hens and eggs -----------------------------------------


## Mornings since the count to a coop's chicks started; -1 where no coop stands.
func coop_age(cell: Vector2i) -> int:
	var index: int = placed_at(cell)
	if index < 0 or placed[index].id != String(COOP):
		return -1
	return maxi(0, day - int(placed[index].get("brood", day)))


## The chicks at a coop: three from its second morning until they are grown.
func coop_chicks(cell: Vector2i) -> int:
	var age: int = coop_age(cell)
	return COOP_CHICKS if age >= CHICK_HATCH and age < CHICK_HATCH + CHICK_GROWS else 0


## The hens at a coop: two, and five once its chicks are grown.
func coop_hens(cell: Vector2i) -> int:
	var age: int = coop_age(cell)
	if age < 0:
		return 0
	return COOP_HENS + (COOP_CHICKS if age >= CHICK_HATCH + CHICK_GROWS else 0)


## The most eggs a coop holds: 6, and two a hen once there are five.
func coop_eggs_max(cell: Vector2i) -> int:
	return maxi(COOP_EGGS_MAX, coop_hens(cell) * 2)


## Eggs waiting in the coop on a cell; 0 where no coop stands. Each hen has
## laid one every morning since they were last counted, up to what it holds.
## A chick lays from the morning it is a hen.
func coop_eggs(cell: Vector2i) -> int:
	var index: int = placed_at(cell)
	if index < 0 or placed[index].id != String(COOP):
		return 0
	var piece: Dictionary = placed[index]
	var last: int = int(piece.get("laid", day))
	var mornings: int = maxi(0, day - last)
	var grown: int = int(piece.get("brood", day)) + CHICK_HATCH + CHICK_GROWS
	var with_five: int = clampi(day - maxi(last + 1, grown) + 1, 0, mornings)
	return mini(coop_eggs_max(cell), int(piece.get("eggs", 0)) + mornings * COOP_HENS + with_five * COOP_CHICKS)


## Take a coop's eggs into the bag. Returns how many went in: fewer than it
## held if the bag is full, and the rest wait in the coop.
func collect_eggs(cell: Vector2i) -> int:
	var waiting: int = coop_eggs(cell)
	var taken: int = 0
	while taken < waiting and can_carry(&"egg"):
		eggs += 1
		taken += 1
	if waiting > 0:
		var piece: Dictionary = placed[placed_at(cell)]
		piece.eggs = waiting - taken
		piece.laid = day
	if taken > 0:
		Events.bag_changed.emit(true)
	return taken


## Sell every egg in the bag to the shopkeeper. Returns how many were sold.
func sell_eggs() -> int:
	var sold: int = eggs
	if sold > 0:
		eggs = 0
		purse += sold * EGG_PRICE
		Events.bag_changed.emit(true)
	return sold


## How many farm goods there are to sell: eggs in the bag and the crops in
## the farm pocket. Carrots are not sold.
func goods_count() -> int:
	var count: int = eggs
	for crop: StringName in crops:
		count += crops[crop]
	return count


## The mushrooms the shopkeeper pays for all of them.
func goods_value() -> int:
	var value: int = eggs * EGG_PRICE
	for crop: StringName in crops:
		value += crops[crop] * CROP_PRICE[crop]
	return value


## Sell every egg and every crop to the shopkeeper. Returns the mushrooms paid.
func sell_goods() -> int:
	var paid: int = goods_value()
	if goods_count() > 0:
		eggs = 0
		crops.clear()
		purse += paid
		Events.bag_changed.emit(true)
	return paid


static func level_for(count: int) -> int:
	return 1 + count / POINTS_PER_LEVEL


## Her pool of health at `at_level` (PlayerHealth): HEALTH_BASE at level 1
## and HEALTH_PER_LEVEL more a level, whatever her class. Not saved.
static func health_for(at_level: int) -> int:
	return HEALTH_BASE + HEALTH_PER_LEVEL * (maxi(1, at_level) - 1)


func max_health() -> int:
	return health_for(level)


## Points from something other than an adoption: a visit turned away, or a
## debug build's button. A level reached is celebrated a moment later.
func add_points(more: int) -> void:
	points += more
	level = level_for(points)
	var reached: StringName = _mark_celebrated()
	if reached != &"":
		_send_reached.call_deferred(reached)


## Points still to go to the next level, counting `more` about to come.
func points_to_next(more: int = 0) -> int:
	return POINTS_PER_LEVEL - (points + more) % POINTS_PER_LEVEL


## '6 points to Level 4', for the Journey page.
func points_line() -> String:
	var to_go: int = points_to_next()
	return "%d point%s to Level %d" % [to_go, "" if to_go == 1 else "s", level + 1]


## '+1 point · 4 to Level 5', for an adoption's result from phase 2: it
## counts the home it shows, which is real once the card closes.
func result_line() -> String:
	var after: int = points + POINTS_ADOPTION
	var to_go: int = POINTS_PER_LEVEL - after % POINTS_PER_LEVEL
	if to_go == POINTS_PER_LEVEL:
		return "+%d point · Level %d!" % [POINTS_ADOPTION, level_for(after)]
	return "+%d point · %d to Level %d" % [POINTS_ADOPTION, to_go, level_for(after) + 1]


## How many of a class's powers `at_level` gives: the first with the class,
## one more at each of POWER_LEVELS, and never more than the class has.
func powers_held(of_class: StringName = learned_class, at_level: int = level) -> int:
	if not CLASS_POWERS.has(of_class):
		return 0
	var held: int = 1
	for needed: int in POWER_LEVELS:
		if at_level >= needed:
			held += 1
	return mini(held, (CLASS_POWERS[of_class] as Array).size())


## The level `power` comes at for the class it belongs to: 1 for a first
## power, then POWER_LEVELS. 0 for one no class has.
func power_level(power: StringName) -> int:
	for powers: Array in CLASS_POWERS.values():
		var i: int = powers.find(power)
		if i >= 0:
			return 1 if i == 0 else POWER_LEVELS[i - 1]
	return 0


func has_power(power: StringName) -> bool:
	return CLASS_POWERS.has(learned_class) and (CLASS_POWERS[learned_class] as Array).find(power) in range(0, powers_held())


## The powers of the class learned that came with a level, in order.
func level_powers() -> Array[StringName]:
	var out: Array[StringName] = []
	if CLASS_POWERS.has(learned_class):
		var powers: Array = CLASS_POWERS[learned_class]
		for i: int in range(1, powers_held()):
			out.append(powers[i])
	return out


## Those of them the elder has not shown yet.
func powers_to_show() -> Array[StringName]:
	return level_powers().filter(func(power: StringName) -> bool: return not powers_shown.has(power))


func mark_powers_shown(which: Array[StringName]) -> void:
	for power: StringName in which:
		if not powers_shown.has(power):
			powers_shown.append(power)


## The power of the class learned that came with a level above `from` and
## up to `to`: the last of them, or &"" for none.
func power_between(from: int, to: int) -> StringName:
	var found: StringName = &""
	if CLASS_POWERS.has(learned_class):
		var powers: Array = CLASS_POWERS[learned_class]
		for i: int in range(1, powers.size()):
			if POWER_LEVELS[i - 1] > from and POWER_LEVELS[i - 1] <= to:
				found = powers[i]
	return found


## 'Shock trap at Level 5': the next power the class learned has coming, or
## "" with no class or nothing more to come.
func next_power_line() -> String:
	if not CLASS_POWERS.has(learned_class):
		return ""
	var powers: Array = CLASS_POWERS[learned_class]
	var held: int = powers_held()
	if held >= powers.size():
		return ""
	return "%s at Level %d" % [POWER_NAMES[powers[held]], POWER_LEVELS[held - 1]]


## 1 until the first goal is met, 2 until the second, and so on.
static func phase_for(homes: int) -> int:
	var at: int = 1
	for goal: int in PHASE_GOALS:
		if homes >= goal:
			at += 1
	return at


## The goal the count is shown against, or 0 once every goal is behind it.
static func homes_goal(homes: int) -> int:
	for goal: int in PHASE_GOALS:
		if homes <= goal:
			return goal
	return 0


## "7 of 20 homes found", and past the last goal "23 homes found". `more` is
## for a home about to be found: the adoption result shows before it is real.
func homes_line(more: int = 0) -> String:
	var homes: int = homes_found + more
	var goal: int = homes_goal(homes)
	if goal > 0:
		return "%d of %d homes found" % [homes, goal]
	return "%d homes found" % homes


## The animals the player has kept as their own, oldest first.
func pals() -> Array[Dictionary]:
	return animals_with_status(&"pal")


func pal_spots_free() -> int:
	return maxi(0, PAL_SPOTS - pals().size())


## Tell a pal to come along on outings, or to stay home. Saved with it.
## False if it is not a pal or too many are coming along already.
func set_pal_along(animal_uid: String, along: bool) -> bool:
	if not animals.has(animal_uid) or animals[animal_uid].status != "pal":
		return false
	if along and not animals[animal_uid].get("pal_along", false) and pals_along() >= PALS_ALONG_MAX:
		return false
	animals[animal_uid].pal_along = along
	Events.pal_along_changed.emit(animal_uid)
	return true


func pals_along() -> int:
	var count: int = 0
	for pal: Dictionary in pals():
		if pal.get("pal_along", false):
			count += 1
	return count


## True if this pal was petted or given a treat today. It lasts until the
## next morning; nothing is lost when it lapses.
func pal_is_happy(record: Dictionary) -> bool:
	return record.get("status", "") == "pal" and int(record.get("pal_happy_day", 0)) == day


## Pet a pal: free, and as often as the player likes. True if this was the
## first pet or treat of the day, which is what makes it happy.
func pet_pal(animal_uid: String) -> bool:
	if not animals.has(animal_uid) or animals[animal_uid].status != "pal":
		return false
	return _cheer_pal(animals[animal_uid])


## A treat is one berry from the bag, and only for a pal that is not happy
## yet today, so a berry is never wasted.
func can_treat_pal(animal_uid: String) -> bool:
	return (
		berries > 0 and animals.has(animal_uid) and animals[animal_uid].status == "pal"
		and not pal_is_happy(animals[animal_uid])
	)


## Give a pal a berry. False, and no berry taken, if it cannot have one.
func treat_pal(animal_uid: String) -> bool:
	if not can_treat_pal(animal_uid):
		return false
	berries -= 1
	return _cheer_pal(animals[animal_uid])


func _cheer_pal(record: Dictionary) -> bool:
	if pal_is_happy(record):
		return false
	record.pal_happy_day = day
	Events.pal_cheered.emit(record.uid)
	return true


## Keep a healed, ready animal as a pal instead of finding it a home. It
## leaves care for good, so its bed is free again. False if it is not ready,
## is out in the wagon, or the pal space is full.
func keep_as_pal(animal_uid: String) -> bool:
	if not animals.has(animal_uid):
		return false
	var record: Dictionary = animals[animal_uid]
	if record.status != "ready" or travelling.has(animal_uid) or pal_spots_free() <= 0:
		return false
	var taken: Array[int] = []
	for pal: Dictionary in pals():
		taken.append(int(pal.get("pal_spot", -1)))
	var spot: int = 0
	while spot in taken:
		spot += 1
	record.status = "pal"
	record.pal_spot = spot
	record.pal_since_day = day
	record.erase("bed")
	# Its own family knows it through and through, as an adopter would.
	record.revealed = Matchmaking.AXES.duplicate()
	Events.pal_kept.emit(animal_uid)
	return true


## Testing only (the settings' button in a debug build): a healed animal of
## a kind picked at random, kept as a pal at once. False with no spot free.
func give_test_pal() -> bool:
	if pal_spots_free() <= 0:
		return false
	var uid: String = add_rescued(species_by_id(SPECIES_IDS[_rng.randi_range(0, SPECIES_IDS.size() - 1)]))
	animals[uid].needs_today = []
	animals[uid].status = "ready"
	return keep_as_pal(uid)


## Give a visual the look of one particular animal.
func dress(visual: Node, record: Dictionary) -> void:
	if record.has("coat") and visual.has_method(&"set_coat"):
		visual.call(&"set_coat", Color(String(record.coat)))


func animals_in_care() -> int:
	return animals_with_status(&"healing").size() + animals_with_status(&"ready").size()


## Room left at the sanctuary for newcomers.
func room_left() -> int:
	return maxi(0, bed_count() + waiting_capacity - animals_in_care())


## Whether the player may set off: "ok", or "full" (no room for another
## animal). There is no limit on trips in a day.
func can_explore() -> StringName:
	return &"ok" if room_left() > 0 else &"full"


## Records with a status (wild, healing, ready, adopted, pal), oldest first.
func animals_with_status(status: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for uid: String in animals:
		if animals[uid].status == String(status):
			result.append(animals[uid])
	return result


## Species are looked up by id, never by file path, so saves survive renames
## as long as the file is named after the id.
func species_by_id(species_id: String) -> SpeciesData:
	return load("res://data/species/%s.tres" % species_id) as SpeciesData
