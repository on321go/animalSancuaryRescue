class_name Furniture
extends RefCounted
## What the shop in Morgan Town sells for the player's home. Each piece has
## its place in the room: buying it stands it there. Content only.

enum Lies { STANDING, FLOOR, WALL }

## In the order the shop shows them. `piece` is its picture in the sheet;
## `cell` is where its foot stands, in cells from the room's top left corner,
## and `fills` how many cells it takes from there (rightwards, upwards);
## `nudge` moves the picture, in pixels. FLOOR lies under everyone's feet and
## WALL hangs on the back wall: neither is in the way.
const ITEMS: Array[Dictionary] = [
	{"id": &"flower_pot", "name": "Flower pot", "piece": &"flower_pot", "lies": Lies.STANDING, "cell": Vector2i(9, 5), "fills": Vector2i(1, 1)},
	{"id": &"leaf_plant", "name": "Leafy plant", "piece": &"leaf_plant", "lies": Lies.STANDING, "cell": Vector2i(8, 0), "fills": Vector2i(1, 1)},
	{"id": &"herbs", "name": "Hanging herbs", "piece": &"herbs", "lies": Lies.WALL, "cell": Vector2i(8, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -98)},
	{"id": &"chair", "name": "Chair", "piece": &"chair", "lies": Lies.STANDING, "cell": Vector2i(0, 2), "fills": Vector2i(1, 1)},
	{"id": &"nightstand", "name": "Bedside table", "piece": &"nightstand", "lies": Lies.STANDING, "cell": Vector2i(11, 0), "fills": Vector2i(1, 1)},
	{"id": &"runner", "name": "Door mat", "piece": &"runner", "lies": Lies.FLOOR, "cell": Vector2i(7, 1), "fills": Vector2i(1, 1), "nudge": Vector2(0, -26)},
	{"id": &"low_shelf", "name": "Shelf", "piece": &"low_shelf", "lies": Lies.STANDING, "cell": Vector2i(1, 3), "fills": Vector2i(2, 1)},
	{"id": &"pantry", "name": "Pantry", "piece": &"pantry", "lies": Lies.STANDING, "cell": Vector2i(4, 0), "fills": Vector2i(2, 1), "nudge": Vector2(10, 0)},
	{"id": &"sofa", "name": "Corner sofa", "piece": &"sofa", "lies": Lies.STANDING, "cell": Vector2i(7, 5), "fills": Vector2i(2, 1)},
	{"id": &"rug_blue", "name": "Big blue rug", "piece": &"rug_blue", "lies": Lies.FLOOR, "cell": Vector2i(4, 5), "fills": Vector2i(1, 1), "nudge": Vector2(0, -12)},
]

## What each costs in mushrooms, by town: mushrooms are not worth the same
## everywhere. Only Morgan Town has a shop so far.
const PRICES: Dictionary[StringName, Dictionary] = {
	&"morgan_town": {
		&"flower_pot": 5, &"leaf_plant": 6, &"herbs": 6, &"chair": 8, &"nightstand": 10,
		&"runner": 10, &"low_shelf": 15, &"pantry": 20, &"sofa": 25, &"rug_blue": 25,
	},
}


static func item(id: StringName) -> Dictionary:
	for entry: Dictionary in ITEMS:
		if entry.id == id:
			return entry
	return {}


## The price in a town's shop; -1 if that shop does not sell it.
static func price(id: StringName, town: StringName = &"morgan_town") -> int:
	return (PRICES.get(town, {}) as Dictionary).get(id, -1)
