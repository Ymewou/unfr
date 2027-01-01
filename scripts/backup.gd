class_name Backup
extends RefCounted
## Копия прогресса: все слоты и настройки одним файлом в «Загрузках» (или текстом в буфере обмена).

const PREFIX := "unfr_backup_"


static func folder() -> String:
	return OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)


static func collect() -> String:
	var slots: Dictionary = {}
	for i in Game.SLOTS:
		var d: Dictionary = Game.read_slot(i)
		if not d.is_empty():
			slots[str(i)] = d
	return JSON.stringify({"app": "unfr", "format": 1, "settings": Game.settings, "slots": slots})


## Пишет копию в «Загрузки». Возвращает имя файла или пустую строку при неудаче.
static func save_file() -> String:
	var n: Dictionary = Time.get_datetime_dict_from_system()
	var fname: String = "%s%04d%02d%02d_%02d%02d%02d.json" % [PREFIX, n["year"], n["month"], n["day"], n["hour"], n["minute"], n["second"]]
	var path: String = folder().path_join(fname)
	var text: String = collect()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		OS.request_permissions()
		return ""
	f.store_string(text)
	f.close()
	# проверяем, что файл действительно записался целиком
	if FileAccess.get_file_as_string(path) != text:
		return ""
	return fname


## Путь к самой новой копии в «Загрузках» или пустая строка.
static func find_latest() -> String:
	var dir := DirAccess.open(folder())
	if dir == null:
		return ""
	var best: String = ""
	for fname in dir.get_files():
		if fname.begins_with(PREFIX) and fname.ends_with(".json") and fname > best:
			best = fname
	if best == "":
		return ""
	return folder().path_join(best)


## Восстанавливает из текста копии. Возвращает число слотов или -1, если это не копия UNFR.
static func apply(text: String) -> int:
	var json := JSON.new()
	if json.parse(text.strip_edges()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return -1
	var data: Dictionary = json.data
	if str(data.get("app", "")) != "unfr" or typeof(data.get("slots")) != TYPE_DICTIONARY:
		return -1
	var count: int = 0
	var slots: Dictionary = data["slots"]
	for key in slots:
		var i: int = str(key).to_int()
		if i < 0 or i >= Game.SLOTS or typeof(slots[key]) != TYPE_DICTIONARY or not (slots[key] as Dictionary).has("room"):
			continue
		var f := FileAccess.open(Game.slot_path(i), FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(slots[key]))
			f.close()
			count += 1
	var st: Variant = data.get("settings")
	if typeof(st) == TYPE_DICTIONARY:
		for k in st:
			if not Game.settings.has(k):
				continue
			match typeof(Game.settings[k]):
				TYPE_STRING:
					Game.settings[k] = str(st[k])
				TYPE_BOOL:
					Game.settings[k] = bool(st[k])
				_:
					Game.settings[k] = int(st[k])
		Game.save_settings()
		Game.apply_settings()
	return count
