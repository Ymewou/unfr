class_name Title
extends Node2D
## Титульный экран: фон-пейзаж с лёгкой анимацией (ветер, облака, туман, блики на озере),
## логотип с качающимися листьями, орнаментное меню. Экраны: Продолжить / Новая игра / Сохранения / Настройки.

const ROWS := [
	{"k": "lang", "t": "Язык / Language", "type": "lang", "h": "Переключает язык всей игры."},
	{"k": "music", "t": "Музыка", "type": "bool", "h": "Фоновая музыка леса."},
	{"k": "music_vol", "t": "Громкость музыки", "type": "step", "h": "Стрелки влево / вправо."},
	{"k": "sfx", "t": "Звуки", "type": "bool", "h": "Звуки меню, боя и диалогов."},
	{"k": "touch_alpha", "t": "Кнопки на экране", "type": "choice", "h": "Яркость экранных кнопок."},
	{"k": "save_new", "t": "Сохранять новые игры", "type": "bool", "h": "Выкл: новая игра не займёт слот и не сохранится."},
	{"k": "", "t": "Копия (для тестеров)", "type": "page", "h": "Сохранить весь прогресс в файл и вернуть его."},
	{"k": "", "t": "Назад", "type": "back", "h": ""},
]
const CHOICES := ["Тусклые", "Обычные", "Яркие"]

var screen: String = "main"  # main, slots, settings
var sel: int = 0
var opts: Array = []
var t: float = 0.0
var leaves: Array = []
var view: Rect2 = Rect2(0, 0, 320, 180)
var vig: Sprite2D
var bg: Texture2D = null
# слоты
var slots_mode: String = "manage"  # manage или new
var slot_sel: int = 0
var slot_cache: Array = []
var popup_kind: String = ""
var popup_opts: Array = []
var popup_sel: int = 0
# настройки
var set_sel: int = 0
# тренировка
var sel_tr: int = 0
# копия прогресса
var sel_bk: int = 0
var bk_msg: String = ""
var bk_ask: bool = false
const BK_ROWS := ["Скачать копию на телефон", "Вставить копию из файла", "Скопировать копию текстом", "Вставить копию из буфера", "Назад"]
var TRAIN_BOSSES: Array = Bosses.training_list()
var tr_top: int = 0


func _ready() -> void:
	bg = Art.tex("jpg_menu_bg")
	vig = Sprite2D.new()
	vig.texture = Art.vignette()
	vig.centered = false
	vig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vig.z_index = 1
	add_child(vig)
	view = Game.view_rect()
	for i in 36:
		leaves.append({"p": Vector2(randf_range(-120.0, 440.0), randf() * 180.0), "v": randf_range(8.0, 22.0), "ph": randf() * TAU, "c": randi() % 3})
	_rebuild_opts()
	Game.play_track("title")
	Game.fade_to(0.0, 0.5)


func _rebuild_opts() -> void:
	opts = []
	if Game.any_slot():
		opts.append("Продолжить")
	opts.append("Новая игра")
	opts.append("Тренировка")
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
		p.x += (sin(t * 0.9 + float(l["ph"])) * 12.0 + 8.0) * delta
		if p.y > view.end.y + 4.0:
			p.y = view.position.y - 4.0
			p.x = randf_range(view.position.x - 20.0, view.end.x)
		if p.x > view.end.x + 4.0:
			p.x = view.position.x - 4.0
		l["p"] = p
	if not Game.busy:
		match screen:
			"main":
				_input_main()
			"training":
				_input_training()
			"slots":
				_input_slots()
			"settings":
				_input_settings()
			"backup":
				_input_backup()
	queue_redraw()


func _pressed(a: String) -> bool:
	return Input.is_action_just_pressed(a)


func _input_training() -> void:
	var n: int = TRAIN_BOSSES.size() + 2
	if _pressed("up") and sel_tr > 0:
		sel_tr -= 1
		Game.sfx("move")
	elif _pressed("down") and sel_tr < n - 1:
		sel_tr += 1
		Game.sfx("move")
	elif _pressed("cancel"):
		Game.sfx("back")
		screen = "main"
	elif _pressed("confirm"):
		Game.sfx("select")
		if sel_tr == 0:
			Game.busy = true
			Game.start_tutorial()
		elif sel_tr <= TRAIN_BOSSES.size():
			Game.busy = true
			Game.start_training(str(TRAIN_BOSSES[sel_tr - 1][0]))
		else:
			screen = "main"


