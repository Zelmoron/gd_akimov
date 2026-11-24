extends Node2D

@export var max_health = 3
@export var health_texture: Texture2D

@onready var info_label: Label = $InfoLabel

var current_health: int = max_health:
	set(value):
		if current_health == value:
			return
		current_health = value
		update_health()

func _ready() -> void:
	update_health()

func set_info(text: String) -> void:
	info_label.text = text

func update_health():
	var container: HBoxContainer = get_node_or_null("Panel/HBoxContainer")
	if container:
		for child in container.get_children():
			child.queue_free()

		for i in current_health:
			var health = TextureRect.new()
			health.texture = health_texture
			health.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			health.custom_minimum_size = Vector2(48, 48)
			health.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			container.add_child(health)
