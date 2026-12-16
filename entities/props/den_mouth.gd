class_name DenMouth
extends Interactable
## The way into a den's boss room, at its mouth, and the way out, in the
## room's back wall (Design Bible: 'The dens' boss rooms'). The mouth lights
## up when she is near and on foot once the three undead outside are down
## (DenAnimal.opened), and a tap takes her in. Before that a tap says what
## bars the way; a den that is not troubled is quiet and is not gone into.
## The boss room has a way out of its own ('far'), which is there only once
## the den is no longer troubled and leads straight outside.

enum Kind { IN, OUT }

## How close she has to be for it to light up, in pixels.
const NEAR: float = 190.0
## The opening, from this spot: each den's mouth, and the way out.
const BOXES: Dictionary[StringName, Rect2] = {&"bear": Rect2(-30, -140, 80, 110), &"wolf": Rect2(-30, -70, 60, 52)}
const OUT_BOX: Rect2 = Rect2(-32, -88, 64, 88)

var kind: Kind = Kind.IN
var which: StringName = &"bear"
var island: Island
## Its den's animal, which knows whether the way is open.
var keeper: DenAnimal
## The way out of the boss room: only once the den is clear.
var far: bool = false

var _time: float = 0.0
var _near: float = 0.0


static func make(what: Kind, where: Island, den: StringName) -> DenMouth:
	var spot: DenMouth = DenMouth.new()
	spot.kind = what
	spot.island = where
	spot.which = den
	spot.pick_offset = spot.box().get_center()
	spot.pick_radius = 64.0
	return spot


func box() -> Rect2:
	return OUT_BOX if kind == Kind.OUT else BOXES[which]


## Whether the way in is open: troubled, and the three outside down.
func open() -> bool:
	return GameState.den_troubled(which) and is_instance_valid(keeper) and keeper.opened


## Whether it is lit up because she is near enough to go through.
func lit() -> bool:
	return _near > 0.5


func _process(delta: float) -> void:
	_time += delta
	var wanted: float = 0.0
	var player: Player = island.player if is_instance_valid(island) else null
	if player != null and not player.is_driving() and player.position.distance_to(position) <= NEAR:
		if kind == Kind.OUT:
			wanted = 1.0 if island.in_den(which) and usable() else 0.0
		elif not island.under_roof() and open():
			wanted = 1.0
	_near = move_toward(_near, wanted, delta * 5.0)
	queue_redraw()


## Whether a way out can be gone through: the boss room's only once the den
## is no longer troubled.
func usable() -> bool:
	return kind == Kind.IN or not far or not GameState.den_troubled(which)


func _on_interact(by: Player) -> void:
	if not usable():
		return
	by.reach(position, 0.4)
	if kind == Kind.OUT:
		island.leave_den()
	elif by.is_driving() or island.under_roof():
		return
	elif not GameState.den_troubled(which):
		if GameState.phase >= 2 and GameState.dens_found.has(which):
			Events.journey_noted.emit("The %s is quiet" % GameState.DEN_NAMES[which])
	elif not open():
		Events.journey_noted.emit("!The undead bar the way in")
	else:
		island.enter_den(which)


func _draw() -> void:
	super._draw()
	if _near <= 0.0:
		return
	# A soft light round the opening, beating slowly, and an arrow over it.
	var around: Rect2 = box()
	var beat: float = 0.6 + 0.4 * sin(_time * 4.0)
	var glow: Color = Color(1.0, 0.93, 0.6, _near * beat)
	draw_rect(around.grow(4.0), glow, false, 4.0)
	var top: Vector2 = Vector2(around.get_center().x, around.position.y - 22.0 + roundf(sin(_time * 4.0) * 3.0))
	for i: int in 4:
		draw_rect(Rect2(top + Vector2(-4.0 - (3 - i) * 4.0, i * 4.0 - 16.0), Vector2(8.0 + (3 - i) * 8.0, 4.0)), Color(1.0, 0.93, 0.6, _near))
