extends Node
## Глобальное состояние игры: HP, монеты, еда, флаги, диалоги, звук, музыка, слоты сохранений, настройки.
## Подключён как автозагрузка "Game" (см. project.godot).

const HERO_NAME := "Эйра"
const W := 320
const H := 180
const SLOTS := 8
const SETTINGS_PATH := "user://settings.json"
const OLD_SAVE_PATH := "user://save.json"

# Еда восстанавливает HP. Цена — в монетах.
const ITEMS := {
	"tea": {"name": "Травяной чай", "heal": 8, "price": 5},
	"soup": {"name": "Грибной суп", "heal": 15, "price": 9},
	"pie": {"name": "Ягодный пирог", "heal": 25, "price": 16},
	"stew": {"name": "Грибное рагу", "heal": 20, "price": 12},
	"bread": {"name": "Каменный хлеб", "heal": 32, "price": 22},
	"brew": {"name": "Горячий взвар", "heal": 28, "price": 16},
	"honey": {"name": "Медовая лепёшка", "heal": 24, "price": 14},
	"crystal": {"name": "Кристальный чай", "heal": 40, "price": 28},
}

var max_hp: int = 42
var hp: int = 42
var lv: int = 1
var money: int = 0
var items: Dictionary = {"tea": 1}
var flags: Dictionary = {}
var room: String = "glade"
var spawn: Vector2 = Vector2(60, 100)
var save_room: String = "glade"
var save_spawn: Vector2 = Vector2(60, 100)
var slot: int = -1  # текущий слот сохранения; -1 — игра без сохранения
var playtime: float = 0.0
var busy: bool = false
var training: bool = false  # режим тренировки: прогресс не сохраняется
var _bak: Dictionary = {}

var settings: Dictionary = {
	"music": true, "music_vol": 3, "sfx": true,
	"lang": "en", "touch_alpha": 1, "save_new": true, "last_slot": -1,
}

var stage: Node2D
var screen_root: Node2D
var ui_root: Node2D
var dialog: DialogBox
var fade: ColorRect
var touch: TouchControls
var ui_theme: Theme
var font: Font
var current: Node = null
var music_player: AudioStreamPlayer

var _sfx: Dictionary = {}
var _players: Array = []
var _pi: int = 0
var _tracks_raw: Dictionary = {}
var _track_cache: Dictionary = {}
var current_track: String = ""
var want_track: String = ""
var room_track: String = "forest"
var revive_pending: bool = false


func _ready() -> void:
	Engine.max_fps = 60  # меньше нагрев и расход батареи на экранах 90/120 Гц
	# 1. Самое важное: ввод, сцена и экранные кнопки.
	_setup_inputs()
	_setup_theme()
	stage = Node2D.new()
	add_child(stage)
	screen_root = Node2D.new()
	stage.add_child(screen_root)
	ui_root = Node2D.new()
	ui_root.z_index = 100
	stage.add_child(ui_root)
	dialog = DialogBox.new()
	ui_root.add_child(dialog)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.position = Vector2(-400, -400)
	fade.size = Vector2(1120, 980)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(fade)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	touch = TouchControls.new()
	layer.add_child(touch)
	get_viewport().size_changed.connect(_on_resize)
	_on_resize()
	start_title.call_deferred()
	# 2. Всё остальное — после запуска титульного экрана.
	_load_settings()
	_setup_audio()
	_migrate_old_save()
	apply_settings()
	_load_audio_data()


func _process(delta: float) -> void:
	if current is World:
		playtime += delta


## Видимая область экрана в координатах игры (может быть шире 320x180).
func view_rect() -> Rect2:
	return Rect2(-stage.position, get_viewport().get_visible_rect().size)


func _on_resize() -> void:
	var sz: Vector2 = get_viewport().get_visible_rect().size
	stage.position = ((sz - Vector2(W, H)) * 0.5).floor()


