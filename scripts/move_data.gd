class_name MoveData
extends Resource
## Static definition of one battle move.

@export var id: String = ""
@export var display_name: String = ""
@export var type: String = "Ember"
@export var power: int = 40
@export var accuracy: int = 95 # out of 100
@export var max_pp: int = 15
@export_enum("Physical", "Special", "Status") var category: String = "Physical"
@export var description: String = ""
