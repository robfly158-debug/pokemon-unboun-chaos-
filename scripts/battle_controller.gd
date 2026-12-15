extends Control
## Root script for Battle.tscn. Drives a BattleSystem instance and renders
## its results — no battle rules live here, only presentation + input.

@onready var player_name_label: Label = $VBox/TopRow/PlayerPanel/NameLabel
@onready var player_hp_bar: ProgressBar = $VBox/TopRow/PlayerPanel/HPBar
@onready var wild_name_label: Label = $VBox/TopRow/WildPanel/NameLabel
@onready var wild_hp_bar: ProgressBar = $VBox/TopRow/WildPanel/HPBar
@onready var log_label: RichTextLabel = $VBox/LogPanel/LogLabel
@onready var move_buttons_container: HBoxContainer = $VBox/ActionRow/MoveButtons
@onready var run_button: Button = $VBox/ActionRow/OtherButtons/RunButton
@onready var catch_button: Button = $VBox/ActionRow/OtherButtons/CatchButton

var battle: BattleSystem
var _accepting_input: bool = true

func _ready() -> void:
	var player_member := GameState.get_first_usable_party_member()
	if player_member == null:
		# Shouldn't happen (overworld shouldn't trigger a fight with a
		# wiped party), but fail safe rather than crash on a null deref.
		push_error("[Battle] No usable party member; aborting battle")
		BattleTransition.end_battle("lost")
		return

	var wild_member := PartyMember.create(BattleTransition.wild_species_id, BattleTransition.wild_level)
	battle = BattleSystem.new(player_member, wild_member)

	run_button.pressed.connect(_on_run_pressed)
	catch_button.pressed.connect(_on_catch_pressed)
	_build_move_buttons()
	_refresh_ui()
	_log("A wild %s appeared!" % wild_member.nickname)

func _build_move_buttons() -> void:
	for child in move_buttons_container.get_children():
		child.queue_free()
	for move_id in battle.player_member.known_move_ids:
		var move := Database.get_move(move_id)
		var button := Button.new()
		button.text = "%s (PP %d/%d)" % [move.display_name, battle.player_member.move_pp.get(move_id, 0), move.max_pp]
		button.disabled = battle.player_member.move_pp.get(move_id, 0) <= 0
		button.set_meta("move_id", move_id)
		button.pressed.connect(_on_move_pressed.bind(move_id))
		move_buttons_container.add_child(button)

func _refresh_ui() -> void:
	player_name_label.text = "%s  Lv.%d" % [battle.player_member.nickname, battle.player_member.level]
	player_hp_bar.max_value = battle.player_member.get_max_hp()
	player_hp_bar.value = battle.player_member.current_hp

	wild_name_label.text = "Wild %s  Lv.%d" % [battle.wild_member.nickname, battle.wild_member.level]
	wild_hp_bar.max_value = battle.wild_member.get_max_hp()
	wild_hp_bar.value = battle.wild_member.current_hp

func _log(text: String) -> void:
	log_label.append_text(text + "\n")

func _set_input_enabled(enabled: bool) -> void:
	_accepting_input = enabled
	for button in move_buttons_container.get_children():
		button.disabled = not enabled or battle.player_member.move_pp.get(button.get_meta("move_id", ""), 1) <= 0
	run_button.disabled = not enabled
	catch_button.disabled = not enabled or not battle.is_wild_capturable

func _on_move_pressed(move_id: String) -> void:
	if not _accepting_input:
		return
	_set_input_enabled(false)
	await _run_player_move_then_wild_turn(move_id)
	_set_input_enabled(true)

func _run_player_move_then_wild_turn(player_move_id: String) -> void:
	var order := battle.get_turn_order()
	for combatant in order:
		if combatant == battle.player_member:
			if battle.player_member.move_pp.get(player_move_id, 0) > 0:
				battle.player_member.move_pp[player_move_id] -= 1
			var result := battle.execute_move(battle.player_member, battle.wild_member, player_move_id)
			_narrate(battle.player_member, player_move_id, result)
			_refresh_ui()
			if result.get("defender_fainted", false):
				await _handle_wild_fainted()
				return
		else:
			var wild_move_id: String = battle.wild_member.known_move_ids[randi() % battle.wild_member.known_move_ids.size()]
			var result := battle.execute_move(battle.wild_member, battle.player_member, wild_move_id)
			_narrate(battle.wild_member, wild_move_id, result)
			_refresh_ui()
			if result.get("defender_fainted", false):
				_handle_player_fainted()
				return
		await get_tree().create_timer(0.4).timeout

func _narrate(attacker: PartyMember, move_id: String, result: Dictionary) -> void:
	var move := Database.get_move(move_id)
	if not result.get("hit", false):
		_log("%s used %s — it missed!" % [attacker.nickname, move.display_name])
		return
	_log("%s used %s!" % [attacker.nickname, move.display_name])
	if result.get("damage", 0) > 0:
		_log("  %d damage." % result["damage"])
	var eff_text: String = result.get("effectiveness_text", "")
	if eff_text != "":
		_log("  " + eff_text)

func _handle_wild_fainted() -> void:
	_log("Wild %s fainted! You won the battle." % battle.wild_member.nickname)
	GameState.grant_exp(battle.player_member, battle.wild_member.level * 12)
	await get_tree().create_timer(1.2).timeout
	BattleTransition.end_battle("win")

func _handle_player_fainted() -> void:
	_log("%s fainted!" % battle.player_member.nickname)
	var next := GameState.get_first_usable_party_member()
	if next == null:
		_log("You have no creatures left able to fight...")
		BattleTransition.end_battle("lost")
	else:
		battle.player_member = next
		_log("Go, %s!" % next.nickname)
		_refresh_ui()
		_build_move_buttons()
		_set_input_enabled(true)

func _on_run_pressed() -> void:
	if not _accepting_input:
		return
	_set_input_enabled(false)
	if battle.attempt_flee():
		_log("Got away safely!")
		await get_tree().create_timer(0.6).timeout
		BattleTransition.end_battle("fled")
	else:
		_log("Couldn't get away!")
		var wild_move_id: String = battle.wild_member.known_move_ids[randi() % battle.wild_member.known_move_ids.size()]
		var result := battle.execute_move(battle.wild_member, battle.player_member, wild_move_id)
		_narrate(battle.wild_member, wild_move_id, result)
		_refresh_ui()
		if result.get("defender_fainted", false):
			_handle_player_fainted()
		else:
			_set_input_enabled(true)

func _on_catch_pressed() -> void:
	if not _accepting_input:
		return
	if not GameState.remove_item("capture_sphere", 1):
		_log("You're out of capture spheres!")
		return
	_set_input_enabled(false)
	if battle.attempt_catch():
		_log("Gotcha! %s was caught!" % battle.wild_member.nickname)
		GameState.add_to_party(battle.wild_member)
		await get_tree().create_timer(1.0).timeout
		BattleTransition.end_battle("caught")
	else:
		_log("Darn! It broke free!")
		var wild_move_id: String = battle.wild_member.known_move_ids[randi() % battle.wild_member.known_move_ids.size()]
		var result := battle.execute_move(battle.wild_member, battle.player_member, wild_move_id)
		_narrate(battle.wild_member, wild_move_id, result)
		_refresh_ui()
		if result.get("defender_fainted", false):
			_handle_player_fainted()
		else:
			_set_input_enabled(true)
