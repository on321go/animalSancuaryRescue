class_name SpeciesData
extends Resource
## One kind of animal. Content only; no behaviour.

enum Size { SMALL, MEDIUM, LARGE }
enum Temperament { SHY, CALM, PLAYFUL }
enum EarShape { NONE, LONG, POINTY }
enum TailShape { PUFF, LONG, TUFT }
enum Footprint { PAW, LONG_FOOT, WEBBED }

@export var id: StringName
@export var display_name: String
@export var size: Size = Size.SMALL
@export var temperament: Temperament = Temperament.SHY
@export_range(2, 4) var care_days: int = 2
## How many times it dashes to another bush when first found, before it
## will stand its ground and let the player try to befriend it.
@export_range(0, 3) var skittishness: int = 1
@export var favourite_treat: StringName
@export var biomes: Array[StringName] = []
## The kind of place it hides in: &"water", &"woods", &"flowers", or empty
## for anywhere.
@export var habitat: StringName = &""
## True for an animal that is only out at night.
@export var nocturnal: bool = false
## The kind of print it leaves on the ground.
@export var footprint: Footprint = Footprint.PAW
## Scene that draws this animal. Must implement set_species(), set_healing() and play().
@export var visual_scene: PackedScene
## Drawn size relative to the visual scene's own size. Touch area is unaffected.
@export_range(0.3, 2.0, 0.05) var visual_scale: float = 1.0

@export_group("Placeholder look")
@export var body_color: Color = Color("e9cba6")
## Coats an individual can have. One is picked for each animal when it is
## found and stays with it for life. Empty means every one is body_color.
@export var coat_colors: Array[Color] = []
@export var ear_shape: EarShape = EarShape.NONE
@export var tail_shape: TailShape = TailShape.PUFF
## A beak instead of a nose.
@export var beak: bool = false
## Quills along its back.
@export var spiky: bool = false
## Large round eyes, like an owl's.
@export var big_eyes: bool = false
## Drawn from straight edges, not round shapes: a faceted body, a wedge of
## a head, sharp ears and slanted eyes. Night animals are.
@export var angular: bool = false
## A white tip to the tail and a white bib, like a fox's.
@export var white_tips: bool = false


## A coat for a new individual.
func random_coat() -> Color:
	return body_color if coat_colors.is_empty() else coat_colors.pick_random()
