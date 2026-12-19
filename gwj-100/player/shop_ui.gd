extends Control

@onready var item_name: RichTextLabel = $"Item Stat Card/Item Name"
@onready var item_firing_type: RichTextLabel = $"Item Stat Card/Item Firing Type"
@onready var item_subtext: RichTextLabel = $"Item Stat Card/Item Subtext"
@onready var item_stat_card: Panel = $"Item Stat Card"
@onready var item_description_card: Panel = $"Item Description Card"
@onready var shoot_to_buy: RichTextLabel = $"Item Stat Card/Shoot to Buy"

@onready var item_description: RichTextLabel = $"Item Description Card/Item Description"

var current_spawner:ShopItemSpawner


func set_buy_text(can_afford:bool):
	if can_afford:
		shoot_to_buy.text = "PRESS [color=gold][E][/color] TO BUY"
	else:
		shoot_to_buy.text = "[color=red]NOT ENOUGH[/color] [color=gold]CREDITS[/color]"
