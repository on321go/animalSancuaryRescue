class_name BuildableData
extends Resource
## One kind of thing that can be built at the sanctuary. Content only.

@export var id: StringName
@export var display_name: String
## &"decoration", &"pen", &"comfort" or &"station". &"wagon" is not placed at
## all: it is built straight onto the wagon (the carts).
@export var category: StringName = &"decoration"
@export var footprint: Vector2i = Vector2i.ONE
## What the plan costs in the shop, once. 0 = needs no plan.
@export var cost_tokens: int = 0
## What each one costs to build: item -> how many, taken from the shed.
@export var cost_materials: Dictionary = {}
## What it does beyond looking nice, if anything.
@export var effect: StringName = &""
## True if it stands in the way of walking.
@export var blocks: bool = false
## True if it lies on the ground even though it blocks, like a pond: it is
## then drawn under everyone, not sorted among them.
@export var flat: bool = false
