class_name DialogBox
extends Control
## Диалоговое окно в стиле Undertale: белая рамка, имя говорящего, «печатающийся» текст, выбор ответа.
## Использование:  await Game.say(["* Текст"], "Имя")   /   var i = await Game.ask("Вопрос?", ["Да", "Нет"])

signal _line_done
signal _picked(index: int)

const SEL := Color(1.0, 0.9, 0.3)

var panel: Panel
var name_panel: Panel
var name_label: Label
var text_label: Label
var opt_labels: Array = []
var _otexts: Array = []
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
	panel = _box(Rect2(8, 104, 304, 70))
	add_child(panel)
	name_panel = _box(Rect2(14, 94, 60, 14))
	add_child(name_panel)
	name_label = _label(Rect2(19, 94, 140, 14), 9)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(name_label)
	text_label = _label(Rect2(18, 110, 284, 60), 10)
	add_child(text_label)
	for i in 6:
		var l := _label(Rect2(26 + (i % 2) * 140, 136 + floori(i / 2.0) * 12, 132, 12), 10)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.visible = false
		add_child(l)
		opt_labels.append(l)


func _box(r: Rect2) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.BLACK
	sb.set_border_width_all(2)
	sb.border_color = Color.WHITE
	p.add_theme_stylebox_override("panel", sb)
	return p


func _label(r: Rect2, fs: int) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_constant_override("line_spacing", 1)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _set_name(nm: String) -> void:
	name_panel.visible = nm != ""
	name_label.visible = nm != ""
	name_label.text = nm
	name_panel.size.x = 14.0 + nm.length() * 6.5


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
	if not visible or Engine.get_process_frames() <= _skip_frame:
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
