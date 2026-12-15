extends Area3D
## Drop this (with a CollisionShape3D child) over any area that should act
## like "tall grass" — walking through it has a per-step chance of
## triggering a wild battle against one of this zone's possible species.

@export var possible_species: Array[String] = ["fenbit", "sparkit"]
@export var min_level: int = 3
@export var max_level: int = 6
@export var encounter_chance_per_step: float = 0.08
@export var steps_between_checks_m: float = 1.0

var _player_inside: bool = false
var _last_check_position: Vector3 = Vector3.ZERO

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		_last_check_position = body.global_position

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside = false

func _physics_process(_delta: float) -> void:
	if not _player_inside or possible_species.is_empty():
		return
	if GameState.debug_no_encounters:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if player.global_position.distance_to(_last_check_position) < steps_between_checks_m:
		return
	_last_check_position = player.global_position

	if randf() < encounter_chance_per_step:
		var species_id: String = possible_species[randi() % possible_species.size()]
		var level := randi_range(min_level, max_level)
		BattleTransition.start_wild_encounter(species_id, level, player.global_position)