# ---------------------------------------------------------------- ввод
func _setup_inputs() -> void:
	var map := {
		"confirm": [KEY_Z, KEY_ENTER, KEY_SPACE],
		"cancel": [KEY_X, KEY_SHIFT, KEY_BACKSPACE],
		"menu": [KEY_C, KEY_CTRL],
		"left": [KEY_LEFT, KEY_A],
		"right": [KEY_RIGHT, KEY_D],
		"up": [KEY_UP, KEY_W],
		"down": [KEY_DOWN, KEY_S],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = int(k) as Key
			InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- тема и шрифт
func _setup_theme() -> void:
	font = ThemeDB.fallback_font
	ui_theme = Theme.new()
	# Хочешь пиксельный шрифт? Положи TTF в assets/fonts/pixel.ttf — он подхватится сам.
	var p: String = "res://assets/fonts/pixel.ttf"
	if ResourceLoader.exists(p):
		var f = load(p)
		if f is Font:
			font = f
			ui_theme.default_font = f


# ---------------------------------------------------------------- настройки
func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	for k in d:
		if settings.has(k):
			if typeof(settings[k]) == TYPE_STRING:
				settings[k] = str(d[k])
			elif typeof(settings[k]) == TYPE_BOOL:
				settings[k] = bool(d[k])
			else:
				settings[k] = int(d[k])


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))
		f.flush()
		f.close()


func apply_settings() -> void:
	if touch != null:
		var arr: Array = [0.55, 1.0, 1.7]
		touch.set("alpha_k", float(arr[clampi(int(settings["touch_alpha"]), 0, 2)]))
	_apply_music()


# ---------------------------------------------------------------- звук и музыка
## Эффекты и мелодии запечены заранее (sfx_data.gd, music_data.gd) и подгружаются уже после
## появления меню, чтобы запуск оставался мгновенным.
func _setup_audio() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	music_player = AudioStreamPlayer.new()
	add_child(music_player)


func _load_audio_data() -> void:
	await get_tree().create_timer(0.35).timeout
	var sd = load("res://scripts/sfx_data.gd")
	if sd != null:
		var consts: Dictionary = sd.get_script_constant_map()
		var d: Dictionary = consts.get("SFX", {})
		for k in d:
			_sfx[k] = _wav(Marshalls.base64_to_raw(str(d[k])), 11025, false)
	await get_tree().create_timer(0.4).timeout
	var md = load("res://scripts/music_data.gd")
	if md != null:
		var mc: Dictionary = md.get_script_constant_map()
		_tracks_raw = mc.get("TRACKS", {}).duplicate()
	var md2 = load("res://scripts/music2_data.gd")
	if md2 != null:
		var mc2: Dictionary = md2.get_script_constant_map()
		var extra: Dictionary = mc2.get("TRACKS", {})
		for k in extra:
			_tracks_raw[k] = extra[k]
	if want_track != "":
		play_track(want_track)


func _wav(data: PackedByteArray, rate: int, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = rate
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size()
	return w


## Включает музыкальную петлю: title, forest, dark, camp, boss, tension, fog. Пустая строка — тишина.
func play_track(n: String) -> void:
	want_track = n
	if music_player == null:
		return
	if n == "":
		music_player.stop()
		current_track = ""
		return
	if _tracks_raw.is_empty():
		return
	if n == current_track and music_player.stream != null:
		_apply_music()
		return
	if not _track_cache.has(n):
		if not _tracks_raw.has(n):
			return
		_track_cache[n] = _wav(Marshalls.base64_to_raw(str(_tracks_raw[n])), 8000, true)
	music_player.stop()
	music_player.stream = _track_cache[n]
	current_track = n
	_apply_music()


func _apply_music() -> void:
	if music_player == null or music_player.stream == null:
		return
	var vol: float = float(int(settings["music_vol"])) / 5.0
	music_player.volume_db = linear_to_db(maxf(vol * 0.55, 0.0001))
	if bool(settings["music"]) and vol > 0.0:
		if not music_player.playing:
			music_player.play()
	else:
		music_player.stop()


func sfx(n: String) -> void:
	if not bool(settings["sfx"]) or not _sfx.has(n) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_pi]
	_pi = (_pi + 1) % _players.size()
	p.stream = _sfx[n]
	p.pitch_scale = randf_range(0.94, 1.06) if (n == "blip" or n == "move") else 1.0
	p.volume_db = -4.0
	p.play()


# ---------------------------------------------------------------- диалоги
func say(lines: Array, who: String = "") -> void:
	await dialog.say(lines, who)


func ask(prompt: String, options: Array, who: String = "") -> int:
	var r: int = await dialog.ask(prompt, options, who)
	return r


## Снимает блокировку управления с небольшой задержкой (чтобы нажатие Z не сработало дважды).
func unlock() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	busy = false


func fade_to(a: float, t: float = 0.25) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, t)
	await tw.finished


# ---------------------------------------------------------------- экраны
func set_screen(node: Node) -> void:
	if current != null:
		current.queue_free()
	current = node
	screen_root.add_child(node)


