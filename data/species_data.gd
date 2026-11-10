class_name SpeciesData
extends Resource
## One kind of animal. Content only; no behaviour.

enum Size { SMALL, MEDIUM, LARGE }
enum Temperament { SHY, CALM, PLAYFUL }
enum EarShape { NONE, LONG, POINTY }

@export var id: StringName
@export var display_name: String
@export var size: Size = Size.SMALL
@export var temperament: Temperament = Temperament.SHY
@export_range(2, 4) var care_days: int = 2
@export var favourite_treat: StringName
@export var biomes: Array[StringName] = []
## Scene that draws this animal. Must implement set_species(), set_healing() and play().
@export var visual_scene: PackedScene

@export_group("Placeholder look")
@export var body_color: Color = Color("e9cba6")
@export var ear_shape: EarShape = EarShape.NONE
