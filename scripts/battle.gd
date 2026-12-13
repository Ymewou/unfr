class_name Battle
extends Node2D
## Боевая система в стиле Undertale: меню действий -> фаза врага (bullet hell) -> снова меню.
## Результат (сигнал finished): 0 — пощада, 1 — победа в бою, 2 — поражение.

signal finished(result: int)

const BTN_NAMES := ["АТАКА", "ДЕЙСТВИЕ", "ЕДА", "ПОЩАДА"]
const ARENA := Rect2(88, 82, 144, 58)
const ARENA_SMALL := Rect2(122, 84, 76, 54)
const RED := Color(1.0, 0.23, 0.30)
const RED_DARK := Color(0.55, 0.10, 0.17)
const ICONS := ["attack", "act", "item", "mercy"]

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
var speech_shown: float = 0.0
var view: Rect2 = Rect2(0, 0, 320, 180)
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
	speech_shown += delta * 30.0
	view = Game.view_rect()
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
	speech_shown = 0.0
	await _wait(1.3)
	speech = ""
	mode = "enemy"
	var tw := create_tween()
	tw.tween_property(self, "box", ARENA_SMALL, 0.25)
	await tw.finished
	soul = box.get_center()
	bullets.clear()
	inv = 0.5
	var pat: int = turn % 4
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
			3:
				if sa <= 0.0:
					sa = 1.7 / _speed()
					_spawn_wall()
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


## Ряд шипов с проходом: нужно проскользнуть в «окно».
func _spawn_wall() -> void:
	var n: int = 7
	var gap: int = randi() % (n - 1)
	var step: float = (box.size.x - 10.0) / float(n)
	for k in n:
		if k == gap or k == gap + 1:
			continue
		var x: float = box.position.x + 5.0 + step * (float(k) + 0.5)
		bullets.append({"p": Vector2(x, box.position.y - 6.0), "v": Vector2(0.0, 46.0 * _speed()), "k": "needle", "r": 3.5, "dmg": 4})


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
	_draw_background()
	var mood: int = 1 if mercy >= 3 else 0
	Art.draw_redwood(self, Vector2(160.0, 76.0), "battle", mood, t, flash)
	if show_bar > 0.0:
		var nm: String = str(B["name"]).to_upper()
		draw_string(font, Vector2(0, 11), nm, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 8, Color(1, 0.8, 0.84, minf(show_bar, 1.0)))
		draw_rect(Rect2(110, 14, 100, 4), Color(0.25, 0.03, 0.07))
		draw_rect(Rect2(110, 14, 100.0 * float(boss_hp) / float(B["hp"]), 4), RED)
		draw_rect(Rect2(110, 14, 100, 4), Color.WHITE, false, 1.0)
	if popup_t > 0.0:
		draw_string_outline(font, Vector2(0, 40.0 - (1.0 - popup_t) * 14.0), str(popup_val), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 16, 4, Color(0, 0, 0, popup_t))
		draw_string(font, Vector2(0, 40.0 - (1.0 - popup_t) * 14.0), str(popup_val), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 16, Color(1.0, 0.3, 0.35, popup_t))
	_draw_speech()
	_draw_arena()
	_draw_bottom_panel()


