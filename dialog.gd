class_name DialogBox
extends Control
## Диалоговое окно v0.2: рамка с красным акцентом, портреты, имя в табличке, мигающая стрелка.
## Использование:  await Game.say(["* Текст"], "Имя")   /   var i = await Game.ask("Вопрос?", ["Да", "Нет"])

signal _line_done
signal _picked(index: int)

const SEL := Color(1.0, 0.32, 0.38)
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
	if nm == "Сова":
		return "owl"
	if nm == "Багрянник":
		return "boss"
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
	name_label.text = nm
	_layout()


# ---------------------------------------------------------------- рисование
func _draw() -> void:
	var r := Rect2(8, 104, 304, 70)
	# тень и фон
	draw_rect(Rect2(r.position.x + 2.0, r.position.y + 3.0, r.size.x, r.size.y), Color(0, 0, 0, 0.5))
	draw_rect(r, BG)
	draw_rect(r, Color.WHITE, false, 2.0)
	draw_rect(r.grow(-4.0), DARK_RED, false, 1.0)
	for cx in [r.position.x - 1.0, r.end.x - 3.0]:
		for cy in [r.position.y - 1.0, r.end.y - 3.0]:
			draw_rect(Rect2(float(cx), float(cy), 4, 4), RED)
	# табличка с именем
	if _name != "":
		var f: Font = Game.font
		var tw: float = f.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 14.0
		var tr := Rect2(14, 93, tw, 15)
		draw_rect(tr, Color(0.45, 0.06, 0.12))
		draw_rect(tr, Color.WHITE, false, 2.0)
	# портрет
	if _portrait != "":
		_draw_portrait(Rect2(17, 112, 36, 54))
	# стрелка «дальше»
	if _waiting and int(floorf(Time.get_ticks_msec() / 350.0)) % 2 == 0:
		draw_colored_polygon(PackedVector2Array([Vector2(294, 162), Vector2(302, 162), Vector2(298, 168)]), SEL)


func _draw_portrait(r: Rect2) -> void:
	var fr := Rect2(r.position.x, r.position.y + 6.0, 36.0, 36.0)
	draw_rect(fr, Color(0.10, 0.02, 0.05))
	draw_rect(fr, Color.WHITE, false, 1.0)
	match _portrait:
		"hero":
			draw_texture_rect_region(Art.hero("down", 0), Rect2(fr.position.x + 4.0, fr.position.y + 7.0, 28.0, 24.0), Rect2(0, 0, 14, 12))
		"owl":
			draw_texture_rect(Art.owl(), Rect2(fr.position.x + 3.0, fr.position.y + 3.0, 30.0, 30.0), false)
		"boss":
			var cx: float = fr.position.x + 18.0
			var by: float = fr.position.y + 34.0
			for i in 3:
				var hw: float = 16.0 - i * 4.0
				var yb: float = by - 2.0 - i * 9.0
				draw_colored_polygon(PackedVector2Array([Vector2(cx - hw, yb), Vector2(cx + hw, yb), Vector2(cx, yb - 14.0)]), Art.RAMP[1 + i])
			for sx in [-6.0, 6.0]:
				draw_rect(Rect2(cx + float(sx) - 2.5, fr.position.y + 17.0, 5, 3), Color(0.84, 0.95, 1.0))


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
	text_label.text = prompt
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
			_otexts.append(str(options[i]))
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
			_picked.emit(-1)
