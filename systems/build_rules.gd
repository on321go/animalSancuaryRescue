class_name BuildRules
extends RefCounted
## Paying for things that are built. Plain data in and out: a cost and a
## stock are both item -> how many.


static func can_afford(cost: Dictionary, stock: Dictionary) -> bool:
	for item: Variant in cost:
		if int(stock.get(StringName(item), 0)) < int(cost[item]):
			return false
	return true


## Take a cost out of a stock. Returns false, and takes nothing, if it is short.
static func pay(cost: Dictionary, stock: Dictionary) -> bool:
	if not can_afford(cost, stock):
		return false
	for item: Variant in cost:
		stock[StringName(item)] = int(stock.get(StringName(item), 0)) - int(cost[item])
	return true


## Give a cost back in full.
static func refund(cost: Dictionary, stock: Dictionary) -> void:
	for item: Variant in cost:
		stock[StringName(item)] = int(stock.get(StringName(item), 0)) + int(cost[item])
