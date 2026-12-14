extends RefCounted

const Result = preload("res://src/domain/result.gd")
const VERSION = 1

var _primary: String
var _backup: String
var _temporary: String


func _init(prefix: String = "user://save") -> void:
	_primary = prefix + ".json"
	_backup = prefix + ".bak"
	_temporary = prefix + ".tmp"


func exists() -> bool:
	return FileAccess.file_exists(_primary) or FileAccess.file_exists(_backup)


# Godot decodes JSON numbers as floats. Restore whole quantities, prices and
# ledger amounts to integers at the boundary, retaining fractional coordinates.
static func normalize(value: Variant) -> Variant:
	if value is Dictionary:
		for key: String in value:
			value[key] = normalize(value[key])
	elif value is Array:
		for index: int in value.size():
			value[index] = normalize(value[index])
	elif value is float and is_finite(value) and value == floorf(value):
		return int(value)
	return value


static func migrate(data: Dictionary, from_version: int) -> Dictionary:
	match from_version:
		1:
			return data
		_:
			return {}


static func _digest(data: Dictionary) -> String:
	return JSON.stringify(data, "", true, true).sha256_text()


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	var document: Dictionary = normalize(parser.data)
	if not document.get("schema_version") is int or not document.get("data") is Dictionary:
		return {}
	var data: Dictionary = document.data
	if not document.get("checksum") is String or document.checksum != _digest(data):
		return {}
	return migrate(data, document.schema_version)


func load_game() -> Dictionary:
	if not exists():
		return Result.failure("MISSING", "Ainda não há um jogo guardado.")
	var state: Dictionary = _read(_primary)
	var response: Dictionary = Result.success()
	if state.is_empty():
		state = _read(_backup)
		response.message = "Jogo recuperado da cópia de segurança."
	if state.is_empty():
		return Result.failure("CORRUPT", "Não foi possível recuperar a gravação. Inicia um novo jogo.")
	response.data = state
	return response


func save(data: Dictionary) -> Dictionary:
	var state: Dictionary = normalize(data.duplicate(true))
	# Some decimal coordinates round by one ULP in Godot's JSON decoder.
	# Hash the representation the reader will see, keeping full precision on disk.
	var decoded: Dictionary = normalize(JSON.parse_string(JSON.stringify(state, "", true, true)))
	var document: Dictionary = {
		"schema_version": VERSION,
		"game_version": "0.2.0",
		"saved_at": Time.get_datetime_string_from_system(true) + "Z",
		"data": state,
		"checksum": _digest(decoded),
	}
	var failure: Dictionary = Result.failure("WRITE_FAILED", "Não foi possível guardar o jogo.")
	var file := FileAccess.open(_temporary, FileAccess.WRITE)
	if not file:
		return failure
	file.store_string(JSON.stringify(document, "", true, true))
	file.close()
	if _read(_temporary).is_empty():
		return failure
	# Keep the last known good backup when the user has just recovered from it.
	if not _read(_primary).is_empty():
		if DirAccess.rename_absolute(_primary, _backup) != OK:
			return failure
	if DirAccess.rename_absolute(_temporary, _primary) != OK:
		return failure
	return Result.success("Jogo guardado.")
