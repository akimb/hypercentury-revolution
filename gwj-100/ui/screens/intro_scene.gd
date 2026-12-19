extends Control

const GAME_SCREEN := preload("uid://bkj2d523r3wva")
@onready var v_box_container: VBoxContainer = $VBoxContainer

func _ready() -> void:
	var labels: Array[RichTextLabel] = []
	for child in v_box_container.get_children():
		if child is RichTextLabel:
			child.visible_ratio = 0.0
			labels.append(child)
	
	for label in labels:
		await get_tree().create_timer(0.5).timeout
		await read_lines(label, 2.0)
	
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_packed(GAME_SCREEN)

func _process(_delta: float) -> void:
	if Input.is_anything_pressed():
		get_tree().change_scene_to_packed(GAME_SCREEN)

func read_lines(text: RichTextLabel, reading_speed: float) -> void:
	var total := text.get_total_character_count()
	var tween := create_tween()
	tween.tween_method(_reveal.bind(text), 0, total, reading_speed)
	await tween.finished

func _reveal(count: int, label: RichTextLabel) -> void:
	if count <= label.visible_characters:
		return
	
	label.visible_characters = count
	
	var letter := label.get_parsed_text().substr(count - 1, 1)
	if letter != " " and letter != "\n":
		SoundBus.clicking.play()