func start_title() -> void:
	busy = false
	set_screen(Title.new())


## slot_idx: номер слота (0..2) или -1 — играть без сохранения.
func new_game(slot_idx: int) -> void:
	flags = {}
	items = {"tea": 1}
	lv = 1
	max_hp = 42
	hp = max_hp
	money = 0
	playtime = 0.0
	slot = slot_idx
	save_room = "glade"
	save_spawn = Vector2(60, 100)
	if slot >= 0:
		_write_slot(slot, "glade", save_spawn)
		settings["last_slot"] = slot
		save_settings()
	busy = true
	await fade_to(1.0, 0.4)
	goto_room("glade", Vector2(60, 100))


func continue_slot(i: int) -> void:
	var d: Dictionary = read_slot(i)
	if d.is_empty():
		busy = false
		return
	max_hp = int(d.get("max_hp", 42))
	hp = int(d.get("hp", max_hp))
	money = int(d.get("money", 0))
	lv = int(d.get("lv", 1))
	playtime = float(d.get("playtime", 0.0))
	items = {}
	var it: Dictionary = d.get("items", {})
	for k in it:
		items[k] = int(it[k])
	flags = d.get("flags", {})
	save_room = str(d.get("room", "glade"))
	var sp: Array = d.get("spawn", [60, 100])
	save_spawn = Vector2(float(sp[0]), float(sp[1]))
	slot = i
	settings["last_slot"] = i
	save_settings()
	busy = true
	await fade_to(1.0, 0.4)
	goto_room(save_room, save_spawn)


func goto_room(id: String, sp: Vector2) -> void:
	room = id
	spawn = sp
	set_screen(World.new())


## Запускает бой. Результат: 0 — пощада, 1 — победа в бою, 2 — поражение, 3 — сценарный конец (Хейн).
func start_battle(boss_id: String) -> int:
	var world: CanvasItem = current as CanvasItem
	await fade_to(1.0, 0.35)
	world.visible = false
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var b := Battle.new()
	b.boss_id = boss_id
	screen_root.add_child(b)
	await fade_to(0.0, 0.35)
	var res: int = await b.finished
	await fade_to(1.0, 0.35)
	b.queue_free()
	if res == 2:
		await game_over()
		return res
	world.visible = true
	world.process_mode = Node.PROCESS_MODE_INHERIT
	play_track(room_track)
	await fade_to(0.0, 0.35)
	return res


## Смерть: бордовое сердце ломается пополам (см. heart_break.gd), затем возрождение у последнего сохранения.
func heart_break(pos: Vector2) -> void:
	var hb := HeartBreak.new()
	hb.heart_pos = pos
	ui_root.add_child(hb)
	await hb.play()
	fade.color.a = 1.0
	hb.queue_free()


func game_over() -> void:
	busy = true
	fade.color.a = 1.0
	if current != null:
		current.queue_free()
		current = null
	hp = max_hp
	revive_pending = true
	goto_room(save_room, save_spawn)


## Повышает уровень после босса: +4 к максимуму HP и полное лечение.
func level_up() -> void:
	lv += 1
	max_hp += 4
	hp = max_hp
	sfx("heal")


func to_title() -> void:
	busy = true
	await fade_to(1.0, 0.35)
	start_title()


# ---------------------------------------------------------------- тренировка и обучение
func _backup_stats() -> void:
	_bak = {"hp": hp, "max_hp": max_hp, "lv": lv, "money": money, "items": items.duplicate(), "flags": flags.duplicate(), "slot": slot}


func _restore_stats() -> void:
	if _bak.is_empty():
		return
	hp = int(_bak["hp"])
	max_hp = int(_bak["max_hp"])
	lv = int(_bak["lv"])
	money = int(_bak["money"])
	items = (_bak["items"] as Dictionary).duplicate()
	flags = (_bak["flags"] as Dictionary).duplicate()
	slot = int(_bak["slot"])
	_bak = {}


func _enter_training() -> void:
	_backup_stats()
	training = true
	lv = 1
	max_hp = 60
	hp = 60
	money = 0
	items = {"tea": 3, "stew": 2}
	flags = {}
	slot = -1


## Тренировочный бой с любым боссом: без наград, без сохранений, смерть не страшна.
func start_training(boss_id: String) -> void:
	busy = true
	_enter_training()
	await fade_to(1.0, 0.3)
	var b := Battle.new()
	b.boss_id = boss_id
	b.training = true
	set_screen(b)
	await fade_to(0.0, 0.3)
	await b.finished
	await end_training()


