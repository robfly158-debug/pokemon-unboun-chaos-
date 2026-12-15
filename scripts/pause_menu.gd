extends CanvasLayer
## Dev/debug pause menu for Overworld.tscn. Escape toggles it. Everyone gets
## Resume/Save/rename; the "Debug Cheats" panel only appears when the current
## player_name matches DEBUG_USERNAME (case-insensitive, whitespace-trimmed).
## This is a developer tool for building/testing the game, not an anti-cheat
## boundary — anyone editing the save file or the client can already do all
## of this; the username just keeps it out of the way for normal play.

const DEBUG_USERNAME := "spawnhax"

@onready var background: ColorRect = $Background
@onready var main_panel: Control = $CenterContainer/MainPanel
@onready var cheats_panel: Control = $CenterContainer/CheatsPanel

@onready var name_label: Label = $CenterContainer/MainPanel/VBox/NameRow/NameLabel
@onready var name_edit: LineEdit = $CenterContainer/MainPanel/VBox/NameRow/NameEdit
@onready var set_name_button: Button = $CenterContainer/MainPanel/VBox/NameRow/SetNameButton
@onready var resume_button: Button = $CenterContainer/MainPanel/VBox/ButtonRow/ResumeButton
@onready var save_button: Button = $CenterContainer/MainPanel/VBox/ButtonRow/SaveButton
@onready var cheats_button: Button = $CenterContainer/MainPanel/VBox/CheatsButton
@onready var status_label: Label = $CenterContainer/MainPanel/VBox/StatusLabel

@onready var back_button: Button = $CenterContainer/CheatsPanel/VBox/BackButton
@onready var heal_button: Button = $CenterContainer/CheatsPanel/VBox/HealButton
@onready var spheres_button: Button = $CenterContainer/CheatsPanel/VBox/SpheresButton
@onready var level_up_button: Button = $CenterContainer/CheatsPanel/VBox/LevelUpButton
@onready var species_option: OptionButton = $CenterContainer/CheatsPanel/VBox/AddRow/SpeciesOption
@onready var level_spinbox: SpinBox = $CenterContainer/CheatsPanel/VBox/AddRow/LevelSpinBox
@onready var add_creature_button: Button = $CenterContainer/CheatsPanel/VBox/AddRow/AddButton
@onready var no_encounters_check: CheckButton = $CenterContainer/CheatsPanel/VBox/NoEncountersCheck
@onready var speed_check: CheckButton = $CenterContainer/CheatsPanel/VBox/SpeedCheck
@onready var cheat_status_label: Label = $CenterContainer/CheatsPanel/VBox/CheatStatusLabel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	resume_button.pressed.connect(_on_resume_pressed)
	save_button.pressed.connect(_on_save_pressed)
	set_name_button.pressed.connect(_on_set_name_pressed)
	cheats_button.pressed.connect(_show_cheats_panel)
	back_button.pressed.connect(_show_main_panel)

	heal_button.pressed.connect(_on_heal_pressed)
	spheres_button.pressed.connect(_on_spheres_pressed)
	level_up_button.pressed.connect(_on_level_up_pressed)
	add_creature_button.pressed.connect(_on_add_creature_pressed)
	no_encounters_check.toggled.connect(_on_no_encounters_toggled)
	speed_check.toggled.connect(_on_speed_toggled)

	_populate_species_option()
	_refresh()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()
		get_viewport().set_input_as_handled()

func _toggle_pause() -> void:
	if visible:
		_close()
	else:
		_open()

func _open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()
	_show_main_panel()

func _close() -> void:
	visible = false
	get_tree().paused = false

func _refresh() -> void:
	name_label.text = "Name: %s" % GameState.player_name
	name_edit.text = GameState.player_name
	var is_debug_user := GameState.player_name.strip_edges().to_lower() == DEBUG_USERNAME
	cheats_button.visible = is_debug_user
	if not is_debug_user:
		_show_main_panel()

func _show_main_panel() -> void:
	main_panel.visible = true
	cheats_panel.visible = false

func _show_cheats_panel() -> void:
	main_panel.visible = false
	cheats_panel.visible = true

func _on_resume_pressed() -> void:
	_close()

func _on_save_pressed() -> void:
	if GameState.save_game():
		status_label.text = "Saved."
	else:
		status_label.text = "Save failed."

func _on_set_name_pressed() -> void:
	var new_name := name_edit.text.strip_edges()
	if new_name.is_empty():
		return
	GameState.player_name = new_name
	status_label.text = "Name set to \"%s\"." % new_name
	_refresh()

func _populate_species_option() -> void:
	species_option.clear()
	var ids := Database.species_by_id.keys()
	ids.sort()
	for species_id in ids:
		var species: CreatureSpecies = Database.species_by_id[species_id]
		species_option.add_item(species.display_name)
		species_option.set_item_metadata(species_option.item_count - 1, species_id)
	level_spinbox.min_value = 1
	level_spinbox.max_value = 100
	level_spinbox.value = 5

func _on_heal_pressed() -> void:
	for member in GameState.party:
		member.current_hp = member.get_max_hp()
	cheat_status_label.text = "Party fully healed."

func _on_spheres_pressed() -> void:
	GameState.add_item("capture_sphere", 10)
	cheat_status_label.text = "+10 capture spheres."

func _on_level_up_pressed() -> void:
	for member in GameState.party:
		member.level = mini(member.level + 5, 100)
		member.current_hp = member.get_max_hp()
	cheat_status_label.text = "Party +5 levels."

func _on_add_creature_pressed() -> void:
	if species_option.item_count == 0:
		return
	var selected_index := species_option.selected
	if selected_index < 0:
		selected_index = 0
	var species_id: String = species_option.get_item_metadata(selected_index)
	var level := int(level_spinbox.value)
	var member := PartyMember.create(species_id, level)
	if GameState.add_to_party(member):
		cheat_status_label.text = "Added %s (Lv %d)." % [species_id, level]
	else:
		cheat_status_label.text = "Party is full (max %d)." % GameState.MAX_PARTY_SIZE

func _on_no_encounters_toggled(pressed: bool) -> void:
	GameState.debug_no_encounters = pressed

func _on_speed_toggled(pressed: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and "speed_multiplier" in player:
		player.speed_multiplier = 3.0 if pressed else 1.0