func _draw_training(f: Font) -> void:
	UIKit.frame(self, Rect2(24, 12, 272, 156))
	draw_string(f, Vector2(0, 30), Loc.t(str("ТРЕНИРОВКА")), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, ROSE_LIGHT)
	UIKit.rule(self, 96.0, 224.0, 35.0)
	var labels: Array = [["Обучение", "С нуля: как играть"]]
	for b in TRAIN_BOSSES:
		labels.append([str(b[1]), "Без наград и сохранений"])
	labels.append(["Назад", ""])
	var vis: int = 6
	var top: int = clampi(sel_tr - vis + 1, 0, maxi(0, labels.size() - vis))
	for k in vis:
		var i: int = top + k
		if i >= labels.size():
			break
		var r := Rect2(36, 40 + k * 20, 248, 18)
		var on: bool = i == sel_tr
		UIKit.plate(self, r, on, 1.0, t)
		draw_string(f, Vector2(r.position.x + 14.0, r.position.y + 12.0), Loc.t(str(str(labels[i][0]))), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ROSE_LIGHT if on else Color.WHITE)
		if str(labels[i][1]) != "":
			draw_string(f, Vector2(r.position.x + 12.0, r.position.y + 12.0), Loc.t(str(str(labels[i][1]))), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 26.0, 7, Color(0.85, 0.7, 0.78))
	if top > 0:
		UIKit.diamond(self, Vector2(160, 37), 2.5, ROSE_LIGHT)
	if top + vis < labels.size():
		UIKit.diamond(self, Vector2(160, 162), 2.5, ROSE_LIGHT)
	draw_string(f, Vector2(0, 166), Loc.t(str("Z — начать     X — назад")), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.85, 0.7, 0.78))


func _input_backup() -> void:
	if _pressed("up") or _pressed("down"):
		sel_bk = posmod(sel_bk + (1 if _pressed("down") else -1), BK_ROWS.size())
		bk_ask = false
		Game.sfx("move")
		return
	if _pressed("cancel"):
		Game.sfx("back")
		screen = "settings"
		return
	if not _pressed("confirm"):
		return
	Game.sfx("select")
	match sel_bk:
		0:
			var fname: String = Backup.save_file()
			if fname == "":
				bk_msg = Loc.t("Не получилось. Разреши доступ к файлам и нажми ещё раз.")
			else:
				bk_msg = Loc.t("Сохранено в «Загрузки»:") + "\n" + fname
				Game.sfx("heal")
		1, 3:
			# восстановление заменяет слоты, поэтому просим подтвердить вторым нажатием
			if not bk_ask:
				bk_ask = true
				bk_msg = Loc.t("Слоты из копии заменят текущие. Нажми Z ещё раз.")
				return
			bk_ask = false
			var text: String = ""
			if sel_bk == 3:
				text = DisplayServer.clipboard_get()
			else:
				var path: String = Backup.find_latest()
				if path != "":
					text = FileAccess.get_file_as_string(path)
				if text == "":
					OS.request_permissions()
					bk_msg = Loc.t("Копия не найдена. Разреши «доступ ко всем файлам» и повтори.")
					return
			var n: int = Backup.apply(text)
			if n < 0:
				bk_msg = Loc.t("Это не копия UNFR.")
			else:
				bk_msg = Loc.t("Готово! Восстановлено слотов: %d") % n
				_rebuild_opts()
				Game.sfx("heal")
		2:
			DisplayServer.clipboard_set(Backup.collect())
			bk_msg = Loc.t("Скопировано. Вставь в заметки и сохрани.")
		_:
			screen = "settings"


