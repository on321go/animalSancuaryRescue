class_name AnimalNames
extends RefCounted
## Names for rescued animals. Every animal gets one when it is found, and the
## player can swap it for another on the animal card. No typing.

const NAMES: Array[String] = [
	"Biscuit", "Pickle", "Mochi", "Clover", "Pebble", "Noodle", "Peanut", "Maple",
	"Button", "Waffle", "Poppy", "Sprout", "Muffin", "Hazel", "Pumpkin", "Daisy",
	"Cocoa", "Fern", "Bubbles", "Toffee", "Willow", "Dumpling", "Honey", "Acorn",
	"Marble", "Peaches", "Truffle", "Juniper", "Snickers", "Olive", "Ginger", "Pip",
	"Sunny", "Bean", "Tulip", "Scout", "Nugget", "Luna", "Fig", "Twiggy",
]


## A name at random, never the one given in `avoid`.
static func pick(rng: RandomNumberGenerator, avoid: String = "") -> String:
	var choice: String = NAMES[rng.randi_range(0, NAMES.size() - 1)]
	while choice == avoid:
		choice = NAMES[rng.randi_range(0, NAMES.size() - 1)]
	return choice