func _draw_background() -> void:
	Art.draw_backdrop(self, view, t, 0.0, Color(0.75, 0.5, 0.58), 100.0)
	# пол
	draw_rect(Rect2(view.position.x, 100.0, view.size.x, view.size.y), Color(0.05, 0.02, 0.04))
	draw_texture_rect(Art.ground(), Rect2(view.position.x, 100.0, view.size.x, view.end.y - 100.0), true, Color(0.55, 0.4, 0.5))
	# силуэты деревьев по бокам
	var tr: ImageTexture = Art.tree(1)
	var tr2: ImageTexture = Art.tree(2)
	for i in 6:
		var lx: float = view.position.x + 6.0 + i * 12.0
		draw_texture(tr if i % 2 == 0 else tr2, Vector2(lx - 17.0, 150.0 - float(tr.get_height()) + (i % 3) * 3.0), Color(0.45, 0.32, 0.38))
		var rx: float = view.end.x - 6.0 - i * 12.0
		draw_texture(tr2 if i % 2 == 0 else tr, Vector2(rx - 17.0, 150.0 - float(tr.get_height()) + (i % 3) * 3.0), Color(0.45, 0.32, 0.38))
	draw_rect(Rect2(view.position.x, view.position.y, view.size.x, view.size.y), Color(0, 0, 0, 0.35))
	# затемнение краёв
	draw_rect(Rect2(view.position.x, 130.0, view.size.x, 60.0), Color(0, 0, 0, 0.35))


func _draw_speech() -> void:
	if speech == "":
		return
	var bub := Rect2(210, 10, 102, 42)
	draw_rect(Rect2(bub.position.x + 2.0, bub.position.y + 2.0, bub.size.x, bub.size.y), Color(0, 0, 0, 0.5))
	draw_colored_polygon(PackedVector2Array([Vector2(210, 30), Vector2(198, 40), Vector2(210, 40)]), Color(0.95, 0.9, 0.92))
	draw_rect(bub, Color(0.95, 0.9, 0.92))
	draw_rect(bub, Color(0.7, 0.1, 0.18), false, 2.0)
	draw_multiline_string(font, Vector2(216, 24), speech.substr(0, int(speech_shown)), HORIZONTAL_ALIGNMENT_LEFT, 90.0, 9, -1, Color(0.18, 0.03, 0.07))


