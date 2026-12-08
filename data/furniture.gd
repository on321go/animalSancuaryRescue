class_name Furniture
extends RefCounted
## The furniture of the player's home: what it starts with and what the shop
## in Morgan Town sells. Each piece has a place it first stands in; the
## player can move it (GameState.home_layout). Content only.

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
	# More, added with the second room. What is bought waits to be placed, so
	# these have no first place.
	{"id": &"stool", "name": "Stool", "piece": &"stool", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"vase", "name": "Vase of flowers", "piece": &"vase", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"side_chair", "name": "Side chair", "piece": &"side_chair", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"plant_bowl", "name": "Blue fern", "piece": &"plant_bowl", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"tall_plant", "name": "Tall plant", "piece": &"tall_plant", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"chest", "name": "Chest", "piece": &"chest", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"cloth_table", "name": "Tea table", "piece": &"cloth_table", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"bench", "name": "Bench", "piece": &"bench", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"oval_table", "name": "Oval table", "piece": &"oval_table", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"dish_shelf", "name": "Dish shelf", "piece": &"dish_shelf", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"rug_square", "name": "Square blue rug", "piece": &"rug_square", "lies": Lies.FLOOR, "fills": Vector2i(1, 1)},
	{"id": &"long_table", "name": "Long table", "piece": &"long_table", "lies": Lies.STANDING, "fills": Vector2i(1, 2)},
	{"id": &"red_bed", "name": "Guest bed", "piece": &"red_bed", "lies": Lies.STANDING, "fills": Vector2i(1, 2)},
	{"id": &"big_bed", "name": "Big bed", "piece": &"big_bed", "lies": Lies.STANDING, "fills": Vector2i(2, 2)},
	{"id": &"fireplace", "name": "Fireplace", "piece": &"fireplace", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	# Joey's home furniture (8 Dec 2026), from his pictures in art_assets/home.
	# Any of it may stand in the town home, the room at the sanctuary or the barn.
	{"id": &"washstand", "name": "Washstand", "piece": &"washstand", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"toilet", "name": "Toilet", "piece": &"toilet", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"bathtub", "name": "Bathtub", "piece": &"bathtub", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"fridge", "name": "Fridge", "piece": &"fridge", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"stove", "name": "Stove", "piece": &"stove", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"lamp_table", "name": "Lamp table", "piece": &"lamp_table", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"floor_lamp", "name": "Floor lamp", "piece": &"floor_lamp", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"painting", "name": "Painting", "piece": &"painting", "lies": Lies.WALL, "fills": Vector2i(1, 1), "nudge": Vector2(0, -74)},
	{"id": &"book_ledge", "name": "Book ledge", "piece": &"book_ledge", "lies": Lies.WALL, "fills": Vector2i(1, 1), "nudge": Vector2(0, -78)},
	{"id": &"hanging_basket", "name": "Hanging basket", "piece": &"hanging_basket", "lies": Lies.WALL, "fills": Vector2i(1, 1), "nudge": Vector2(0, -70)},
	{"id": &"farm_chair", "name": "Farmhouse chair", "piece": &"farm_chair", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"cosy_armchair", "name": "Cosy armchair", "piece": &"cosy_armchair", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"loveseat", "name": "Loveseat", "piece": &"loveseat", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"green_sofa", "name": "Green sofa", "piece": &"green_sofa", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"dinner_table", "name": "Dinner table", "piece": &"dinner_table", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"coffee_table", "name": "Coffee table", "piece": &"coffee_table", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"tall_bookcase", "name": "Tall bookcase", "piece": &"tall_bookcase", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"sun_dresser", "name": "Sunflower dresser", "piece": &"sun_dresser", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"pink_flowers", "name": "Pink flowers", "piece": &"pink_flowers", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"broad_plant", "name": "Broad-leaf plant", "piece": &"broad_plant", "lies": Lies.STANDING, "fills": Vector2i(1, 1)},
	{"id": &"quilt_bed", "name": "Quilt bed", "piece": &"quilt_bed", "lies": Lies.STANDING, "fills": Vector2i(2, 1)},
	{"id": &"rug_oval", "name": "Oval rug", "piece": &"rug_oval", "lies": Lies.FLOOR, "fills": Vector2i(1, 1)},
	{"id": &"rug_green", "name": "Green rug", "piece": &"rug_green", "lies": Lies.FLOOR, "fills": Vector2i(1, 1)},
]