func _draw_backup(f: Font) -> void:
	UIKit.frame(self, Rect2(24, 12, 272, 156))
	draw_string(f, Vector2(0, 30), Loc.t("КОПИЯ ПРОГРЕССА"), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, ROSE_LIGHT)
	UIKit.rule(self, 96.0, 224.0, 35.0)
	for i in BK_ROWS.size():
		var r := Rect2(40, 40 + i * 18, 240, 16)
		var on: bool = i == sel_bk
		UIKit.plate(self, r, on, 1.0, t)
		draw_string(f, Vector2(r.position.x, r.position.y + 11.0), Loc.t(str(BK_ROWS[i])), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 9, ROSE_LIGHT if on else Color.WHITE)
	draw_multiline_string(f, Vector2(34, 141), bk_msg, HORIZONTAL_ALIGNMENT_CENTER, 252.0, 7, 3, Color(1.0, 0.85, 0.9))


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
			"Тренировка":
				screen = "training"
				sel_tr = 0
				Game.sfx("open")
			"Сохранения":
				_open_slots("manage")
			"Настройки":
				screen = "settings"
				set_sel = 0
				Game.sfx("open")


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
	Game.sfx("open")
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
		Game.sfx("back")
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
		Game.sfx("back")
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
		Game.sfx("back")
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
		"page":
			if ok:
				screen = "backup"
				sel_bk = 0
				bk_msg = ""
				bk_ask = false
				Game.sfx("open")
		"lang":
			if dx != 0 or ok:
				Game.settings[k] = "ru" if str(Game.settings[k]) == "en" else "en"
				changed = true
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
				Game.settings[k] = posmod(v2 + dx, CHOICES.size())
				changed = true
		"back":
			if ok:
				Game.sfx("back")
				screen = "main"
	if changed:
		Game.save_settings()
		Game.apply_settings()
		Game.sfx("select")


# ---------------------------------------------------------------- рисование
const LOGO := {
	"text": [24, 1], "branch": [1, 5], "leaf1": [178, 35], "leaf2": [172, 50],
}
const ROSE := Color(0.93, 0.36, 0.5)
const ROSE_LIGHT := Color(1.0, 0.62, 0.72)


func _draw() -> void:
	var f: Font = Game.font
	_draw_bg()
	_draw_atmosphere()
	if screen == "main":
		_draw_logo()
		_draw_main(f)
	else:
		draw_rect(view, Color(0, 0, 0, 0.55))
		if screen == "slots":
			_draw_slots(f)
		elif screen == "backup":
			_draw_backup(f)
		elif screen == "training":
			_draw_training(f)
		else:
			_draw_settings(f)
	_draw_footer(f)


func _draw_bg() -> void:
	var sc: float = maxf(view.size.x / 400.0, view.size.y / 225.0) * 1.04
	var sz := Vector2(400.0, 225.0) * sc
	var drift := Vector2(sin(t * 0.11) * 3.0, cos(t * 0.09) * 1.6)
	draw_texture_rect(bg, Rect2(view.position + (view.size - sz) * 0.5 + drift, sz), false)
	# облака плывут по небу
	var sky: ImageTexture = Art.sky_tex()
	var sx: float = -fmod(t * 5.0, 512.0) - 512.0
	while sx < view.end.x:
		if sx + 512.0 > view.position.x:
			draw_texture_rect(sky, Rect2(sx, view.position.y - 20.0, 512.0, 192.0), false, Color(1.0, 0.45, 0.62, 0.14))
		sx += 512.0
	# блики на озере
	var lake := Rect2(view.position.x + view.size.x * 0.62, view.position.y + view.size.y * 0.745, view.size.x * 0.3, view.size.y * 0.12)
	for i in 14:
		var px: float = lake.position.x + fmod(float(i) * 23.0 + t * (4.0 + float(i % 4)), lake.size.x)
		var py: float = lake.position.y + float((i * 7) % int(lake.size.y))
		draw_rect(Rect2(px, py, 8.0 + float(i % 3) * 3.0, 1.0), Color(1.0, 0.7, 0.8, 0.18 + 0.12 * sin(t * 2.0 + float(i))))


func _draw_atmosphere() -> void:
	for k in 4:
		var fx: float = fmod(t * (3.0 + k) + k * 200.0, 760.0) - 220.0
		draw_set_transform(Vector2(fx, view.position.y + view.size.y * (0.52 + 0.1 * k)), 0.0, Vector2(5.5, 0.7))
		draw_circle(Vector2.ZERO, 40.0, Color(0.9, 0.55, 0.7, 0.045))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for l in leaves:
		var p: Vector2 = l["p"]
		draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(0.9, 0.2, 0.3, 0.75))
	for i in 10:
		var ph: float = fmod(t * 0.12 + float(i) * 0.1, 1.0)
		var ex: float = view.position.x + fmod(float(i) * 83.0 + sin(t * 0.7 + float(i)) * 12.0, view.size.x)
		draw_rect(Rect2(ex, view.end.y - ph * view.size.y * 0.6, 1, 1), Color(1.0, 0.6, 0.7, (1.0 - ph) * 0.6))


