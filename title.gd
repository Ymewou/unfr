class_name Title
extends Node2D
## Титульный экран: фон — пиксельная тёмная картинка Красного Леса (title_bg.png в корне проекта).
## Меню: Продолжить / Новая игра / Сохранения (слоты) / Настройки.

const RED := Color(1.0, 0.36, 0.42)
const ROWS := [
	{"k": "music", "t": "Музыка", "type": "bool", "h": "Фоновая музыка леса."},
	{"k": "music_vol", "t": "Громкость музыки", "type": "step", "h": "Стрелки влево / вправо."},
	{"k": "sfx", "t": "Звуки", "type": "bool", "h": "Звуки меню, боя и диалогов."},
	{"k": "touch_alpha", "t": "Кнопки на экране", "type": "choice", "h": "Яркость экранных кнопок."},
	{"k": "save_new", "t": "Сохранять новые игры", "type": "bool", "h": "Выкл: новая игра не займёт слот и не сохранится."},
	{"k": "", "t": "Назад", "type": "back", "h": ""},
]
const CHOICES := ["Тусклые", "Обычные", "Яркие"]

var screen: String = "main"  # main, slots, settings
var sel: int = 0
var opts: Array = []
var t: float = 0.0
var leaves: Array = []
var bg: Texture2D = null
var view: Rect2 = Rect2(0, 0, 320, 180)
var vig: Sprite2D
# слоты
var slots_mode: String = "manage"  # manage или new
var slot_sel: int = 0
var slot_cache: Array = []
var popup_kind: String = ""
var popup_opts: Array = []
var popup_sel: int = 0
# настройки
var set_sel: int = 0


func _ready() -> void:
	if ResourceLoader.exists("res://title_bg.png"):
		var r = load("res://title_bg.png")
		bg = r as Texture2D
	vig = Sprite2D.new()
	vig.texture = Art.vignette()
	vig.centered = false
	vig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vig.z_index = 1
	add_child(vig)
	view = Game.view_rect()
	for i in 40:
		leaves.append({"p": Vector2(randf_range(-120.0, 440.0), randf() * 180.0), "v": randf_range(8.0, 24.0), "ph": randf() * TAU})
	_rebuild_opts()
	Game.fade_to(0.0, 0.5)


func _rebuild_opts() -> void:
	opts = []
	if Game.any_slot():
		opts.append("Продолжить")
	opts.append("Новая игра")
	opts.append("Сохранения")
	opts.append("Настройки")
	sel = clampi(sel, 0, opts.size() - 1)


func _refresh_slots() -> void:
	slot_cache = []
	for i in Game.SLOTS:
		slot_cache.append(Game.read_slot(i))


# ---------------------------------------------------------------- логика
func _process(delta: float) -> void:
	t += delta
	view = Game.view_rect()
	vig.position = view.position
	vig.scale = view.size / Vector2(160.0, 90.0)
	for l in leaves:
		var p: Vector2 = l["p"]
		p.y += float(l["v"]) * delta
		p.x += sin(t + float(l["ph"])) * 10.0 * delta + 4.0 * delta
		if p.y > view.end.y + 4.0:
			p.y = view.position.y - 4.0
			p.x = randf_range(view.position.x, view.end.x)
		l["p"] = p
	if not Game.busy:
		match screen:
			"main":
				_input_main()
			"slots":
				_input_slots()
			"settings":
				_input_settings()
	queue_redraw()


func _pressed(a: String) -> bool:
	return Input.is_action_just_pressed(a)


func _input_main() -> void:
	if _pressed("up") and sel > 0:
		sel -= 1
		Game.sfx("move")
	elif _pressed("down") and sel < opts.size() - 1:
		sel += 1
		Game.sfx("move")
	elif _pressed("confirm"):
		Game.sfx("select")
		match str(opts[sel]):
			"Продолжить":
				Game.busy = true
				Game.continue_slot(Game.last_slot_index())
			"Новая игра":
				_start_new()
			"Сохранения":
				_open_slots("manage")
			"Настройки":
				screen = "settings"
				set_sel = 0


func _start_new() -> void:
	if not bool(Game.settings["save_new"]):
		Game.busy = true
		Game.new_game(-1)
		return
	var e: int = Game.first_empty_slot()
	if e >= 0:
		Game.busy = true
		Game.new_game(e)
	else:
		_open_slots("new")


func _open_slots(mode: String) -> void:
	screen = "slots"
	slots_mode = mode
	slot_sel = 0
	popup_kind = ""
	_refresh_slots()


