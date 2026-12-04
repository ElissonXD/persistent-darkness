extends Control

@export var player: CharacterBody2D

@onready var health_label: Label = $PanelContainer/MarginContainer/VBoxContainer/HealthLabel
@onready var stamina_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StaminaLabel
@onready var strength_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StrengthLabel
@onready var speed_label: Label = $PanelContainer/MarginContainer/VBoxContainer/SpeedLabel


func _ready() -> void:
	if not player:
		player = get_tree().get_first_node_in_group("player")

	if player:
		await get_tree().process_frame
		if "STATS" in player and player.STATS:
			var stats: PlayerStats = player.STATS
			if not stats.health_changed.is_connected(_on_health_changed):
				stats.health_changed.connect(_on_health_changed)
			if not stats.stamina_changed.is_connected(_on_stamina_changed):
				stats.stamina_changed.connect(_on_stamina_changed)
			if not stats.stat_changed.is_connected(_on_stat_changed):
				stats.stat_changed.connect(_on_stat_changed)

			update_all_labels()
			return

	push_warning("StatsHUD: Player ou STATS não encontrados!")


func _on_stat_changed(_stat: StringName) -> void:
	update_all_labels()


func update_all_labels() -> void:
	if not player or not ("STATS" in player) or not player.STATS:
		return

	var stats: PlayerStats = player.STATS
	health_label.text = "Vida: %d / %d" % [roundi(stats.health), roundi(stats.get_stat(&"MAX_HEALTH"))]
	stamina_label.text = "Estamina: %d / %d" % [roundi(stats.stamina), roundi(stats.get_stat(&"MAX_STAMINA"))]
	strength_label.text = "Força: %d" % roundi(stats.get_stat(&"STRENGTH"))
	speed_label.text = "Velocidade: %d" % roundi(stats.get_stat(&"MOVE_SPEED"))


func _on_health_changed(current: float, maximum: float) -> void:
	health_label.text = "Vida: %d / %d" % [roundi(current), roundi(maximum)]


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_label.text = "Estamina: %d / %d" % [roundi(current), roundi(maximum)]
