class_name FieldWindowConfig
extends RefCounted

const CONFIG_PATH: String = "user://field_ui.cfg"

func load_config() -> ConfigFile:
	var config: ConfigFile = ConfigFile.new()
	var result: Error = config.load(CONFIG_PATH)
	config.set_value("__status", "load_failed", result != OK)
	return config

func save_config(config: ConfigFile) -> void:
	config.set_value("__status", "load_failed", false)
	config.save(CONFIG_PATH)
