class_name Obstacle
extends Node2D
## Something growing or lying in the wild that blocks the way: a bush, rock,
## tree, pine, flowering bush, log or stump, drawn from the sheet of pixel
## pictures. Its origin is its base, for Y-sorting. Kind Woods has kinds of
## its own: willows, trees with lights in them, big toadstools, mossy rocks,
## and its two landmarks, the old tree and the stone circle. Duck Pond has
## bare twisted trees, giant marsh mushrooms and its landmark, the ruined arch.
## Sherman Mills has saplings and young trees, the windmill, a barn, a hay
## shed, the fence round its meadow and the elder's training ground, and
## the elder's farmhouse. And the two dens: the Bear Cave in Kind Woods and
## the Wolf Den in Duck Pond.

enum Kind { BUSH, ROCK, TREE, PINE, FLOWER_BUSH, LOG, STUMP, WILLOW, GLOW_TREE, TOADSTOOL, MOSS_ROCK, OLD_TREE, STONE_CIRCLE, BARE_TREE, MARSH_MUSHROOM, RUINED_ARCH, SAPLING, YOUNG_TREE, WINDMILL, BARN, HAY_SHED, FENCE_H, FENCE_V, FARMHOUSE, BEAR_CAVE, WOLF_DEN }
## How much of a kind's picture sits below its base, where that is not the usual 8.
const SINK: Dictionary[int, float] = {Kind.OLD_TREE: 26.0, Kind.STONE_CIRCLE: 20.0, Kind.MOSS_ROCK: 14.0, Kind.BARE_TREE: 16.0, Kind.MARSH_MUSHROOM: 12.0, Kind.RUINED_ARCH: 18.0, Kind.WINDMILL: 14.0, Kind.BARN: 14.0, Kind.HAY_SHED: 14.0, Kind.FARMHOUSE: 14.0, Kind.BEAR_CAVE: 14.0, Kind.WOLF_DEN: 12.0}

var kind: Kind = Kind.BUSH
var variation: float = 0.0
var cell: Vector2i
## True while an animal is hiding inside: the bush shakes and sends out rings.
var rustling: bool = false:
	set(value):
		rustling = value
		_time = 0.0
		set_process(value)
		queue_redraw()

var _time: float = 0.0
var _shake: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Bushes an animal can hide in.
func is_hiding_place() -> bool:
	return kind == Kind.BUSH or kind == Kind.FLOWER_BUSH


func shake_offset() -> float:
	return _shake


## The piece for this kind, from the sheet of bought pictures.
func _piece() -> StringName:
	match kind:
		Kind.BUSH:
			return PixelLook.pick("bush", 3, variation)
		Kind.FLOWER_BUSH:
			return PixelLook.pick("flower_bush", 4, variation)
		Kind.ROCK:
			return PixelLook.pick("rock", 2, variation)
		Kind.TREE:
			return PixelLook.pick("tree", 3, variation)
		Kind.PINE:
			return PixelLook.pick("pine", 2, variation)
		Kind.LOG:
			return &"log"
		Kind.WILLOW:
			return PixelLook.pick("willow", 2, variation)
		Kind.GLOW_TREE:
			return PixelLook.pick("glow_tree", 2, variation)
		Kind.TOADSTOOL:
			return PixelLook.pick("toadstool", 2, variation)
		Kind.MOSS_ROCK:
			return PixelLook.pick("moss_rock", 2, variation)
		Kind.OLD_TREE:
			return &"old_tree"
		Kind.STONE_CIRCLE:
			return &"stone_circle"
		Kind.BARE_TREE:
			return PixelLook.pick("bare_tree", 2, variation)
		Kind.MARSH_MUSHROOM:
			return PixelLook.pick("marsh_mushroom", 3, variation)
		Kind.RUINED_ARCH:
			return &"arch"
		Kind.SAPLING:
			return PixelLook.pick("sapling", 4, variation)
		Kind.YOUNG_TREE:
			return PixelLook.pick("young_tree", 2, variation)
		Kind.WINDMILL:
			return &"windmill"
		Kind.BARN:
			return &"barn"
		Kind.HAY_SHED:
			return &"hay_shed"
		Kind.FARMHOUSE:
			return &"farmhouse_0"
		Kind.FENCE_H:
			return &"fence_h"
		Kind.FENCE_V:
			return &"fence_v"
		Kind.BEAR_CAVE:
			return &"bear_cave"
		Kind.WOLF_DEN:
			return &"wolf_den"
	return &"stump"


## A tree of any kind: somewhere birds and fireflies gather.
func is_tree() -> bool:
	return kind == Kind.TREE or kind == Kind.PINE or kind == Kind.WILLOW or kind == Kind.GLOW_TREE or kind == Kind.BARE_TREE or kind == Kind.YOUNG_TREE


func _draw() -> void:
	var phase: float = fmod(_time, 2.2)
	var shaking: bool = rustling and phase < 0.8
	_shake = sin(_time * 30.0) * 3.0 if shaking else 0.0
	PixelLook.draw(self, _piece(), Vector2(_shake, 0), SINK.get(kind, 8.0))
	if shaking and GameState.helper_on(&"rings"):
		var ring: float = phase / 0.8
		for i: int in 2:
			var ring_t: float = clampf(ring - i * 0.25, 0.0, 1.0)
			if ring_t > 0.0:
				draw_arc(Vector2(0, -26), 34.0 + ring_t * 40.0, 0.0, TAU, 40, Color(1, 1, 1, (1.0 - ring_t) * 0.8), 3.0, true)