## What the home has from the start. The bed is slept in wherever it stands.
const STARTER: Array[Dictionary] = [
	{"id": &"bookshelf", "name": "Bookshelf", "piece": &"bookshelf", "lies": Lies.STANDING, "cell": Vector2i(1, 0), "fills": Vector2i(1, 1)},
	{"id": &"cupboard", "name": "Cupboard", "piece": &"cupboard", "lies": Lies.STANDING, "cell": Vector2i(3, 0), "fills": Vector2i(1, 1)},
	{"id": &"drawers", "name": "Drawers", "piece": &"drawers", "lies": Lies.STANDING, "cell": Vector2i(9, 0), "fills": Vector2i(1, 1)},
	{"id": &"bed", "name": "Bed", "piece": &"bed", "lies": Lies.STANDING, "cell": Vector2i(10, 1), "fills": Vector2i(1, 2)},
	{"id": &"table_set", "name": "Table and chairs", "piece": &"table_set", "lies": Lies.STANDING, "cell": Vector2i(3, 4), "fills": Vector2i(3, 2)},
	{"id": &"armchair", "name": "Armchair", "piece": &"armchair", "lies": Lies.STANDING, "cell": Vector2i(9, 4), "fills": Vector2i(1, 1)},
	{"id": &"plant_a", "name": "House plant", "piece": &"house_plant", "lies": Lies.STANDING, "cell": Vector2i(0, 5), "fills": Vector2i(1, 1)},
	{"id": &"plant_b", "name": "House plant", "piece": &"house_plant", "lies": Lies.STANDING, "cell": Vector2i(11, 5), "fills": Vector2i(1, 1)},
	{"id": &"rug", "name": "Red rug", "piece": &"rug", "lies": Lies.FLOOR, "cell": Vector2i(7, 4), "fills": Vector2i(1, 1), "nudge": Vector2(0, 13)},
]