func _draw_logo() -> void:
	var ox: float = 64.0
	var oy: float = 9.0 + roundf(sin(t * 1.1))
	var pulse: float = 0.5 + 0.5 * sin(t * 1.4)
	draw_set_transform(Vector2(160.0, oy + 32.0), 0.0, Vector2(3.2, 0.7))
	draw_circle(Vector2.ZERO, 30.0, Color(0.95, 0.3, 0.5, 0.07 + 0.04 * pulse))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tt: ImageTexture = Art.tex("logo_text")
	draw_texture(tt, Vector2(ox + float(LOGO["text"][0]), oy + float(LOGO["text"][1])))
	# ветка качается от ветра (строка за строкой — пиксель-арт остаётся чётким)
	var bt: ImageTexture = Art.tex("logo_branch")
	var bh: int = bt.get_height()
	for y in bh:
		var amp: float = 1.0 - float(y) / float(bh)
		var sh: float = roundf(sin(t * 1.7 + float(y) * 0.2) * 2.4 * amp)
		draw_texture_rect_region(bt, Rect2(ox + float(LOGO["branch"][0]) + sh, oy + float(LOGO["branch"][1]) + float(y), bt.get_width(), 1.0), Rect2(0, y, bt.get_width(), 1))
	# листики покачиваются
	var l1: ImageTexture = Art.tex("logo_leaf1")
	var l2: ImageTexture = Art.tex("logo_leaf2")
	draw_texture(l1, Vector2(ox + float(LOGO["leaf1"][0]) + roundf(sin(t * 1.9) * 1.5), oy + float(LOGO["leaf1"][1]) + roundf(sin(t * 1.3 + 1.0))))
	draw_texture(l2, Vector2(ox + float(LOGO["leaf2"][0]) + roundf(sin(t * 2.3 + 2.0) * 1.5), oy + float(LOGO["leaf2"][1]) + roundf(sin(t * 1.6 + 0.5))))


func _draw_main(f: Font) -> void:
	for j in opts.size():
		var s: String = str(opts[j])
		var y: float = 92.0 + j * 17.0
		var on: bool = j == sel
		var r := Rect2(72, y - 9.0, 176, 16)
		UIKit.plate(self, r, on, 1.0, t)
		draw_string_outline(f, Vector2(0, y + 2.0), Loc.t(str(s)), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, 4, Color(0, 0, 0, 0.8))
		draw_string(f, Vector2(0, y + 2.0), Loc.t(str(s)), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, ROSE_LIGHT if on else Color(0.88, 0.8, 0.86))


func _draw_footer(f: Font) -> void:
	UIKit.rule(self, 64.0, 116.0, 174.0)
	UIKit.rule(self, 204.0, 256.0, 174.0)
	draw_string(f, Vector2(0, 177), Loc.t(str("v0.6  •  MIT  •  Ymewou")), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 8, Color(0.95, 0.7, 0.8, 0.9))


