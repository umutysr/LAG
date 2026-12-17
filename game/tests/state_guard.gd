extends RefCounted
class_name LAGTestStateGuard

const SAVE_PATH := "user://lag_run_save.json"
const BACKUP_PATH := "user://lag_run_save.bak"
var state: Node
var run_snapshot: Dictionary
var permanent_snapshot: Dictionary
var save_snapshot := ""
var backup_snapshot := ""
var save_existed := false
var backup_existed := false

func capture(state_node: Node) -> void:
	state = state_node
	run_snapshot = state.run_data.duplicate(true)
	permanent_snapshot = state.permanent.duplicate(true)
	save_existed = FileAccess.file_exists(SAVE_PATH)
	backup_existed = FileAccess.file_exists(BACKUP_PATH)
	if save_existed: save_snapshot = FileAccess.get_file_as_string(SAVE_PATH)
	if backup_existed: backup_snapshot = FileAccess.get_file_as_string(BACKUP_PATH)

func restore() -> void:
	if not is_instance_valid(state): return
	state.run_data = run_snapshot
	state.permanent = permanent_snapshot
	_restore_file(SAVE_PATH, save_existed, save_snapshot)
	_restore_file(BACKUP_PATH, backup_existed, backup_snapshot)

func _restore_file(path: String, existed: bool, contents: String) -> void:
	if existed:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null: file.store_string(contents)
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
