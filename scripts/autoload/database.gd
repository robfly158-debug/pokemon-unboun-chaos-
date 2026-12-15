extends Node
## Autoload singleton (registered in project.godot as "Database").
## Loads every CreatureSpecies/MoveData .tres under resources/ once at
## startup and indexes them by id, so the rest of the game looks things up
## by string id instead of holding direct resource references everywhere.

var species_by_id: Dictionary = {}   # String -> CreatureSpecies
var moves_by_id: Dictionary = {}     # String -> MoveData

func _ready() -> void:
	_load_dir("res://resources/creatures", species_by_id)
	_load_dir("res://resources/moves", moves_by_id)
	print("[Database] Loaded %d species, %d moves" % [species_by_id.size(), moves_by_id.size()])

func _load_dir(path: String, into: Dictionary) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_error("[Database] Could not open %s" % path)
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var res := load(path + "/" + file_name)
			if res and "id" in res and res.id != "":
				into[res.id] = res
			else:
				push_warning("[Database] %s/%s has no usable id" % [path, file_name])
		file_name = dir.get_next()
	dir.list_dir_end()

func get_species(id: String) -> CreatureSpecies:
	if not species_by_id.has(id):
		push_error("[Database] Unknown species id: %s" % id)
		return null
	return species_by_id[id]

func get_move(id: String) -> MoveData:
	if not moves_by_id.has(id):
		push_error("[Database] Unknown move id: %s" % id)
		return null
	return moves_by_id[id]
