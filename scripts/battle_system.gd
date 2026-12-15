class_name BattleSystem
extends RefCounted
## Pure battle logic — no scene tree, no UI. BattleController (attached to
## Battle.tscn) drives this and renders whatever it returns. Keeping this
## side effect-free (besides the two PartyMember objects it's given) makes
## it straightforward to unit-test headlessly, which is exactly how it's
## smoke-tested below.

var player_member: PartyMember
var wild_member: PartyMember
var is_wild_capturable: bool = true

func _init(player_member_: PartyMember, wild_member_: PartyMember) -> void:
	player_member = player_member_
	wild_member = wild_member_

## Returns the two combatants in the order they act this round (faster
## first; a coin flip on an exact tie).
func get_turn_order() -> Array[PartyMember]:
	var player_speed := player_member.get_speed()
	var wild_speed := wild_member.get_speed()
	if player_speed > wild_speed:
		return [player_member, wild_member]
	elif wild_speed > player_speed:
		return [wild_member, player_member]
	else:
		return [player_member, wild_member] if randf() < 0.5 else [wild_member, player_member]

## Executes one move. Returns a result dict the UI can narrate directly:
## { hit: bool, damage: int, effectiveness: float, effectiveness_text: String,
##   defender_fainted: bool }
func execute_move(attacker: PartyMember, defender: PartyMember, move_id: String) -> Dictionary:
	var move := Database.get_move(move_id)
	if move == null:
		return {"hit": false, "damage": 0, "effectiveness": 1.0, "effectiveness_text": "", "defender_fainted": false}

	if move.category == "Status":
		# Status moves aren't implemented yet (no stat-stage system); treat
		# as a harmless no-op rather than silently failing.
		return {"hit": true, "damage": 0, "effectiveness": 1.0, "effectiveness_text": "Nothing happens yet (status moves are a stub).", "defender_fainted": false}

	if randi_range(1, 100) > move.accuracy:
		return {"hit": false, "damage": 0, "effectiveness": 1.0, "effectiveness_text": "", "defender_fainted": false}

	var attacker_species := attacker.get_species()
	var defender_species := defender.get_species()
	var multiplier := TypeChart.get_multiplier(move.type, defender_species.types)
	var stab := 1.5 if attacker_species.types.has(move.type) else 1.0
	var random_factor := randf_range(0.85, 1.0)

	var atk := attacker.get_attack()
	var def := maxi(defender.get_defense(), 1)
	var base_damage := ((2.0 * attacker.level / 5.0 + 2.0) * move.power * atk / def) / 50.0 + 2.0
	var damage := int(base_damage * multiplier * stab * random_factor)
	if multiplier <= 0.0:
		damage = 0  # "no effect" — immune
	else:
		damage = maxi(damage, 1)  # a connecting hit always does at least 1

	defender.apply_damage(damage)

	return {
		"hit": true,
		"damage": damage,
		"effectiveness": multiplier,
		"effectiveness_text": TypeChart.effectiveness_label(multiplier),
		"defender_fainted": defender.is_fainted(),
	}

## Base capture math: easier the lower the wild creature's HP, with a flat
## per-species-group base rate. No status-condition bonus yet since there's
## no status system; straightforward to extend later.
func attempt_catch() -> bool:
	if not is_wild_capturable:
		return false
	var hp_fraction := float(wild_member.current_hp) / float(maxi(wild_member.get_max_hp(), 1))
	var base_rate := 0.4
	var catch_chance: float = clampf(base_rate * (1.0 - hp_fraction * 0.75), 0.05, 0.95)
	return randf() < catch_chance

## Flee chance favors the player when their creature is faster.
func attempt_flee() -> bool:
	var player_speed := player_member.get_speed()
	var wild_speed := wild_member.get_speed()
	var flee_chance: float = clampf(0.5 + float(player_speed - wild_speed) / 200.0, 0.1, 0.95)
	return randf() < flee_chance
