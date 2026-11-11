class_name AdopterData
extends Resource
## Someone in town who gives animals a home. Content only; no behaviour.

@export var id: StringName
@export var display_name: String
## Largest animal they have room for. Not used until bigger species exist.
@export var max_size: SpeciesData.Size = SpeciesData.Size.LARGE
## What they might wish for, as "axis:value": "species:bunny",
## "energy:calm", "social:cuddly".
@export var wish_pool: Array[String] = []

@export_group("Placeholder look")
@export var body_color: Color = Color("6f8fc9")
@export var house_color: Color = Color("f3d9a4")
@export var roof_color: Color = Color("e8674f")