func _draw_arena() -> void:
	draw_rect(box, Color(0.02, 0.0, 0.01))
	var hurt: bool = inv > 0.0 and mode == "enemy"
	draw_rect(box, RED if hurt else Color.WHITE, false, 2.0)
	draw_rect(box.grow(-3.0), RED_DARK, false, 1.0)
	for cx in [box.position.x - 1.0, box.end.x - 3.0]:
		for cy in [box.position.y - 1.0, box.end.y - 3.0]:
			draw_rect(Rect2(float(cx), float(cy), 4, 4), RED)
	match mode:
		"menu", "text":
			var n: int = int(text_shown)
			draw_multiline_string(font, Vector2(box.position.x + 9.0, box.position.y + 17.0), text_full.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 18.0, 10, -1, Color.WHITE)
		"list":
			for i in list_items.size():
				var y: float = box.position.y + 17.0 + i * 13.0
				var on: bool = i == list_idx
				draw_string(font, Vector2(box.position.x + 24.0, y), "* " + str(list_items[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, RED if on else Color.WHITE)
				if on:
					draw_texture(heart, Vector2(box.position.x + 11.0, y - 7.0))
		"attack":
			var bx: float = box.position.x + 9.0
			var bw: float = box.size.x - 18.0
			var by: float = box.position.y + 20.0
			draw_rect(Rect2(bx, by, bw, 20), Color(0.10, 0.03, 0.06))
			draw_rect(Rect2(bx + bw * 0.5 - 10.0, by, 20, 20), Color(0.55, 0.10, 0.17))
			draw_rect(Rect2(bx + bw * 0.5 - 4.0, by, 8, 20), Color(0.85, 0.2, 0.28))
			draw_rect(Rect2(bx + bw * 0.5 - 1.0, by, 2, 20), Color(1.0, 0.7, 0.72))
			draw_rect(Rect2(bx, by, bw, 20), Color.WHITE, false, 1.0)
			draw_rect(Rect2(bx + cur * bw - 1.5, by - 3.0, 3, 26), Color.WHITE)
			draw_string(font, Vector2(box.position.x, box.position.y + 14.0), "Z — удар", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 8, Color(0.85, 0.75, 0.78))
		"enemy", "dead":
			for b in bullets:
				var p: Vector2 = b["p"]
				match str(b["k"]):
					"needle":
						draw_colored_polygon(PackedVector2Array([p + Vector2(-1.5, -4.0), p + Vector2(1.5, -4.0), p + Vector2(0.0, 5.0)]), Color(0.95, 0.15, 0.25))
						draw_rect(Rect2(p.x - 0.5, p.y - 3.0, 1, 4), Color(1.0, 0.6, 0.65))
					"leaf":
						draw_colored_polygon(PackedVector2Array([p + Vector2(0.0, -4.0), p + Vector2(3.5, 0.0), p + Vector2(0.0, 4.0), p + Vector2(-3.5, 0.0)]), Color(0.9, 0.35, 0.2))
					_:
						draw_circle(p, 3.0, Color(0.95, 0.78, 0.4))
						draw_circle(p + Vector2(-0.7, -0.7), 1.2, Color(1.0, 0.95, 0.8))
			if mode == "dead":
				draw_texture(heart, soul - Vector2(3.5, 1.0), Color(1, 0.3, 0.3))
			elif inv <= 0.0 or int(t * 20.0) % 2 == 0:
				draw_texture(heart, soul - Vector2(3.5, 3.0))


func _draw_bottom_panel() -> void:
	# фон нижней панели
	draw_rect(Rect2(view.position.x, 142.0, view.size.x, 60.0), Color(0.05, 0.01, 0.03))
	draw_rect(Rect2(view.position.x, 142.0, view.size.x, 1.0), RED_DARK)
	draw_rect(Rect2(view.position.x, 143.0, view.size.x, 1.0), Color(0.2, 0.03, 0.07))
	# имя и HP
	draw_string(font, Vector2(14, 154), "%s  LV %d" % [Game.HERO_NAME.to_upper(), Game.lv], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	draw_string(font, Vector2(116, 154), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, RED)
	var wbar: float = float(Game.max_hp) * 1.5
	var frac: float = float(Game.hp) / float(Game.max_hp)
	draw_rect(Rect2(132, 146, wbar, 9), Color(0.22, 0.03, 0.07))
	draw_rect(Rect2(132, 146, wbar * frac, 9), Color(0.88, 0.12, 0.2))
	draw_rect(Rect2(132, 146, wbar * frac, 2), Color(1.0, 0.45, 0.5))
	draw_rect(Rect2(131, 145, wbar + 2.0, 11), Color.WHITE, false, 1.0)
	draw_string(font, Vector2(132.0 + wbar + 8.0, 154), "%d / %d" % [Game.hp, Game.max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	# кнопки
	var dim: float = 0.4 if mode in ["enemy", "enemy_intro", "dead", "none"] else 1.0
	var pulse: float = 0.5 + 0.5 * sin(t * 6.0)
	for i in 4:
		var r := Rect2(12 + i * 78, 159, 70, 18)
		var sel: bool = i == menu_idx and mode in ["menu", "text", "list", "attack"]
		var ready: bool = i == 3 and mercy >= 3
		var fill := Color(0.13, 0.02, 0.05, dim)
		var line := Color(0.50, 0.12, 0.18, dim)
		var txt := Color(0.85, 0.78, 0.82, dim)
		if sel:
			fill = Color(0.36, 0.04, 0.09, dim)
			line = Color(RED.r, RED.g, RED.b, dim)
			txt = Color(1, 1, 1, dim)
		if ready:
			line = Color(1.0, 0.35 + 0.3 * pulse, 0.4 + 0.3 * pulse, dim)
			txt = Color(1.0, 0.8, 0.84, dim)
		draw_rect(r, fill)
		draw_rect(r, line, false, 2.0)
		draw_texture(Art.icon(str(ICONS[i])), Vector2(r.position.x + 6.0, r.position.y + 5.0), Color(txt.r, txt.g, txt.b, dim))
		draw_string(font, Vector2(r.position.x + 12.0, r.position.y + 12.0), str(BTN_NAMES[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12.0, 8, txt)