func start_tutorial() -> void:
	busy = true
	_enter_training()
	await fade_to(1.0, 0.3)
	set_screen(Tutorial.new())


func end_training() -> void:
	busy = true
	await fade_to(1.0, 0.35)
	training = false
	_restore_stats()
	start_title()


# ---------------------------------------------------------------- еда и меню
func eat(id: String) -> int:
	if int(items.get(id, 0)) <= 0:
		return 0
	items[id] = int(items[id]) - 1
	var before: int = hp
	hp = mini(max_hp, hp + int(ITEMS[id]["heal"]))
	sfx("heal")
	return hp - before


## Меню паузы (кнопка C). pos — где стоит героиня (для сохранения при выходе в меню).
func open_menu(pos: Vector2) -> void:
	if busy:
		return
	busy = true
	sfx("open")
	while true:
		var head: String = Loc.t("%s  LV %d  HP %d/%d  Монет: %d") % [Loc.t(HERO_NAME), lv, hp, max_hp, money]
		var music_on: bool = bool(settings["music"])
		var opts: Array = ["Еда", "Музыка: вкл" if music_on else "Музыка: выкл", "В главное меню", "Закрыть"]
		var c: int = await dialog.ask(head, opts)
		if c == 0:
			await _food_menu()
		elif c == 1:
			settings["music"] = not music_on
			save_settings()
			_apply_music()
		elif c == 2:
			if await _quit_to_title(pos):
				return
		else:
			break
	unlock()


## Выход в главное меню с вопросом о сохранении. Возвращает true, если выход состоялся.
func _quit_to_title(pos: Vector2) -> bool:
	var sure: int = await dialog.ask("Выйти в главное меню?", ["Да", "Нет"])
	if sure != 0:
		return false
	if training:
		await end_training()
		return true
	var opts: Array = []
	var acts: Array = []
	if slot >= 0:
		opts.append(Loc.t("В текущий слот (%d)") % (slot + 1))
		acts.append("cur")
	opts.append("Выбрать слот...")
	acts.append("pick")
	opts.append("Не сохранять")
	acts.append("no")
	opts.append("Назад")
	acts.append("back")
	var c: int = await dialog.ask("Сохранить игру перед выходом?", opts)
	if c < 0 or c >= acts.size():
		return false
	match str(acts[c]):
		"cur":
			save_game(room, pos)
			sfx("heal")
		"pick":
			var s: int = await pick_slot("Куда сохранить?")
			if s < 0:
				return false
			slot = s
			settings["last_slot"] = s
			save_settings()
			save_game(room, pos)
			sfx("heal")
		"back":
			return false
	await to_title()
	return true


func _food_menu() -> void:
	var page: int = 0
	while true:
		var ids: Array = []
		for id in items:
			if int(items[id]) > 0:
				ids.append(str(id))
		if ids.is_empty():
			await dialog.say(["* У тебя нет еды."])
			return
		var pages: int = int(ceil(ids.size() / 4.0))
		page = clampi(page, 0, pages - 1)
		var shown: Array = ids.slice(page * 4, page * 4 + 4)
		var names: Array = []
		for id2 in shown:
			names.append("%s x%d" % [Loc.t(ITEMS[id2]["name"]), int(items[id2])])
		if pages > 1:
			names.append(Loc.t("Ещё (%d/%d)") % [page + 1, pages])
		names.append("Назад")
		var s: int = await dialog.ask("Съесть что?", names)
		if s >= 0 and s < shown.size():
			var iid: String = str(shown[s])
			var healed: int = eat(iid)
			await dialog.say([Loc.t("* Ты съела: %s. Восстановлено HP: %d.") % [Loc.t(ITEMS[iid]["name"]), healed]])
			return
		if pages > 1 and s == shown.size():
			page = (page + 1) % pages
			continue
		return


# ---------------------------------------------------------------- слоты сохранений
func slot_path(i: int) -> String:
	return "user://save_%d.json" % (i + 1)


func read_slot(i: int) -> Dictionary:
	var p: String = slot_path(i)
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = parsed
	return d


func slot_used(i: int) -> bool:
	return not read_slot(i).is_empty()


func any_slot() -> bool:
	for i in SLOTS:
		if slot_used(i):
			return true
	return false


