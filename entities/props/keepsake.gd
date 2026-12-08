class_name Keepsake
extends Interactable
## The keepsake for completing phase 1: the player's badge on a wooden post
## beside the sanctuary's gate, with the level they are at now. A tap opens
## the bag at the Journey page.

## One drawn pixel, in the game's pixels.
const DOT: float = 3.0
## Where the badge's middle is, up the post.
const BADGE_AT: Vector2 = Vector2(0, -84)
## The post, with a little cap and a foot: its top row is under the badge.
const POST: Array[String] = [
	".kkkk.",
	"kwwwwk",
	".kwhk.",
	".kwhk.",
	".kwhk.",
	".kwhk.",
	".kwhk.",
	".kwhk.",
	".kwhk.",
	".kwhk.",
	"kkwhkk",
	"kwwwwk",
	"kkkkkk",
]
const INK: Dictionary[String, Color] = {"k": Color("4a3226"), "w": Color("8a5a34"), "h": Color("b07a48")}


func _init() -> void:
	pick_offset = BADGE_AT
	pick_radius = 56.0


func _on_interact(by: Player) -> void:
	by.reach(position, 0.5)
	Events.journey_requested.emit()


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	var top: Vector2 = Vector2(-POST[0].length() * DOT / 2.0, 3.0 - POST.size() * DOT)
	for y: int in POST.size():
		for x: int in POST[y].length():
			var mark: String = POST[y][x]
			if mark != ".":
				draw_rect(Rect2(top + Vector2(x, y) * DOT, Vector2(DOT, DOT)), INK[mark])
	Badge.draw(self, BADGE_AT, 2, GameState.level)
