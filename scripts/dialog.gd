class_name DialogBox
extends Control
## Диалоговое окно v0.2: рамка с красным акцентом, портреты, имя в табличке, мигающая стрелка.
## Использование:  await Game.say(["* Текст"], "Имя")   /   var i = await Game.ask("Вопрос?", ["Да", "Нет"])

signal _line_done
signal _picked(index: int)

const SEL := Color(1.0, 0.45, 0.58)
const BG := Color(0.03, 0.008, 0.02)
const RED := Color(0.80, 0.12, 0.2)
const DARK_RED := Color(0.42, 0.05, 0.11)

var name_label: Label
var text_label: Label
var opt_labels: Array = []
var _otexts: Array = []
var _name: String = ""
var _portrait: String = ""
var _typing: bool = false
var _shown: float = 0.0
var _total: int = 0
var _last_blip: int = -1
var _waiting: bool = false
var _choosing: bool = false
var _idx: int = 0
var _count: int = 0
var _skip_frame: int = -1


func _ready() -> void:
	theme = Game.ui_theme
	position = Vector2.ZERO
	size = Vector2(320, 180)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	name_label = _label(Rect2(20, 95, 140, 14), 9)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(name_label)
	text_label = _label(Rect2(18, 111, 284, 58), 10)
	add_child(text_label)
	for i in 6:
		var l := _label(Rect2(0, 0, 124, 12), 10)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.visible = false
		add_child(l)
		opt_labels.append(l)
	_layout()


func _label(r: Rect2, fs: int) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_constant_override("line_spacing", 1)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _portrait_for(nm: String) -> String:
	if nm == Game.HERO_NAME:
		return "hero"
	match nm:
		"Сова":
			return "owl"
		"Шорох":
			return "moss"
		"Охотник":
			return "archer"
		"Мухоморовна":
			return "mushroom_lady"
		"Рыбак":
			return "fisher"
		"Булыжка":
			return "gnome"
		"Хейн":
			return "hane"
		"Осколок":
			return "particle"
		"Багрянник":
			return "boss"
		"Дух реки":
			return "spirit"
		"Страж":
			return "golem"
		"Рогач":
			return "goat"
		"Бубук":
			return "marmot"
		"Квакс":
			return "frog"
		"Искорка":
			return "firefly"
		"Карр":
			return "raven"
		"Агата":
			return "seamstress"
		"Булка":
			return "baker"
		"Лили":
			return "doll"
		"Иней":
			return "t:b_leopard"
		"Эхо":
			return "t:b_gargoyle"
		"Высь":
			return "t:b_eagle_body"
		"Люмен":
			return "t:b_moth_body"
		"Нитка":
			return "t:b_puppet"
		"Отражение":
			return "mirror"
		"Факельщик":
			return "t:b_puppet"
		"Староста Лука":
			return "t:spr_baker"
		"Железный Клык":
			return "t:b_leopard"
		"Морок", "Топь":
			return "t:b_gargoyle"
		"Рада":
			return "archer"
		"Мира":
			return "seamstress"
		"Тим":
			return "firefly"
		"Ива":
			return "mushroom_lady"
	return ""


func _layout() -> void:
	var tx: float = 62.0 if _portrait != "" else 20.0
	text_label.position = Vector2(tx, 111)
	text_label.size = Vector2(302.0 - tx, 58)
	for i in opt_labels.size():
		var l: Label = opt_labels[i]
		l.position = Vector2(tx + 8.0 + (i % 2) * 122.0, 137.0 + floori(i / 2.0) * 12.0)


func _set_name(nm: String) -> void:
	_name = nm
	_portrait = _portrait_for(nm)
	name_label.visible = nm != ""
	name_label.text = Loc.t(nm)
	_layout()


