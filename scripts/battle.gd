class_name Battle
extends Node2D
## Боевая система в стиле Undertale: меню действий -> фаза врага (bullet hell) -> снова меню.
## Результат (сигнал finished): 0 — пощада, 1 — победа в бою, 2 — поражение.

signal finished(result: int)

const BTN_NAMES := ["АТАКА", "ДЕЙСТВИЕ", "ЕДА", "ПОЩАДА"]
const ARENA := Rect2(90, 76, 140, 66)
const ARENA_SMALL := Rect2(120, 78, 80, 62)

var boss_id: String = "redwood"
var B: Dictionary = {}
var boss_hp: int = 60
var mercy: int = 0
var acted: Dictionary = {}
var notified: bool = false
var turn: int = 0
var ended: bool = false
var t: float = 0.0

var mode: String = "none"  # none, menu, text, list, attack, enemy_intro, enemy, dead
var menu_idx: int = 0
var list_items: Array = []
var list_idx: int = 0
var box: Rect2 = ARENA
var text_full: String = ""
var text_shown: float = 0.0
var soul: Vector2 = Vector2(160, 110)
var inv: float = 0.0
var bullets: Array = []
var shake: float = 0.0
var flash: float = 0.0
var popup_val: int = 0
var popup_t: float = 0.0
var show_bar: float = 0.0
var cur: float = 0.0
var cur_dir: float = 1.0
var speech: String = ""
var font: Font
var heart: ImageTexture


func _ready() -> void:
	font = Game.font
	heart = Art.soul()
	B = Bosses.get_boss(boss_id)
	boss_hp = int(B["hp"])
	_run()


func _process(delta: float) -> void:
	t += delta
	text_shown += delta * 38.0
	flash = maxf(0.0, flash - delta * 3.0)
	popup_t = maxf(0.0, popup_t - delta)
	show_bar = maxf(0.0, show_bar - delta)
	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake * 10.0
	else:
		position = Vector2.ZERO
	queue_redraw()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _end(res: int) -> void:
	if ended:
		return
	ended = true
	finished.emit(res)


# ---------------------------------------------------------------- ход боя
func _run() -> void:
	await get_tree().process_frame
	await _say_box(str(B["intro"]))
	while not ended:
		await _player_turn()
		if ended:
			break
		await _enemy_turn()


func _say_box(s: String) -> void:
	mode = "text"
	text_full = s
	text_shown = 0.0
	while text_shown < float(text_full.length()) and not ended:
		await get_tree().process_frame
		if Input.is_action_just_pressed("confirm"):
			text_shown = float(text_full.length())
	var waiting: bool = true
	while waiting and not ended:
		await get_tree().process_frame
		if Input.is_action_just_pressed("confirm"):
			waiting = false


func _pick_flavor() -> String:
	var f: Array = B["flavor"]
	return str(f[randi() % f.size()])


func _player_turn() -> void:
	var done: bool = false
	text_full = str(B["calm_flavor"]) if mercy >= 3 else _pick_flavor()
	text_shown = 0.0
	while not done and not ended:
		mode = "menu"
		var c: int = await _menu_select()
		match c:
			0:
				done = await _do_attack()
			1:
				done = await _do_act()
			2:
				done = await _do_item()
			3:
				done = await _do_mercy()


func _menu_select() -> int:
	mode = "menu"
	var res: int = -1
	while res < 0 and not ended:
		await get_tree().process_frame
		if Input.is_action_just_pressed("left") and menu_idx > 0:
			menu_idx -= 1
			Game.sfx("move")
		elif Input.is_action_just_pressed("right") and menu_idx < 3:
			menu_idx += 1
			Game.sfx("move")
		if Input.is_action_just_pressed("confirm"):
			Game.sfx("select")
			res = menu_idx
	return maxi(res, 0)


func _list_select(items: Array) -> int:
	list_items = items
	list_idx = 0
	mode = "list"
	var res: int = -2
	while res == -2 and not ended:
		await get_tree().process_frame
		if Input.is_action_just_pressed("up") and list_idx > 0:
			list_idx -= 1
			Game.sfx("move")
		elif Input.is_action_just_pressed("down") and list_idx < items.size() - 1:
			list_idx += 1
			Game.sfx("move")
		if Input.is_action_just_pressed("confirm"):
			Game.sfx("select")
			res = list_idx
		elif Input.is_action_just_pressed("cancel"):
			res = -1
	mode = "menu"
	return res


