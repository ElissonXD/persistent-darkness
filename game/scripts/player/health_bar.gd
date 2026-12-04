extends ProgressBar

@export var player : CharacterBody2D
@export var HEALTH_BAR_TWEEN_DURATION : float = 0.25

var health_bar_tween: Tween

func _ready() -> void:
	if not player:
		player = get_tree().get_first_node_in_group("player")

	if player:
		await get_tree().process_frame
		if "STATS" in player and player.STATS:
			var stats: PlayerStats = player.STATS
			if not stats.health_changed.is_connected(_on_health_changed):
				stats.health_changed.connect(_on_health_changed)
			if not stats.stat_changed.is_connected(_on_stat_changed):
				stats.stat_changed.connect(_on_stat_changed)
			max_value = stats.get_stat(&"MAX_HEALTH")
			value = stats.health
			return

	push_warning("HealthBar: Player ou STATS não encontrados!")

func _on_health_changed(current: float, maximum: float) -> void:
	_update_health_bar(current, maximum)

func _on_stat_changed(stat: StringName) -> void:
	if stat != &"MAX_HEALTH" or not player or not ("STATS" in player) or not player.STATS:
		return
	var stats: PlayerStats = player.STATS
	_update_health_bar(stats.health, stats.get_stat(&"MAX_HEALTH"))

func _update_health_bar(current: float, maximum: float) -> void:
	var animate_maximum := maximum > max_value
	if not animate_maximum:
		max_value = maximum
	if health_bar_tween and health_bar_tween.is_running():
		health_bar_tween.kill()
	health_bar_tween = create_tween()
	health_bar_tween.set_parallel()
	health_bar_tween.tween_property(self, "value", current, HEALTH_BAR_TWEEN_DURATION)
	if animate_maximum:
		health_bar_tween.tween_property(self, "max_value", maximum, HEALTH_BAR_TWEEN_DURATION)
