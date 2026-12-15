class_name LauncherLog
extends RefCounted
## settings/logs/launcher_YYYYMMDD.txt 에 한 줄씩 적어요.

static func line(text: String) -> void:
	var dir := SettingsStore.location().path_join("logs")
	DirAccess.make_dir_recursive_absolute(dir)
	var d := Time.get_datetime_dict_from_system()
	var path := dir.path_join("launcher_%04d%02d%02d.txt" % [d.year, d.month, d.day])
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%02d:%02d:%02d  %s" % [d.hour, d.minute, d.second, text])
	f.close()