# ---------------------------------------------------------------- действия игрока
func _do_attack() -> bool:
	mode = "attack"
	cur = 0.0
	cur_dir = 1.0
	var go: bool = true
	while go and not ended:
		await get_tree().process_frame
		var d: float = get_process_delta_time()
		cur += cur_dir * 1.25 * d
		if cur >= 1.0:
			cur = 1.0
			cur_dir = -1.0
		elif cur <= 0.0:
			cur = 0.0
			cur_dir = 1.0
		if Input.is_action_just_pressed("confirm"):
			go = false
		elif Input.is_action_just_pressed("cancel"):
			mode = "menu"
			return false
	var acc: float = 1.0 - absf(cur - 0.5) * 2.0
	var dmg: int = maxi(1, roundi(5.0 + acc * 15.0) - int(B["def"]))
	Game.sfx("hit")
	boss_hp = maxi(0, boss_hp - dmg)
	popup_val = dmg
	popup_t = 1.0
	show_bar = 1.6
	flash = 1.0
	shake = 0.2
	mode = "none"
	await _wait(0.9)
	if boss_hp <= 0:
		await _kill()
	return true


func _do_act() -> bool:
	var names: Array = []
	for a in B["acts"]:
		names.append(str(a["name"]))
	var i: int = await _list_select(names)
	if i < 0:
		return false
	var a: Dictionary = B["acts"][i]
	var key: String = str(a["id"])
	var lines: Array = a["text"]
	if int(a["mercy"]) > 0:
		if acted.has(key):
			lines = ["* Ты уже делала это. Больше ничего не меняется."]
		else:
			acted[key] = true
			mercy += 1
	for ln in lines:
		await _say_box(str(ln))
	if mercy >= 3 and not notified:
		notified = true
		await _say_box("* Багрянник больше не хочет драться. Можно пощадить.")
	return true


func _do_item() -> bool:
	var ids: Array = []
	var names: Array = []
	for id in Game.items:
		if int(Game.items[id]) > 0:
			ids.append(str(id))
			names.append("%s x%d" % [Game.ITEMS[id]["name"], int(Game.items[id])])
	if ids.is_empty():
		await _say_box("* У тебя нет еды.")
		return false
	var i: int = await _list_select(names)
	if i < 0:
		return false
	var iid: String = str(ids[i])
	var healed: int = Game.eat(iid)
	await _say_box("* Ты съела: %s. Восстановлено HP: %d." % [Game.ITEMS[iid]["name"], healed])
	return true


func _do_mercy() -> bool:
	var i: int = await _list_select(["Пощадить", "Бежать"])
	if i < 0:
		return false
	if i == 1:
		await _say_box("* Ты пытаешься убежать, но корни держат ноги.")
		return true
	if mercy >= 3:
		await _spare()
		return true
	await _say_box("* Багрянник ещё не готов. Попробуй понять его.")
	return true


func _spare() -> void:
	mode = "none"
	var b: String = "Багрянник"
	await Game.say([
		{"n": b, "t": "Ты... не пришла... рубить."},
		{"n": b, "t": "Я вспомнил... шелест дождя."},
		{"n": b, "t": "Иди. Корни... отпустят."},
	])
	_end(0)


func _kill() -> void:
	mode = "none"
	await Game.say([
		"* Старый Багрянник рассыпается красной пылью.",
		"* Лес вздыхает. Тебе кажется, что стало тише.",
	])
	_end(1)


# ---------------------------------------------------------------- фаза врага
func _speed() -> float:
	return 1.0 + 0.1 * turn


func _enemy_turn() -> void:
	mode = "enemy_intro"
	var lines: Array = B["lines"]
	speech = str(lines[turn % lines.size()])
	await _wait(1.3)
	speech = ""
	mode = "enemy"
	var tw := create_tween()
	tw.tween_property(self, "box", ARENA_SMALL, 0.25)
	await tw.finished
	soul = box.get_center()
	bullets.clear()
	inv = 0.5
	var pat: int = turn % 3
	var elapsed: float = 0.0
	var sa: float = 0.0
	var sb: float = 0.0
	while elapsed < 6.0 and not ended:
		await get_tree().process_frame
		var d: float = get_process_delta_time()
		elapsed += d
		_move_soul(d)
		sa -= d
		sb -= d
		match pat:
			0:
				if sa <= 0.0:
					sa = 0.24 / _speed()
					_spawn_needle()
			1:
				if sa <= 0.0:
					sa = 0.42 / _speed()
					_spawn_leaf()
			2:
				if sa <= 0.0:
					sa = 0.8 / _speed()
					_spawn_seed()
				if sb <= 0.0:
					sb = 1.9
					_spawn_fan()
		_update_bullets(d)
		if Game.hp <= 0:
			mode = "dead"
			Game.sfx("hit")
			await _wait(1.0)
			_end(2)
			return
	bullets.clear()
	var tw2 := create_tween()
	tw2.tween_property(self, "box", ARENA, 0.25)
	await tw2.finished
	turn += 1