# ---------------------------------------------------------------- рисование
func _draw() -> void:
	var r := Rect2(8, 104, 304, 70)
	draw_rect(Rect2(r.position.x + 2.0, r.position.y + 3.0, r.size.x, r.size.y), Color(0, 0, 0, 0.5))
	UIKit.frame(self, r)
	if _name != "":
		var f: Font = Game.font
		var tw: float = f.get_string_size(Loc.t(_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 18.0
		UIKit.plate(self, Rect2(16, 92, tw, 15), true, 1.0, float(Time.get_ticks_msec()) * 0.001)
	if _portrait != "":
		_draw_portrait(Rect2(17, 112, 36, 54))
	if _waiting and int(floorf(Time.get_ticks_msec() / 350.0)) % 2 == 0:
		UIKit.diamond(self, Vector2(298, 165), 3.0, SEL)


func _draw_sprite_fit(tex: ImageTexture, fr: Rect2) -> void:
	var w: float = float(tex.get_width())
	var h: float = float(tex.get_height())
	var k: float = maxf(1.0, floorf(minf((fr.size.x - 4.0) / w, (fr.size.y - 4.0) / h)))
	var sz := Vector2(w * k, h * k)
	draw_texture_rect(tex, Rect2(fr.position + (fr.size - sz) * 0.5, sz), false)


func _draw_portrait(r: Rect2) -> void:
	var fr := Rect2(r.position.x, r.position.y + 6.0, 36.0, 36.0)
	draw_rect(fr, Color(0.10, 0.02, 0.05))
	draw_rect(fr, UIKit.ROSE, false, 1.0)
	if _portrait.begins_with("t:"):
		var tx: ImageTexture = Art.tex(_portrait.substr(2))
		var k: float = minf(32.0 / tx.get_width(), 32.0 / tx.get_height())
		var sz := Vector2(tx.get_width() * k, tx.get_height() * k)
		draw_texture_rect(tx, Rect2(fr.position + (fr.size - sz) * 0.5, sz), false)
		return
	match _portrait:
		"mirror":
			draw_texture_rect_region(Art.hero("down", 0), Rect2(fr.position.x + 2.0, fr.position.y + 2.0, 32.0, 32.0), Rect2(3, 1, 16, 16), Color(0.75, 0.3, 0.55))
		"goat", "marmot", "frog", "firefly", "raven", "seamstress", "baker", "doll":
			_draw_sprite_fit(Art.sprite(_portrait), fr)
		"hero":
			draw_texture_rect_region(Art.hero("down", 0), Rect2(fr.position.x + 2.0, fr.position.y + 2.0, 32.0, 32.0), Rect2(3, 1, 16, 16))
		"hane":
			var ht: ImageTexture = Art.tex("hane_portrait")
			draw_texture(ht, fr.position + Vector2(2.0, 1.0))
		"particle":
			var pt: ImageTexture = Art.tex("particle_small")
			draw_texture(pt, fr.position + Vector2(2.0, 1.0))
		"owl", "moss", "archer", "mushroom_lady", "fisher", "gnome":
			_draw_sprite_fit(Art.sprite(_portrait), fr)
		"boss":
			var cx: float = fr.position.x + 18.0
			var by: float = fr.position.y + 34.0
			for i in 3:
				var hw: float = 16.0 - i * 4.0
				var yb: float = by - 2.0 - i * 9.0
				draw_colored_polygon(PackedVector2Array([Vector2(cx - hw, yb), Vector2(cx + hw, yb), Vector2(cx, yb - 14.0)]), Art.RAMP[1 + i])
			for sx in [-6.0, 6.0]:
				draw_rect(Rect2(cx + float(sx) - 2.5, fr.position.y + 17.0, 5, 3), Color(0.84, 0.95, 1.0))
		"spirit":
			var sc := Vector2(fr.position.x + 18.0, fr.position.y + 19.0)
			draw_circle(sc, 13.0, Color(0.35, 0.58, 0.85))
			draw_circle(sc + Vector2(0, -2), 9.0, Color(0.55, 0.78, 0.95))
			draw_rect(Rect2(sc.x - 7.0, sc.y - 5.0, 4, 6), Color(0.05, 0.1, 0.2))
			draw_rect(Rect2(sc.x + 3.0, sc.y - 5.0, 4, 6), Color(0.05, 0.1, 0.2))
		"golem":
			draw_rect(Rect2(fr.position.x + 6.0, fr.position.y + 6.0, 24, 24), Color(0.45, 0.46, 0.55))
			draw_rect(Rect2(fr.position.x + 6.0, fr.position.y + 6.0, 24, 3), Color(0.6, 0.61, 0.7))
			draw_rect(Rect2(fr.position.x + 11.0, fr.position.y + 14.0, 5, 4), Color(1.0, 0.72, 0.28))
			draw_rect(Rect2(fr.position.x + 20.0, fr.position.y + 14.0, 5, 4), Color(1.0, 0.72, 0.28))


# ---------------------------------------------------------------- логика
## Показывает реплики по очереди. Элемент — строка или {"n": имя, "t": текст}.
func say(lines: Array, who: String = "") -> void:
	visible = true
	_choosing = false
	for o: Label in opt_labels:
		o.visible = false
	for ln in lines:
		var nm: String = who
		var tx: String = ""
		if typeof(ln) == TYPE_DICTIONARY:
			nm = str(ln.get("n", who))
			tx = str(ln.get("t", ""))
		else:
			tx = str(ln)
		tx = Loc.t(tx)
		_set_name(nm)
		text_label.text = tx
		text_label.visible_characters = 0
		_shown = 0.0
		_total = tx.length()
		_last_blip = -1
		_typing = true
		_waiting = false
		_skip_frame = Engine.get_process_frames()
		await _line_done
	visible = false


## Показывает вопрос и варианты (до 6). Возвращает индекс или -1, если нажата «отмена».
func ask(prompt: String, options: Array, who: String = "") -> int:
	visible = true
	_skip_frame = Engine.get_process_frames()
	_set_name(who)
	text_label.text = Loc.t(prompt)
	text_label.visible_characters = -1
	_typing = false
	_waiting = false
	_count = mini(options.size(), 6)
	_idx = 0
	_otexts = []
	for i in opt_labels.size():
		var l: Label = opt_labels[i]
		l.visible = i < _count
		if i < _count:
			_otexts.append(Loc.t(str(options[i])))
	_refresh()
	_choosing = true
	var r: int = await _picked
	_choosing = false
	for o: Label in opt_labels:
		o.visible = false
	visible = false
	return r


func _refresh() -> void:
	for i in _count:
		var l: Label = opt_labels[i]
		var sel: bool = i == _idx
		l.text = ("> " if sel else "  ") + str(_otexts[i])
		l.add_theme_color_override("font_color", SEL if sel else Color.WHITE)


func _process(delta: float) -> void:
	if not visible:
		return
	queue_redraw()
	if Engine.get_process_frames() <= _skip_frame:
		return
	if _typing:
		_shown += delta * 42.0
		var n: int = mini(int(_shown), _total)
		text_label.visible_characters = n
		if n != _last_blip and n % 3 == 0:
			_last_blip = n
			Game.sfx("blip")
		if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("cancel"):
			_shown = float(_total)
			n = _total
		if n >= _total:
			text_label.visible_characters = -1
			_typing = false
			_waiting = true
			_skip_frame = Engine.get_process_frames()
	elif _waiting:
		if Input.is_action_just_pressed("confirm"):
			_waiting = false
			_line_done.emit()
	elif _choosing:
		var d: int = 0
		if Input.is_action_just_pressed("left"):
			d = -1
		elif Input.is_action_just_pressed("right"):
			d = 1
		elif Input.is_action_just_pressed("up"):
			d = -2
		elif Input.is_action_just_pressed("down"):
			d = 2
		if d != 0:
			var ni: int = _idx + d
			if ni >= 0 and ni < _count:
				_idx = ni
				Game.sfx("move")
				_refresh()
		if Input.is_action_just_pressed("confirm"):
			Game.sfx("select")
			_picked.emit(_idx)
		elif Input.is_action_just_pressed("cancel"):
			Game.sfx("back")
			_picked.emit(-1)
