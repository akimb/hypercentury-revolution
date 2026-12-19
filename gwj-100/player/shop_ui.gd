extends Control

@onready var item_name: RichTextLabel = $"Item Stat Card/Item Name"
@onready var item_firing_type: RichTextLabel = $"Item Stat Card/Item Firing Type"
@onready var item_subtext: RichTextLabel = $"Item Stat Card/Item Subtext"

@onready var item_description: RichTextLabel = $"Item Description Card/Item Description"

var current_spawner:ShopItemSpawner