func _move_soul(d: float) -> void:
	var dir := Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
	if dir != Vector2.ZERO:
		soul += dir.normalized() * 62.0 * d
	soul.x = clampf(soul.x, box.position.x + 5.0, box.end.x - 5.0)
	soul.y = clampf(soul.y, box.position.y + 5.0, box.end.y - 5.0)


func _spawn_needle() -> void:
	var x: float = randf_range(box.position.x + 4.0, box.end.x - 4.0)
	bullets.append({"p": Vector2(x, box.position.y - 6.0), "v": Vector2(0.0, randf_range(55.0, 80.0) * _speed()), "k": "needle", "r": 3.0, "dmg": 4})


func _spawn_leaf() -> void:
	var from_left: bool = randf() < 0.5
	var y: float = randf_range(box.position.y + 6.0, box.end.y - 6.0)
	var x: float = box.position.x - 6.0 if from_left else box.end.x + 6.0
	var vx: float = (52.0 if from_left else -52.0) * _speed()
	bullets.append({"p": Vector2(x, y), "v": Vector2(vx, randf_range(-14.0, 14.0)), "k": "leaf", "r": 3.5, "dmg": 4})


func _spawn_seed() -> void:
	var origin := Vector2(box.get_center().x, box.position.y - 6.0)
	var v: Vector2 = (soul - origin).normalized() * 62.0 * _speed()
	bullets.append({"p": origin, "v": v, "k": "seed", "r": 3.0, "dmg": 4})


func _spawn_fan() -> void:
	var origin := Vector2(box.get_center().x, box.position.y - 6.0)
	for a in [60.0, 75.0, 90.0, 105.0, 120.0]:
		var v: Vector2 = Vector2.from_angle(deg_to_rad(float(a))) * 48.0 * _speed()
		bullets.append({"p": origin, "v": v, "k": "seed", "r": 3.0, "dmg": 4})


func _update_bullets(d: float) -> void:
	inv = maxf(0.0, inv - d)
	var zone: Rect2 = box.grow(26.0)
	var i: int = bullets.size() - 1
	while i >= 0:
		var b: Dictionary = bullets[i]
		var p: Vector2 = b["p"]
		p += (b["v"] as Vector2) * d
		b["p"] = p
		if not zone.has_point(p):
			bullets.remove_at(i)
		elif inv <= 0.0 and p.distance_to(soul) < float(b["r"]) + 2.5:
			_hurt(int(b["dmg"]))
		i -= 1


func _hurt(dmg: int) -> void:
	Game.hp = maxi(0, Game.hp - dmg)
	inv = 1.0
	shake = 0.25
	Game.sfx("hit")