func _open_popup(kind: String, options: Array) -> void:
	popup_kind = kind
	popup_opts = options
	popup_sel = 0


func _input_slots() -> void:
	if popup_kind != "":
		_input_popup()
		return
	var max_i: int = Game.SLOTS - 1 + (1 if slots_mode == "new" else 0)
	if _pressed("up") and slot_sel > 0:
		slot_sel -= 1
		Game.sfx("move")
	elif _pressed("down") and slot_sel < max_i:
		slot_sel += 1
		Game.sfx("move")
	elif _pressed("cancel"):
		screen = "main"
		_rebuild_opts()
	elif _pressed("confirm"):
		Game.sfx("select")
		if slot_sel >= Game.SLOTS:
			Game.busy = true
			Game.new_game(-1)
			return
		var used: bool = not (slot_cache[slot_sel] as Dictionary).is_empty()
		if slots_mode == "new":
			if used:
				_open_popup("overwrite", ["Перезаписать", "Отмена"])
			else:
				Game.busy = true
				Game.new_game(slot_sel)
		elif used:
			_open_popup("action", ["Загрузить", "Удалить", "Назад"])


func _input_popup() -> void:
	if _pressed("up") and popup_sel > 0:
		popup_sel -= 1
		Game.sfx("move")
	elif _pressed("down") and popup_sel < popup_opts.size() - 1:
		popup_sel += 1
		Game.sfx("move")
	elif _pressed("cancel"):
		popup_kind = ""
	elif _pressed("confirm"):
		Game.sfx("select")
		var k: String = popup_kind
		var i: int = popup_sel
		popup_kind = ""
		match k:
			"action":
				if i == 0:
					Game.busy = true
					Game.continue_slot(slot_sel)
				elif i == 1:
					_open_popup("delete", ["Удалить", "Отмена"])
					popup_sel = 1
			"delete":
				if i == 0:
					Game.delete_slot(slot_sel)
					_refresh_slots()
					_rebuild_opts()
			"overwrite":
				if i == 0:
					Game.busy = true
					Game.new_game(slot_sel)


func _input_settings() -> void:
	if _pressed("up") and set_sel > 0:
		set_sel -= 1
		Game.sfx("move")
	elif _pressed("down") and set_sel < ROWS.size() - 1:
		set_sel += 1
		Game.sfx("move")
	elif _pressed("cancel"):
		screen = "main"
		return
	var row: Dictionary = ROWS[set_sel]
	var k: String = str(row["k"])
	var typ: String = str(row["type"])
	var dx: int = 0
	if _pressed("left"):
		dx = -1
	elif _pressed("right"):
		dx = 1
	var ok: bool = _pressed("confirm")
	var changed: bool = false
	match typ:
		"bool":
			if dx != 0 or ok:
				Game.settings[k] = not bool(Game.settings[k])
				changed = true
		"step":
			if dx != 0:
				Game.settings[k] = clampi(int(Game.settings[k]) + dx, 0, 5)
				changed = true
			elif ok:
				Game.settings[k] = (int(Game.settings[k]) + 1) % 6
				changed = true
		"choice":
			if dx != 0 or ok:
				var v2: int = int(Game.settings[k])
				if ok and dx == 0:
					dx = 1
				v2 = posmod(v2 + dx, CHOICES.size())
				Game.settings[k] = v2
				changed = true
		"back":
			if ok:
				screen = "main"
				Game.sfx("select")
	if changed:
		Game.save_settings()
		Game.apply_settings()
		Game.sfx("select")


# ---------------------------------------------------------------- рисование
func _draw() -> void:
	var f: Font = Game.font
	_draw_bg()
	for l in leaves:
		var p: Vector2 = l["p"]
		draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(0.9, 0.2, 0.25, 0.8))
	if screen == "main":
		_draw_logo(f)
		_draw_main(f)
	else:
		draw_rect(view, Color(0, 0, 0, 0.62))
		_draw_panel(Rect2(24, 12, 272, 156))
		if screen == "slots":
			_draw_slots(f)
		else:
			_draw_settings(f)
	draw_string(f, Vector2(0, 177), "v0.2  •  MIT  •  Ymewou", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.7, 0.66, 0.72, 0.7))


