class_name Buyable extends Resource

@export var price := 0
@export var price_increase := 0
@export var max_stacks := 1

func cost(stacks: int) -> int:
	return price + price_increase * stacks
