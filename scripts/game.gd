extends Node
## Глобальное состояние игры: HP, монеты, еда, флаги, диалоги, звук, смена экранов.
## Подключён как автозагрузка "Game" (см. project.godot).

const HERO_NAME := "Эйра"
const W := 320
const H := 180
const SAVE_PATH := "user://save.json"

# Еда восстанавливает HP. Цена — в монетах.
const ITEMS := {
	"tea": {"name": "Травяной чай", "heal": 8, "price": 5},
	"soup": {"name": "Грибной суп", "heal": 15, "price": 9},
	"pie": {"name": "Ягодный пирог", "heal": 25, "price": 16},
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
var busy: bool = false

var stage: Node2D
var screen_root: Node2D
var ui_root: Node2D
var dialog: DialogBox
var fade: ColorRect
var touch: TouchControls
var ui_theme: Theme
var font: Font
var current: Node = null

var _sfx: Dictionary = {}
var _players: Array = []
var _pi: int = 0


func _ready() -> void:
	_setup_inputs()
	_setup_theme()
	_setup_audio()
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


# ---------------------------------------------------------------- звук (генерируется кодом)
func _setup_audio() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_sfx["blip"] = _tone(700.0, 0.03, 0.18)
	_sfx["move"] = _tone(440.0, 0.04, 0.2)
	_sfx["select"] = _tone(880.0, 0.07, 0.22)
	_sfx["heal"] = _tone(1040.0, 0.16, 0.22)
	_sfx["hit"] = _noise(0.2, 0.35)


func _tone(freq: float, dur: float, vol: float) -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * dur)
	var data := PackedByteArray()
	data.resize(n)
	for i in n:
		var ph: float = fmod(float(i) * freq / float(rate), 1.0)
		var s: float = 1.0 if ph < 0.5 else -1.0
		var env: float = 1.0 - float(i) / float(n)
		data[i] = int(s * vol * env * 120.0) & 0xFF
	return _wav(data, rate)


func _noise(dur: float, vol: float) -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * dur)
	var data := PackedByteArray()
	data.resize(n)
	for i in n:
		var env: float = 1.0 - float(i) / float(n)
		data[i] = int(randf_range(-1.0, 1.0) * vol * env * 120.0) & 0xFF
	return _wav(data, rate)


func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = rate
	w.data = data
	return w


func sfx(n: String) -> void:
	if not _sfx.has(n) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_pi]
	_pi = (_pi + 1) % _players.size()
	p.stream = _sfx[n]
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


func new_game() -> void:
	flags = {}
	items = {"tea": 1}
	hp = max_hp
	money = 0
	save_room = "glade"
	save_spawn = Vector2(60, 100)
	busy = true
	await fade_to(1.0, 0.4)
	goto_room("glade", Vector2(60, 100))


func continue_game() -> void:
	if not load_game():
		new_game()
		return
	busy = true
	await fade_to(1.0, 0.4)
	goto_room(save_room, save_spawn)


func goto_room(id: String, sp: Vector2) -> void:
	room = id
	spawn = sp
	set_screen(World.new())


## Запускает бой. Результат: 0 — пощада, 1 — победа в бою, 2 — поражение.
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
	await fade_to(0.0, 0.35)
	return res


func game_over() -> void:
	busy = true
	if current != null:
		current.queue_free()
		current = null
	await dialog.say(["* ...", "* Тьма смыкается. Но где-то далеко трещит костёр.", "* Он зовёт тебя назад."])
	hp = max_hp
	goto_room(save_room, save_spawn)


# ---------------------------------------------------------------- еда и меню
func eat(id: String) -> int:
	if int(items.get(id, 0)) <= 0:
		return 0
	items[id] = int(items[id]) - 1
	var before: int = hp
	hp = mini(max_hp, hp + int(ITEMS[id]["heal"]))
	sfx("heal")
	return hp - before


func open_menu() -> void:
	if busy:
		return
	busy = true
	sfx("select")
	while true:
		var head: String = "%s  LV %d  HP %d/%d  Монет: %d" % [HERO_NAME, lv, hp, max_hp, money]
		var c: int = await dialog.ask(head, ["Еда", "Закрыть"])
		if c != 0:
			break
		var ids: Array = []
		var names: Array = []
		for id in items:
			if int(items[id]) > 0:
				ids.append(id)
				names.append("%s x%d" % [ITEMS[id]["name"], int(items[id])])
		if ids.is_empty():
			await dialog.say(["* У тебя нет еды."])
			continue
		names.append("Назад")
		var s: int = await dialog.ask("Съесть что?", names)
		if s >= 0 and s < ids.size():
			var iid: String = str(ids[s])
			var healed: int = eat(iid)
			await dialog.say(["* Ты съела: %s. Восстановлено HP: %d." % [ITEMS[iid]["name"], healed]])
	unlock()


# ---------------------------------------------------------------- сохранение
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game(r: String, p: Vector2) -> void:
	save_room = r
	save_spawn = p
	var d := {
		"hp": hp, "money": money, "items": items, "flags": flags,
		"room": save_room, "spawn": [save_spawn.x, save_spawn.y],
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	hp = int(d.get("hp", max_hp))
	money = int(d.get("money", 0))
	items = {}
	var it: Dictionary = d.get("items", {})
	for k in it:
		items[k] = int(it[k])
	flags = d.get("flags", {})
	save_room = str(d.get("room", "glade"))
	var sp: Array = d.get("spawn", [60, 100])
	save_spawn = Vector2(float(sp[0]), float(sp[1]))
	return true