# ---------------------------------------------------------------- рисование
func _draw() -> void:
	var mood: int = 1 if mercy >= 3 else 0
	var sway: float = sin(t * 1.4) * 2.0
	Art.draw_redwood(self, Vector2(160.0 + sway, 72.0), 0.62, mood, t, flash)
	if show_bar > 0.0:
		draw_rect(Rect2(110, 1, 100, 4), Color(0.5, 0.05, 0.1))
		draw_rect(Rect2(110, 1, 100.0 * float(boss_hp) / float(B["hp"]), 4), Color(0.3, 0.9, 0.4))
	if popup_t > 0.0:
		draw_string(font, Vector2(0, 28.0 - (1.0 - popup_t) * 12.0), str(popup_val), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 14, Color(1.0, 0.25, 0.25, popup_t))
	if speech != "":
		draw_rect(Rect2(204, 10, 108, 36), Color.WHITE)
		draw_colored_polygon(PackedVector2Array([Vector2(204, 30), Vector2(196, 38), Vector2(204, 38)]), Color.WHITE)
		draw_multiline_string(font, Vector2(210, 24), speech, HORIZONTAL_ALIGNMENT_LEFT, 96.0, 9, -1, Color.BLACK)
	# арена
	draw_rect(box, Color.BLACK)
	draw_rect(box, Color.WHITE, false, 2.0)
	match mode:
		"menu", "text":
			var n: int = int(text_shown)
			draw_multiline_string(font, Vector2(box.position.x + 8.0, box.position.y + 16.0), text_full.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 16.0, 10, -1, Color.WHITE)
		"list":
			for i in list_items.size():
				var y: float = box.position.y + 16.0 + i * 14.0
				var col := Color(1.0, 0.9, 0.3) if i == list_idx else Color.WHITE
				draw_string(font, Vector2(box.position.x + 22.0, y), "* " + str(list_items[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
				if i == list_idx:
					draw_texture(heart, Vector2(box.position.x + 10.0, y - 7.0))
		"attack":
			var bx: float = box.position.x + 8.0
			var bw: float = box.size.x - 16.0
			var by: float = box.position.y + 22.0
			draw_rect(Rect2(bx, by, bw, 20), Color(0.12, 0.12, 0.14))
			draw_rect(Rect2(bx + bw * 0.5 - 9.0, by, 18, 20), Color(0.2, 0.6, 0.35, 0.7))
			draw_rect(Rect2(bx + bw * 0.5 - 1.0, by, 2, 20), Color(0.6, 1.0, 0.7))
			draw_rect(Rect2(bx, by, bw, 20), Color.WHITE, false, 1.0)
			draw_rect(Rect2(bx + cur * bw - 1.5, by - 3.0, 3, 26), Color.WHITE)
			draw_string(font, Vector2(box.position.x, box.position.y + 14.0), "Z — удар", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 8, Color(0.8, 0.8, 0.8))
		"enemy", "dead":
			for b in bullets:
				var p: Vector2 = b["p"]
				match str(b["k"]):
					"needle":
						draw_colored_polygon(PackedVector2Array([p + Vector2(-1.5, -4.0), p + Vector2(1.5, -4.0), p + Vector2(0.0, 5.0)]), Color(0.95, 0.15, 0.25))
					"leaf":
						draw_colored_polygon(PackedVector2Array([p + Vector2(0.0, -4.0), p + Vector2(3.5, 0.0), p + Vector2(0.0, 4.0), p + Vector2(-3.5, 0.0)]), Color(0.9, 0.35, 0.2))
					_:
						draw_circle(p, 3.0, Color(0.95, 0.78, 0.4))
			if mode == "dead":
				draw_texture(heart, soul - Vector2(3.5, 3.0) + Vector2(0.0, 2.0), Color(1, 0.3, 0.3))
			elif inv <= 0.0 or int(t * 20.0) % 2 == 0:
				draw_texture(heart, soul - Vector2(3.5, 3.0))
	# имя, HP
	draw_string(font, Vector2(14, 153), "%s  LV %d" % [Game.HERO_NAME.to_upper(), Game.lv], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	draw_string(font, Vector2(112, 153), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	var wbar: float = float(Game.max_hp) * 1.5
	draw_rect(Rect2(128, 145, wbar, 9), Color(0.8, 0.1, 0.2))
	draw_rect(Rect2(128, 145, wbar * float(Game.hp) / float(Game.max_hp), 9), Color(1.0, 0.9, 0.2))
	draw_string(font, Vector2(128.0 + wbar + 6.0, 153), "%d / %d" % [Game.hp, Game.max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	# кнопки
	var dim: float = 0.35 if mode in ["enemy", "enemy_intro", "dead", "none"] else 1.0
	for i in 4:
		var r := Rect2(12 + i * 77, 160, 70, 16)
		var sel: bool = i == menu_idx and mode in ["menu", "text", "list", "attack"]
		var col := Color(0.95, 0.45, 0.15, dim)
		if sel:
			col = Color(1.0, 0.9, 0.2, dim)
		if i == 3 and mercy >= 3:
			col = Color(1.0, 0.9, 0.2, dim)
		draw_rect(r, col, false, 2.0)
		draw_string(font, Vector2(r.position.x, r.position.y + 11.0), str(BTN_NAMES[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 9, col)
	if mode == "menu":
		draw_texture(heart, Vector2(12.0 + menu_idx * 77.0 + 4.0, 163.0))