func _draw_slots(f: Font) -> void:
	UIKit.frame(self, Rect2(24, 12, 272, 156))
	var head: String = "НОВАЯ ИГРА — ВЫБЕРИ СЛОТ" if slots_mode == "new" else "СОХРАНЕНИЯ"
	draw_string(f, Vector2(0, 30), Loc.t(str(head)), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, ROSE_LIGHT)
	UIKit.rule(self, 96.0, 224.0, 35.0)
	var vis: int = 3 if slots_mode == "new" else 4
	var top: int = clampi(slot_sel - vis + 1, 0, Game.SLOTS - vis)
	for k in vis:
		var i: int = top + k
		var d: Dictionary = slot_cache[i]
		UIKit.slot_card(self, Rect2(36, 40 + k * 29, 248, 27), i + 1, Game.slot_summary(d), d.is_empty(), i == slot_sel, t, f)
	if top > 0:
		UIKit.diamond(self, Vector2(160, 37), 2.5, ROSE_LIGHT)
	if top + vis < Game.SLOTS:
		UIKit.diamond(self, Vector2(160, 40 + vis * 29 + 1), 2.5, ROSE_LIGHT)
	if slots_mode == "new":
		var r2 := Rect2(60, 135, 200, 18)
		var on2: bool = slot_sel >= Game.SLOTS
		UIKit.plate(self, r2, on2, 1.0, t)
		draw_string(f, Vector2(r2.position.x, r2.position.y + 13.0), Loc.t(str("Играть без сохранения")), HORIZONTAL_ALIGNMENT_CENTER, r2.size.x, 9, Color.WHITE if on2 else Color(0.85, 0.72, 0.78))
	draw_string(f, Vector2(0, 165), Loc.t(str("Z — выбрать     X — назад")), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.85, 0.7, 0.78))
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
			title = Loc.t("Слот %d") % (slot_sel + 1)
	var h: float = 30.0 + popup_opts.size() * 16.0
	var r := Rect2(60, 90.0 - h * 0.5 + 20.0, 200, h)
	draw_rect(Rect2(r.position.x + 2.0, r.position.y + 3.0, r.size.x, r.size.y), Color(0, 0, 0, 0.6))
	UIKit.frame(self, r)
	draw_string(f, Vector2(r.position.x, r.position.y + 16.0), Loc.t(str(title)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, ROSE_LIGHT)
	for i in popup_opts.size():
		var on: bool = i == popup_sel
		var pr := Rect2(r.position.x + 30.0, r.position.y + 22.0 + i * 16.0, r.size.x - 60.0, 14)
		if on:
			UIKit.plate(self, pr, true, 1.0, t)
		draw_string(f, Vector2(pr.position.x, pr.position.y + 10.0), Loc.t(str(str(popup_opts[i]))), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 9, ROSE_LIGHT if on else Color.WHITE)


func _row_value(row: Dictionary) -> String:
	var k: String = str(row["k"])
	match str(row["type"]):
		"lang":
			return "<  English  >" if str(Game.settings[k]) == "en" else "<  Русский  >"
		"bool":
			return "Вкл" if bool(Game.settings[k]) else "Выкл"
		"step":
			return "<  %d%%  >" % (int(Game.settings[k]) * 20)
		"choice":
			return "<  %s  >" % Loc.t(str(CHOICES[clampi(int(Game.settings[k]), 0, CHOICES.size() - 1)]))
	return ""


func _draw_settings(f: Font) -> void:
	UIKit.frame(self, Rect2(24, 12, 272, 156))
	draw_string(f, Vector2(0, 30), Loc.t(str("НАСТРОЙКИ")), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, ROSE_LIGHT)
	UIKit.rule(self, 112.0, 208.0, 35.0)
	for i in ROWS.size():
		var row: Dictionary = ROWS[i]
		var y: float = 48.0 + i * 13.5
		var on: bool = i == set_sel
		var r := Rect2(36, y - 10.0, 248, 13)
		UIKit.plate(self, r, on, 1.0, t)
		var tc := Color.WHITE if on else Color(0.85, 0.78, 0.82)
		if str(row["type"]) == "back":
			draw_string(f, Vector2(36, y), Loc.t(str(str(row["t"]))), HORIZONTAL_ALIGNMENT_CENTER, 248.0, 10, ROSE_LIGHT if on else tc)
		else:
			draw_string(f, Vector2(52, y), Loc.t(str(str(row["t"]))), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tc)
			var val: String = _row_value(row)
			var vc: Color = ROSE_LIGHT if on else Color(0.9, 0.6, 0.68)
			if str(row["type"]) == "bool" and not bool(Game.settings[str(row["k"])]):
				vc = Color(0.65, 0.5, 0.58)
			draw_string(f, Vector2(44, y), Loc.t(str(val)), HORIZONTAL_ALIGNMENT_RIGHT, 224.0, 10, vc)
	var hint: String = str((ROWS[set_sel] as Dictionary)["h"])
	draw_string(f, Vector2(0, 156), Loc.t(str(hint)), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.9, 0.75, 0.82))
	draw_string(f, Vector2(0, 165), Loc.t(str("Z / стрелки — изменить     X — назад")), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.8, 0.65, 0.73))