## What the room at the sanctuary has from the start: `room` is where each
## first stands (HomeRoom.SANCTUARY). They are the home's bed, rug and house
## plant under ids of their own.
const SANCTUARY: Array[Dictionary] = [
	{"id": &"bed_s", "name": "Bed", "piece": &"bed", "lies": Lies.STANDING, "cell": Vector2i(10, 1), "fills": Vector2i(1, 2), "room": 4},
	{"id": &"plant_s", "name": "House plant", "piece": &"house_plant", "lies": Lies.STANDING, "cell": Vector2i(0, 0), "fills": Vector2i(1, 1), "room": 4},
	{"id": &"rug_s", "name": "Red rug", "piece": &"rug", "lies": Lies.FLOOR, "cell": Vector2i(7, 4), "fills": Vector2i(1, 1), "nudge": Vector2(0, 13), "room": 4},
]
## What the barn at the sanctuary has from the start (`room` 5,
## HomeRoom.BARN): the farm pack's shelf, bench and produce, and Joey's barn
## pieces. They are furniture like the rest: moved, turned, put away, and
## stood in any room. The shop sells more of each (8 Dec 2026).
const BARN: Array[Dictionary] = [
	{"id": &"barn_shelf", "name": "Barn shelf", "piece": &"barn_shelf", "lies": Lies.STANDING, "cell": Vector2i(1, 0), "fills": Vector2i(2, 1), "room": 5},
	{"id": &"barn_carrots", "name": "Crate of carrots", "piece": &"barn_carrots", "lies": Lies.STANDING, "cell": Vector2i(3, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_crate_big", "name": "Barrel", "piece": &"barn_crate_big", "lies": Lies.STANDING, "cell": Vector2i(4, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_crate", "name": "Crate", "piece": &"barn_crate", "lies": Lies.STANDING, "cell": Vector2i(5, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_sack", "name": "Grain sack", "piece": &"barn_sack", "lies": Lies.STANDING, "cell": Vector2i(11, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_sack_small", "name": "Small grain sack", "piece": &"barn_sack_small", "lies": Lies.STANDING, "cell": Vector2i(11, 1), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_apples", "name": "Apple box", "piece": &"barn_apples", "lies": Lies.STANDING, "cell": Vector2i(0, 5), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_crate_small", "name": "Apple crate", "piece": &"barn_crate_small", "lies": Lies.STANDING, "cell": Vector2i(1, 5), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_pumpkin", "name": "Pumpkin", "piece": &"barn_pumpkin", "lies": Lies.STANDING, "cell": Vector2i(0, 4), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_bench", "name": "Barn bench", "piece": &"barn_bench", "lies": Lies.STANDING, "cell": Vector2i(10, 5), "fills": Vector2i(2, 1), "room": 5},
	# Joey's barn pieces (8 Dec 2026): the back wall, the west side by its door,
	# the front, and the feed corner and hay on the east side.
	{"id": &"barn_churn", "name": "Milk churn", "piece": &"barn_churn", "lies": Lies.STANDING, "cell": Vector2i(0, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_seed_sack", "name": "Seed sack", "piece": &"barn_seed_sack", "lies": Lies.STANDING, "cell": Vector2i(6, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_feed_tub", "name": "Feed tub", "piece": &"barn_feed_tub", "lies": Lies.STANDING, "cell": Vector2i(8, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_hay_rack", "name": "Hay rack", "piece": &"barn_hay_rack", "lies": Lies.STANDING, "cell": Vector2i(9, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_water_tub", "name": "Water tub", "piece": &"barn_water_tub", "lies": Lies.STANDING, "cell": Vector2i(10, 0), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_broom", "name": "Broom", "piece": &"barn_broom", "lies": Lies.STANDING, "cell": Vector2i(0, 1), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_watering_can", "name": "Watering can", "piece": &"barn_watering_can", "lies": Lies.STANDING, "cell": Vector2i(1, 1), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_bucket", "name": "Bucket", "piece": &"barn_bucket", "lies": Lies.STANDING, "cell": Vector2i(0, 3), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_sunflower", "name": "Sunflower", "piece": &"barn_sunflower", "lies": Lies.STANDING, "cell": Vector2i(1, 3), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_stool", "name": "Milking stool", "piece": &"barn_stool", "lies": Lies.STANDING, "cell": Vector2i(1, 4), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_workbench", "name": "Workbench", "piece": &"barn_workbench", "lies": Lies.STANDING, "cell": Vector2i(2, 5), "fills": Vector2i(2, 1), "room": 5},
	{"id": &"barn_toolbox", "name": "Toolbox", "piece": &"barn_toolbox", "lies": Lies.STANDING, "cell": Vector2i(4, 5), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_ladder", "name": "Stepladder", "piece": &"barn_ladder", "lies": Lies.STANDING, "cell": Vector2i(5, 5), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_wheelbarrow", "name": "Wheelbarrow", "piece": &"barn_wheelbarrow", "lies": Lies.STANDING, "cell": Vector2i(6, 5), "fills": Vector2i(2, 1), "room": 5},
	{"id": &"barn_logs", "name": "Logs", "piece": &"barn_logs", "lies": Lies.STANDING, "cell": Vector2i(8, 5), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_chest", "name": "Barn chest", "piece": &"barn_chest", "lies": Lies.STANDING, "cell": Vector2i(9, 5), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_trough", "name": "Trough", "piece": &"barn_trough", "lies": Lies.STANDING, "cell": Vector2i(10, 1), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_fence", "name": "Fence rail", "piece": &"barn_fence", "lies": Lies.STANDING, "cell": Vector2i(10, 2), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_saddle", "name": "Saddle", "piece": &"barn_saddle", "lies": Lies.STANDING, "cell": Vector2i(11, 2), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_boots", "name": "Boots", "piece": &"barn_boots", "lies": Lies.STANDING, "cell": Vector2i(10, 3), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_hay", "name": "Loose hay", "piece": &"barn_hay", "lies": Lies.STANDING, "cell": Vector2i(11, 3), "fills": Vector2i(1, 1), "room": 5},
	{"id": &"barn_hay_bales", "name": "Hay bales", "piece": &"barn_hay_bales", "lies": Lies.STANDING, "cell": Vector2i(10, 4), "fills": Vector2i(2, 1), "room": 5},
	# What hangs on the back wall. `nudge` lifts each to its own height: a cell
	# and how far its foot is above the floor. `first` is how far from its
	# column's middle it hangs until it is first moved.
	{"id": &"barn_wheel", "name": "Cart wheel", "piece": &"barn_wheel", "lies": Lies.WALL, "cell": Vector2i(0, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -78), "room": 5},
	{"id": &"barn_horseshoe", "name": "Horseshoe", "piece": &"barn_horseshoe", "lies": Lies.WALL, "cell": Vector2i(1, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -140), "first": Vector2(32, 0), "room": 5},
	{"id": &"barn_rope", "name": "Rope", "piece": &"barn_rope", "lies": Lies.WALL, "cell": Vector2i(3, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -80), "room": 5},
	{"id": &"barn_shovel", "name": "Shovel", "piece": &"barn_shovel", "lies": Lies.WALL, "cell": Vector2i(4, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -78), "room": 5},
	{"id": &"barn_rake", "name": "Rake", "piece": &"barn_rake", "lies": Lies.WALL, "cell": Vector2i(5, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -78), "room": 5},
	{"id": &"barn_pitchfork", "name": "Pitchfork", "piece": &"barn_pitchfork", "lies": Lies.WALL, "cell": Vector2i(6, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -78), "room": 5},
	{"id": &"barn_lantern", "name": "Barn lantern", "piece": &"barn_lantern", "lies": Lies.WALL, "cell": Vector2i(8, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -88), "first": Vector2(9.6, 0), "room": 5},
	{"id": &"barn_hay_net", "name": "Hay net", "piece": &"barn_hay_net", "lies": Lies.WALL, "cell": Vector2i(10, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -84), "room": 5},
	{"id": &"barn_bridle", "name": "Bridle", "piece": &"barn_bridle", "lies": Lies.WALL, "cell": Vector2i(11, 0), "fills": Vector2i(1, 1), "nudge": Vector2(0, -86), "room": 5},
]
## The piece each of those is one of.
const SAME_AS: Dictionary[StringName, StringName] = {&"plant_b": &"plant_a", &"bed_s": &"bed", &"plant_s": &"plant_a", &"rug_s": &"rug"}

## The kinds furniture is sorted into where it waits to be placed, in the
## order shown, each with the piece whose picture stands for it; and the
## kind of every piece.
const KINDS: Array[StringName] = [&"seats", &"tables", &"storage", &"plants", &"beds", &"rugs", &"bathroom", &"kitchen", &"lamps", &"wall", &"barn"]
const KIND_PICTURE: Dictionary[StringName, StringName] = {
	&"seats": &"chair", &"tables": &"cloth_table", &"storage": &"bookshelf", &"plants": &"leaf_plant",
	&"beds": &"red_bed", &"rugs": &"rug", &"bathroom": &"bathtub", &"kitchen": &"stove",
	&"lamps": &"floor_lamp", &"wall": &"painting", &"barn": &"barn_hay_bales",
}
const KIND_OF: Dictionary[StringName, StringName] = {
	&"armchair": &"seats", &"chair": &"seats", &"sofa": &"seats", &"stool": &"seats", &"side_chair": &"seats", &"bench": &"seats",
	&"farm_chair": &"seats", &"cosy_armchair": &"seats", &"loveseat": &"seats", &"green_sofa": &"seats",
	&"table_set": &"tables", &"cloth_table": &"tables", &"oval_table": &"tables", &"long_table": &"tables", &"nightstand": &"tables",
	&"dinner_table": &"tables", &"coffee_table": &"tables",
	&"bookshelf": &"storage", &"cupboard": &"storage", &"drawers": &"storage", &"low_shelf": &"storage",
	&"chest": &"storage", &"tall_bookcase": &"storage", &"sun_dresser": &"storage",
	&"plant_a": &"plants", &"plant_b": &"plants", &"flower_pot": &"plants", &"leaf_plant": &"plants",
	&"vase": &"plants", &"plant_bowl": &"plants", &"tall_plant": &"plants", &"pink_flowers": &"plants", &"broad_plant": &"plants",
	&"bed": &"beds", &"red_bed": &"beds", &"big_bed": &"beds", &"quilt_bed": &"beds",
	&"rug": &"rugs", &"runner": &"rugs", &"rug_blue": &"rugs", &"rug_square": &"rugs", &"rug_oval": &"rugs", &"rug_green": &"rugs",
	&"washstand": &"bathroom", &"toilet": &"bathroom", &"bathtub": &"bathroom",
	&"fridge": &"kitchen", &"stove": &"kitchen", &"pantry": &"kitchen", &"dish_shelf": &"kitchen",
	&"lamp_table": &"lamps", &"floor_lamp": &"lamps", &"fireplace": &"lamps",
	&"painting": &"wall", &"book_ledge": &"wall", &"hanging_basket": &"wall", &"herbs": &"wall",
}

## What each costs in mushrooms, by town: mushrooms are not worth the same
## everywhere. Only Morgan Town has a shop so far.
const PRICES: Dictionary[StringName, Dictionary] = {
	&"morgan_town": {
		&"flower_pot": 2, &"leaf_plant": 3, &"herbs": 3, &"chair": 4, &"nightstand": 5,
		&"runner": 5, &"low_shelf": 8, &"pantry": 10, &"sofa": 12, &"rug_blue": 12,
		&"stool": 2, &"vase": 2, &"side_chair": 4, &"plant_bowl": 4, &"tall_plant": 5, &"chest": 6,
		&"cloth_table": 7, &"bench": 7, &"oval_table": 8, &"dish_shelf": 9, &"rug_square": 10,
		&"long_table": 10, &"red_bed": 12, &"big_bed": 15, &"fireplace": 15,
		# What the home starts with, for more of the same. Both of its house
		# plants are the one piece, sold as plant_a.
		&"plant_a": 3, &"armchair": 6, &"drawers": 6, &"bookshelf": 8, &"cupboard": 8,
		&"bed": 10, &"rug": 10, &"table_set": 12,
		# Joey's home furniture.
		&"pink_flowers": 2, &"broad_plant": 3, &"hanging_basket": 3, &"farm_chair": 4, &"painting": 5,
		&"toilet": 6, &"lamp_table": 6, &"floor_lamp": 6, &"book_ledge": 6, &"coffee_table": 7,
		&"cosy_armchair": 8, &"rug_oval": 8, &"tall_bookcase": 9, &"sun_dresser": 9, &"loveseat": 10,
		&"stove": 10, &"rug_green": 10, &"washstand": 12, &"bathtub": 12, &"fridge": 12,
		&"dinner_table": 12, &"green_sofa": 13, &"quilt_bed": 14,
		# The barn's pieces, for more of the same.
		&"barn_pumpkin": 2, &"barn_sack_small": 2, &"barn_bucket": 2, &"barn_broom": 2, &"barn_boots": 2,
		&"barn_hay": 2, &"barn_logs": 2, &"barn_horseshoe": 2, &"barn_rope": 2,
		&"barn_crate": 3, &"barn_crate_small": 3, &"barn_apples": 3, &"barn_carrots": 3, &"barn_sack": 3,
		&"barn_seed_sack": 3, &"barn_watering_can": 3, &"barn_sunflower": 3, &"barn_stool": 3,
		&"barn_feed_tub": 3, &"barn_fence": 3, &"barn_shovel": 3, &"barn_rake": 3, &"barn_pitchfork": 3,
		&"barn_hay_net": 3,
		&"barn_crate_big": 4, &"barn_churn": 4, &"barn_water_tub": 4, &"barn_toolbox": 4,
		&"barn_lantern": 4, &"barn_bridle": 4,
		&"barn_ladder": 5, &"barn_hay_rack": 5, &"barn_wheel": 5,
		&"barn_chest": 6, &"barn_trough": 6, &"barn_saddle": 6, &"barn_hay_bales": 6,
		&"barn_bench": 7, &"barn_shelf": 8, &"barn_wheelbarrow": 8, &"barn_workbench": 10,
		# Rooms added to the home, bought at their doors there. The home
		# itself (GameState.HOME_PRICE, 30) is the dearest thing there is.
		&"room_2": 15, &"room_3": 15, &"room_4": 15,
	},
}


## The most of any one piece a player may own, counting what the home
## started with.
const LIMIT: int = 20
## The beds: any of them can be slept in.
const BEDS: Array[StringName] = [&"bed", &"red_bed", &"big_bed", &"quilt_bed"]
## The pieces that look lit after dark, and where from each one's foot its
## light is and how far it shows, in pixels. They add no light of their own:
## the room's one lamp lights the room.
const LIT: Dictionary[StringName, Array] = {
	&"lamp_table": [Vector2(0, -57), 46.0], &"floor_lamp": [Vector2(-2, -69), 52.0], &"fireplace": [Vector2(0, -46), 58.0],
}


## A second copy of a piece and those after it are told apart by a number
## after the id: chair, chair#2, chair#3. This is the id without it.
static func base(id: StringName) -> StringName:
	var text: String = String(id)
	var at: int = text.find("#")
	return id if at < 0 else StringName(text.substr(0, at))


## The piece a copy is one of, as the shop sells and counts it: its id
## without the number, and the home's two house plants are one piece.
static func sold_as(id: StringName) -> StringName:
	var piece: StringName = base(id)
	return SAME_AS.get(piece, piece)


static func is_bed(id: StringName) -> bool:
	return BEDS.has(sold_as(id))


## The kind a piece is sorted into where it waits to be placed.
static func kind_of(id: StringName) -> StringName:
	if String(base(id)).begins_with("barn_"):
		return &"barn"   # the barn's pieces, the hanging ones too
	return KIND_OF.get(base(id), KIND_OF.get(sold_as(id), &""))


## What the shop shows, in order: its own goods, then the pieces the home
## starts with (the house plant once), then the barn's; or those of one kind.
static func on_sale(kind: StringName = &"") -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry: Dictionary in ITEMS + STARTER + BARN:
		if sold_as(entry.id) == entry.id and (kind == &"" or kind_of(entry.id) == kind):
			entries.append(entry)
	return entries


static func item(id: StringName) -> Dictionary:
	var piece: StringName = base(id)
	for entry: Dictionary in STARTER + SANCTUARY + BARN + ITEMS:
		if entry.id == piece:
			return entry
	return {}


## The cells a standing piece fills with its foot on `cell`: rightwards and
## upwards from there. Rugs and wall pieces fill none.
static func cells_of(id: StringName, cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var entry: Dictionary = item(id)
	if entry.is_empty() or entry.lies != Lies.STANDING:
		return cells
	for dy: int in entry.fills.y:
		for dx: int in entry.fills.x:
			cells.append(cell + Vector2i(dx, -dy))
	return cells


## The price in a town's shop; -1 if that shop does not sell it.
static func price(id: StringName, town: StringName = &"morgan_town") -> int:
	return (PRICES.get(town, {}) as Dictionary).get(id, -1)