func _draw_bg() -> void:
	if bg != null:
		var sc: float = maxf(view.size.x / 320.0, view.size.y / 180.0)
		var sz := Vector2(320.0, 180.0) * sc
		draw_texture_rect(bg, Rect2(view.position + (view.size - sz) * 0.5, sz), false)
	else:
		Art.draw_backdrop(self, view, t, 0.0, Color(0.7, 0.55, 0.6), 110.0)
		draw_rect(Rect2(view.position.x, 110.0, view.size.x, view.size.y), Color(0.05, 0.02, 0.04))
		var tr: ImageTexture = Art.tree(1)
		var x: float = view.position.x - 10.0
		var i: int = 0
		while x < view.end.x + 10.0:
			draw_texture(tr, Vector2(x, 184.0 - tr.get_height() + (i % 3) * 4.0), Color(0.6, 0.5, 0.55))
			x += 22.0
			i += 1
	for k in 3:
		var fx: float = fmod(t * (4.0 + k) + k * 200.0, 700.0) - 200.0
		draw_set_transform(Vector2(fx, 100.0 + k * 30.0), 0.0, Vector2(5.0, 0.7))
		draw_circle(Vector2.ZERO, 40.0, Color(0.7, 0.7, 0.8, 0.05))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_logo(f: Font) -> void:
	var pulse: float = 0.5 + 0.5 * sin(t * 1.5)
	draw_string_outline(f, Vector2(0, 62), "unfr", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 42, 6, Color(0.05, 0.0, 0.02, 0.9))
	draw_string(f, Vector2(0, 62), "unfr", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 42, Color(0.95, 0.2, 0.3))
	draw_string(f, Vector2(0, 61), "unfr", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 42, Color(1.0, 0.55, 0.6, 0.25 + 0.2 * pulse))
	draw_string_outline(f, Vector2(0, 78), "К Р А С Н Ы Й   Л Е С", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 9, 3, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(0, 78), "К Р А С Н Ы Й   Л Е С", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 9, Color(0.86, 0.88, 0.96))


func _draw_main(f: Font) -> void:
	for j in opts.size():
		var s: String = str(opts[j])
		var y: float = 102.0 + j * 15.0
		var on: bool = j == sel
		var col := RED if on else Color(0.82, 0.8, 0.86)
		draw_string_outline(f, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, 4, Color(0, 0, 0, 0.85))
		draw_string(f, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, col)
		if on:
			var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_texture(Art.soul(), Vector2(160.0 - w * 0.5 - 14.0, y - 8.0))


func _draw_panel(r: Rect2) -> void:
	draw_rect(r, Color(0.03, 0.008, 0.02))
	draw_rect(r, Color.WHITE, false, 2.0)
	draw_rect(r.grow(-4.0), Color(0.42, 0.05, 0.11), false, 1.0)


func _slot_text(i: int) -> Array:
	var d: Dictionary = slot_cache[i]
	if d.is_empty():
		return ["— Пусто —", ""]
	var secs: int = int(float(d.get("playtime", 0.0)))
	var tm: String = "%d:%02d" % [floori(secs / 3600.0), floori((secs % 3600) / 60.0)]
	var st: String = str(d.get("stamp", ""))
	var when: String = ""
	if st.length() >= 16:
		when = "%s.%s %s" % [st.substr(8, 2), st.substr(5, 2), st.substr(11, 5)]
	var l1: String = "%s  LV %d  •  %s" % [str(d.get("name", Game.HERO_NAME)), int(d.get("lv", 1)), str(d.get("room_name", ""))]
	var l2: String = "HP %d/%d   Монет %d   Время %s   %s" % [int(d.get("hp", 0)), int(d.get("max_hp", 42)), int(d.get("money", 0)), tm, when]
	return [l1, l2]


