extends Node

const MOD_ID = "RemusRD-Utils"

func _init() -> void:
	var utils = load("res://mods-unpacked/RemusRD-Utils/remus_utils.gd").new()
	utils.name = "RemusUtils"
	add_child(utils)


func _ready() -> void:
	ModLoaderLog.info("Ready!", MOD_ID)