func first_empty_slot() -> int:
	for i in SLOTS:
		if not slot_used(i):
			return i
	return -1


## Слот для кнопки «Продолжить»: последний сыгранный, иначе самый свежий.
func last_slot_index() -> int:
	var ls: int = int(settings["last_slot"])
	if ls >= 0 and ls < SLOTS and slot_used(ls):
		return ls
	var best: int = -1
	var best_stamp: String = ""
	for i in SLOTS:
		var d: Dictionary = read_slot(i)
		if not d.is_empty() and str(d.get("stamp", "")) >= best_stamp:
			best = i
			best_stamp = str(d.get("stamp", ""))
	return best


func delete_slot(i: int) -> void:
	if FileAccess.file_exists(slot_path(i)):
		DirAccess.remove_absolute(slot_path(i))
	if int(settings["last_slot"]) == i:
		settings["last_slot"] = -1
		save_settings()
	if slot == i:
		slot = -1


func _write_slot(i: int, r: String, p: Vector2) -> void:
	var d := {
		"name": HERO_NAME, "lv": lv, "hp": hp, "max_hp": max_hp, "money": money,
		"items": items, "flags": flags, "room": r, "room_name": Rooms.room_name(r),
		"spawn": [p.x, p.y], "playtime": playtime,
		"stamp": Time.get_datetime_string_from_system(false, true),
	}
	var f := FileAccess.open(slot_path(i), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.flush()
		f.close()


## Сохраняет игру в текущий слот. Возвращает false, если игра идёт без сохранения.
func save_game(r: String, p: Vector2) -> bool:
	if training:
		return false
	save_room = r
	save_spawn = p
	if slot < 0:
		return false
	_write_slot(slot, r, p)
	return true


## Сохраняет прямо сейчас (вызывается при сворачивании и закрытии приложения).
func autosave_now() -> void:
	# не во время боя и катсцен: иначе сохранится половина события и HP посреди схватки
	if training or slot < 0 or busy:
		return
	if current is World:
		save_game(room, (current as World).pos)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		autosave_now()


## Две строки описания слота для меню: [заголовок, подробности].
func slot_summary(d: Dictionary) -> Array:
	if d.is_empty():
		return ["— Пусто —", ""]
	var secs: int = int(float(d.get("playtime", 0.0)))
	var tm: String = "%d:%02d" % [floori(secs / 3600.0), floori((secs % 3600) / 60.0)]
	var st: String = str(d.get("stamp", ""))
	var when: String = ""
	if st.length() >= 16:
		when = "%s.%s %s" % [st.substr(8, 2), st.substr(5, 2), st.substr(11, 5)]
	var l1: String = "%s  LV %d  •  %s" % [Loc.t(str(d.get("name", HERO_NAME))), int(d.get("lv", 1)), Loc.t(str(d.get("room_name", "")))]
	var l2: String = Loc.t("HP %d/%d   Монет %d   Время %s   %s") % [int(d.get("hp", 0)), int(d.get("max_hp", 42)), int(d.get("money", 0)), tm, when]
	return [l1, l2]


## Окно выбора слота. Возвращает номер слота или -1, если игрок отменил.
func pick_slot(ttl: String) -> int:
	var p := SlotPicker.new()
	ui_root.add_child(p)
	p.start(ttl, maxi(slot, 0))
	var r: int = await p.chosen
	p.queue_free()
	return r


## Переносит сохранение из версии 0.1 (user://save.json) в слот 1.
func _migrate_old_save() -> void:
	if not FileAccess.file_exists(OLD_SAVE_PATH) or slot_used(0):
		return
	var f := FileAccess.open(OLD_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		var d: Dictionary = parsed
		d["stamp"] = Time.get_datetime_string_from_system(false, true)
		d["room_name"] = Rooms.room_name(str(d.get("room", "glade")))
		var out := FileAccess.open(slot_path(0), FileAccess.WRITE)
		if out != null:
			out.store_string(JSON.stringify(d))
	DirAccess.remove_absolute(OLD_SAVE_PATH)


## Кнопка «назад» Android: не закрывает игру посреди прохождения.
func _on_back() -> void:
	var at_title: bool = current is Title and str(current.get("screen")) == "main"
	if at_title:
		get_tree().quit()
		return
	var action: String = "menu" if (current is World and not busy) else "cancel"
	Input.action_press(action)
	await get_tree().create_timer(0.08).timeout
	Input.action_release(action)