func _draw_slots(f: Font) -> void:
	var head: String = "НОВАЯ ИГРА — ВЫБЕРИ СЛОТ" if slots_mode == "new" else "СОХРАНЕНИЯ"
	draw_string(f, Vector2(0, 30), head, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, Color(0.96, 0.85, 0.88))
	for i in Game.SLOTS:
		var r := Rect2(36, 38 + i * 33, 248, 29)
		var on: bool = i == slot_sel
		draw_rect(r, Color(0.36, 0.04, 0.09) if on else Color(0.10, 0.02, 0.05))
		draw_rect(r, RED if on else Color(0.5, 0.12, 0.18), false, 2.0)
		draw_string(f, Vector2(r.position.x + 8.0, r.position.y + 20.0), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, RED if on else Color(0.6, 0.3, 0.35))
		var tx: Array = _slot_text(i)
		var empty: bool = (slot_cache[i] as Dictionary).is_empty()
		draw_string(f, Vector2(r.position.x + 28.0, r.position.y + 12.0), str(tx[0]), HORIZONTAL_ALIGNMENT_LEFT, 212.0, 9, Color(0.7, 0.62, 0.66) if empty else Color.WHITE)
		draw_string(f, Vector2(r.position.x + 28.0, r.position.y + 24.0), str(tx[1]), HORIZONTAL_ALIGNMENT_LEFT, 212.0, 7, Color(0.8, 0.72, 0.76))
	if slots_mode == "new":
		var r2 := Rect2(36, 138, 248, 18)
		var on2: bool = slot_sel >= Game.SLOTS
		draw_rect(r2, Color(0.36, 0.04, 0.09) if on2 else Color(0.10, 0.02, 0.05))
		draw_rect(r2, RED if on2 else Color(0.5, 0.12, 0.18), false, 2.0)
		draw_string(f, Vector2(r2.position.x, r2.position.y + 13.0), "Играть без сохранения", HORIZONTAL_ALIGNMENT_CENTER, r2.size.x, 9, Color.WHITE if on2 else Color(0.8, 0.72, 0.76))
	draw_string(f, Vector2(0, 163), "Z — выбрать     X — назад", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.75, 0.68, 0.72))
	if popup_kind != "":
		_draw_popup(f)


func _draw_popup(f: Font) -> void:
	var title: String = ""
	match popup_kind:
		"delete":
			title = "Удалить сохранение? Это нельзя отменить."
		"overwrite":
			title = "Слот занят. Перезаписать?"
		_:
			title = "Слот %d" % (slot_sel + 1)
	var h: float = 28.0 + popup_opts.size() * 14.0
	var r := Rect2(60, 90.0 - h * 0.5 + 20.0, 200, h)
	draw_rect(Rect2(r.position.x + 2.0, r.position.y + 3.0, r.size.x, r.size.y), Color(0, 0, 0, 0.6))
	_draw_panel(r)
	draw_string(f, Vector2(r.position.x, r.position.y + 15.0), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, Color(0.96, 0.85, 0.88))
	for i in popup_opts.size():
		var on: bool = i == popup_sel
		draw_string(f, Vector2(r.position.x, r.position.y + 29.0 + i * 14.0), ("> " if on else "") + str(popup_opts[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, RED if on else Color.WHITE)


func _row_value(row: Dictionary) -> String:
	var k: String = str(row["k"])
	match str(row["type"]):
		"bool":
			return "Вкл" if bool(Game.settings[k]) else "Выкл"
		"step":
			return "<  %d%%  >" % (int(Game.settings[k]) * 20)
		"choice":
			return "<  %s  >" % str(CHOICES[clampi(int(Game.settings[k]), 0, CHOICES.size() - 1)])
	return ""


func _draw_settings(f: Font) -> void:
	draw_string(f, Vector2(0, 30), "НАСТРОЙКИ", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, Color(0.96, 0.85, 0.88))
	for i in ROWS.size():
		var row: Dictionary = ROWS[i]
		var y: float = 54.0 + i * 17.0
		var on: bool = i == set_sel
		var r := Rect2(36, y - 12.0, 248, 16)
		if on:
			draw_rect(r, Color(0.36, 0.04, 0.09))
			draw_rect(r, RED, false, 1.0)
		var tc := Color.WHITE if on else Color(0.82, 0.78, 0.82)
		if str(row["type"]) == "back":
			draw_string(f, Vector2(36, y), str(row["t"]), HORIZONTAL_ALIGNMENT_CENTER, 248.0, 10, RED if on else tc)
		else:
			draw_string(f, Vector2(44, y), str(row["t"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tc)
			var val: String = _row_value(row)
			var vc: Color = RED if on else Color(0.9, 0.6, 0.64)
			if str(row["type"]) == "bool" and not bool(Game.settings[str(row["k"])]):
				vc = Color(0.6, 0.5, 0.55)
			draw_string(f, Vector2(44, y), val, HORIZONTAL_ALIGNMENT_RIGHT, 232.0, 10, vc)
	var hint: String = str((ROWS[set_sel] as Dictionary)["h"])
	draw_string(f, Vector2(0, 156), hint, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.8, 0.72, 0.76))
	draw_string(f, Vector2(0, 166), "Z / стрелки — изменить     X — назад", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.75, 0.68, 0.72))
