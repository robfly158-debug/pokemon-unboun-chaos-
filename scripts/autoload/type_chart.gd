extends Node
## Autoload singleton (registered in project.godot as "TypeChart").
## Original 8-type chart — not Pokémon's type list or names.

const TYPES: Array[String] = [
	"Wild",    # neutral/baseline type, roughly 1x against everything
	"Ember",   # fire-like
	"Tide",    # water-like
	"Verdant", # plant-like
	"Gale",    # flying/air-like
	"Stone",   # earth/rock-like
	"Volt",    # electric-like
	"Umbra",   # shadow/dark-like
	"Lumen",   # light-like
]

## attacker_type -> { defender_type: multiplier }. Any pair not listed is 1.0.
## Kept small and hand-tuned rather than generated, so it stays easy to read
## and rebalance by hand as more types/creatures get added.
const CHART: Dictionary = {
	"Ember": {"Verdant": 2.0, "Tide": 0.5, "Stone": 0.5, "Ember": 0.5},
	"Tide": {"Ember": 2.0, "Stone": 2.0, "Verdant": 0.5, "Tide": 0.5},
	"Verdant": {"Tide": 2.0, "Stone": 2.0, "Ember": 0.5, "Gale": 0.5, "Verdant": 0.5},
	"Gale": {"Verdant": 2.0, "Volt": 2.0, "Stone": 0.5},
	"Stone": {"Ember": 2.0, "Gale": 2.0, "Volt": 2.0, "Verdant": 0.5},
	"Volt": {"Tide": 2.0, "Gale": 2.0, "Stone": 0.5, "Volt": 0.5},
	"Umbra": {"Lumen": 2.0, "Umbra": 0.5},
	"Lumen": {"Umbra": 2.0, "Lumen": 0.5},
}

func get_multiplier(attack_type: String, defender_types: Array[String]) -> float:
	var multiplier := 1.0
	var row: Dictionary = CHART.get(attack_type, {})
	for defend_type in defender_types:
		multiplier *= row.get(defend_type, 1.0)
	return multiplier

func effectiveness_label(multiplier: float) -> String:
	if multiplier >= 2.0:
		return "It's super effective!"
	elif multiplier <= 0.0:
		return "It has no effect..."
	elif multiplier < 1.0:
		return "It's not very effective..."
	return ""
