class_name Battle
extends Node2D
## Боевая система в стиле Undertale: меню действий -> фаза врага (bullet hell) -> снова меню.
## Данные боссов — в bosses.gd. Результат (сигнал finished):
## 0 — пощада, 1 — победа в бою, 2 — поражение, 3 — сценарное завершение боя (Хейн).

signal finished(result: int)

const BTN_NAMES := ["АТАКА", "ДЕЙСТВИЕ", "ЕДА", "ПОЩАДА"]
const ARENA := Rect2(88, 82, 144, 58)
const ARENA_SMALL := Rect2(122, 84, 76, 54)
const RED := Color(1.0, 0.23, 0.30)
const RED_DARK := Color(0.55, 0.10, 0.17)
const ICONS := ["attack", "act", "item", "mercy"]

var boss_id: String = "redwood"
var B: Dictionary = {}
var kind: String = "redwood"
var patterns: Array = []
var dmg_b: int = 4
var mercy_need: int = 3
var boss_hp: int = 60
var boss_alpha: float = 1.0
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
var pa: float = 0.0
var pb: float = 0.0
var pn: int = 0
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
	kind = str(B["kind"])
	patterns = B["patterns"]
	dmg_b = int(B["dmg"])
	mercy_need = int(B["mercy_need"])
	boss_hp = int(B["hp"])
	Game.play_track("boss")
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
		if ended:
			break
		if _script_due():
			await _scripted_end()


func _script_due() -> bool:
	var st: int = int(B.get("script_turns", 0))
	if st <= 0:
		return false
	return turn >= st or boss_hp <= int(float(B["hp"]) * 0.4)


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
	if mercy_need > 0 and mercy >= mercy_need and str(B["calm_flavor"]) != "":
		text_full = str(B["calm_flavor"])
	else:
		text_full = _pick_flavor()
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
	Game.sfx("attack")
	await _wait(0.12)
	Game.sfx("boss_hit")
	boss_hp = maxi(0, boss_hp - dmg)
	popup_val = dmg
	popup_t = 1.0
	show_bar = 1.6
	flash = 1.0
	shake = 0.2
	mode = "none"
	await _wait(0.9)
	if boss_hp <= 0:
		if int(B.get("script_turns", 0)) > 0:
			await _scripted_end()
		else:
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
	if a.get("food", false):
		var food: String = _cheapest_food()
		if food == "":
			await _say_box(str(a.get("nofood", "* Тебе нечем угостить.")))
			return false
		if acted.has(key):
			lines = ["* Ты уже угощала. Больше ничего не меняется."]
		else:
			Game.items[food] = int(Game.items[food]) - 1
	if int(a["mercy"]) > 0:
		if acted.has(key):
			if not a.get("food", false):
				lines = ["* Ты уже делала это. Больше ничего не меняется."]
		else:
			acted[key] = true
			mercy += 1
	for ln in lines:
		await _say_box(str(ln))
	if mercy_need > 0 and mercy >= mercy_need and not notified:
		notified = true
		await _say_box("* %s больше не хочет драться. Можно пощадить." % str(B["name"]))
	return true


## Самая дешёвая еда в сумке (её отдают при действии «Угостить»); пустая строка, если еды нет.
func _cheapest_food() -> String:
	var best: String = ""
	var best_price: int = 9999
	for id in Game.items:
		if int(Game.items[id]) > 0 and int(Game.ITEMS[id]["price"]) < best_price:
			best = str(id)
			best_price = int(Game.ITEMS[id]["price"])
	return best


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
		await _say_box("* Ты пытаешься убежать, но ноги не слушаются.")
		return true
	if mercy_need <= 0:
		await _say_box(str(B.get("no_mercy", "* Пощады здесь не будет.")))
		return true
	if mercy >= mercy_need:
		await _spare()
		return true
	await _say_box("* %s ещё не готов. Попробуй понять его." % str(B["name"]))
	return true


func _spare() -> void:
	mode = "none"
	await Game.say(B["spare_lines"])
	_end(0)


func _kill() -> void:
	mode = "none"
	await Game.say(B["kill_lines"])
	_end(1)


## Сценарный конец боя с Хейн: она рассыпается и остаётся только частица.
func _scripted_end() -> void:
	mode = "none"
	bullets.clear()
	var lines: Array = B["script_lines"]
	await Game.say(lines)
	Game.play_track("")
	Game.sfx("dissolve")
	var tw := create_tween()
	tw.tween_property(self, "boss_alpha", 0.0, 1.8)
	flash = 1.0
	shake = 0.4
	await tw.finished
	await _wait(0.3)
	await Game.say(B.get("script_after", []))
	_end(3)


# ---------------------------------------------------------------- фаза врага
func _speed() -> float:
	return 1.0 + 0.08 * turn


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
	var pat: String = str(patterns[turn % patterns.size()])
	var elapsed: float = 0.0
	pa = 0.0
	pb = 0.0
	pn = 0
	while elapsed < 6.0 and not ended:
		await get_tree().process_frame
		var d: float = get_process_delta_time()
		elapsed += d
		_move_soul(d)
		_run_pattern(pat, d)
		_update_bullets(d)
		if Game.hp <= 0:
			mode = "dead"
			await Game.heart_break(soul)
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


## Запускает нужный паттерн атак. pa / pb — таймеры, pn — счётчик выпущенных волн.
func _run_pattern(pat: String, d: float) -> void:
	pa -= d
	pb -= d
	var sp: float = _speed()
	match pat:
		"needles":
			if pa <= 0.0:
				pa = 0.24 / sp
				_spawn_needle()
		"leaves":
			if pa <= 0.0:
				pa = 0.42 / sp
				_spawn_leaf()
		"seeds":
			if pa <= 0.0:
				pa = 0.8 / sp
				_spawn_seed()
			if pb <= 0.0:
				pb = 1.9
				_spawn_fan()
		"wall":
			if pa <= 0.0:
				pa = 1.7 / sp
				_spawn_wall()
		"blades":
			if pa <= 0.0:
				pa = 0.55 / sp
				_spawn_blade()
		"sweep":
			if pa <= 0.0:
				pa = 0.17 / sp
				_spawn_sweep()
		"burst":
			if pa <= 0.0:
				pa = 1.5
				_spawn_burst()
		"spiral":
			if pa <= 0.0:
				pa = 0.14 / sp
				_spawn_spiral()
		"rain":
			if pa <= 0.0:
				pa = 0.13 / sp
				_spawn_drop()
		"bubbles":
			if pa <= 0.0:
				pa = 0.45 / sp
				_spawn_bubble()
		"wave":
			if pa <= 0.0:
				pa = 1.9
				_spawn_vwall()
		"ice":
			if pa <= 0.0:
				pa = 0.6 / sp
				_spawn_shard()
		"boulders":
			if pa <= 0.0:
				pa = 0.8 / sp
				_spawn_boulder()
		"pillars":
			if pa <= 0.0:
				pa = 1.1
				_spawn_pillar()


func _add(p: Vector2, v: Vector2, k: String, r: float, dmg: int) -> void:
	bullets.append({"p": p, "v": v, "k": k, "r": r, "dmg": dmg, "age": 0.0, "ph": randf() * TAU})


func _top_origin() -> Vector2:
	return Vector2(box.get_center().x, box.position.y - 6.0)


func _spawn_needle() -> void:
	var x: float = randf_range(box.position.x + 4.0, box.end.x - 4.0)
	_add(Vector2(x, box.position.y - 6.0), Vector2(0.0, randf_range(55.0, 80.0) * _speed()), "needle", 3.0, dmg_b)


func _spawn_leaf() -> void:
	var from_left: bool = randf() < 0.5
	var y: float = randf_range(box.position.y + 6.0, box.end.y - 6.0)
	var x: float = box.position.x - 6.0 if from_left else box.end.x + 6.0
	var vx: float = (52.0 if from_left else -52.0) * _speed()
	_add(Vector2(x, y), Vector2(vx, randf_range(-14.0, 14.0)), "leaf", 3.5, dmg_b)


func _spawn_seed() -> void:
	var origin: Vector2 = _top_origin()
	_add(origin, (soul - origin).normalized() * 62.0 * _speed(), "seed", 3.0, dmg_b)


func _spawn_fan() -> void:
	var origin: Vector2 = _top_origin()
	for a in [60.0, 75.0, 90.0, 105.0, 120.0]:
		_add(origin, Vector2.from_angle(deg_to_rad(float(a))) * 48.0 * _speed(), "seed", 3.0, dmg_b)


## Ряд шипов с проходом: нужно проскользнуть в «окно».
func _spawn_wall() -> void:
	var n: int = 7
	var gap: int = randi() % (n - 1)
	var step: float = (box.size.x - 10.0) / float(n)
	for k in n:
		if k == gap or k == gap + 1:
			continue
		var x: float = box.position.x + 5.0 + step * (float(k) + 0.5)
		_add(Vector2(x, box.position.y - 6.0), Vector2(0.0, 46.0 * _speed()), "needle", 3.5, dmg_b)


## Тонкие клинки летят в героиню с боков.
func _spawn_blade() -> void:
	var from_left: bool = randf() < 0.5
	var y: float = randf_range(box.position.y + 4.0, box.end.y - 4.0)
	var x: float = box.position.x - 8.0 if from_left else box.end.x + 8.0
	var p := Vector2(x, y)
	_add(p, (soul - p).normalized() * 86.0 * _speed(), "blade", 3.0, dmg_b)


## Качающийся веер звёзд сверху.
func _spawn_sweep() -> void:
	var ang: float = 90.0 + 48.0 * sin(float(pn) * 0.5)
	pn += 1
	_add(_top_origin(), Vector2.from_angle(deg_to_rad(ang)) * 58.0 * _speed(), "star", 3.5, dmg_b)


## Круговой залп звёзд из случайной точки сверху.
func _spawn_burst() -> void:
	var origin := Vector2(randf_range(box.position.x + 14.0, box.end.x - 14.0), box.position.y - 6.0)
	for k in 9:
		var a: float = 20.0 + float(k) * 17.5
		_add(origin, Vector2.from_angle(deg_to_rad(a)) * 46.0 * _speed(), "star", 3.5, dmg_b)


## Два вращающихся излучателя по углам сверху.
func _spawn_spiral() -> void:
	var a: float = 12.0 + 66.0 * (0.5 + 0.5 * sin(float(pn) * 0.35))
	pn += 1
	_add(Vector2(box.position.x + 4.0, box.position.y - 6.0), Vector2.from_angle(deg_to_rad(a)) * 52.0 * _speed(), "star", 3.5, dmg_b)
	_add(Vector2(box.end.x - 4.0, box.position.y - 6.0), Vector2.from_angle(deg_to_rad(180.0 - a)) * 52.0 * _speed(), "star", 3.5, dmg_b)


func _spawn_drop() -> void:
	var x: float = randf_range(box.position.x + 4.0, box.end.x - 4.0)
	_add(Vector2(x, box.position.y - 6.0), Vector2(0.0, randf_range(92.0, 118.0) * _speed()), "drop", 2.6, dmg_b)


func _spawn_bubble() -> void:
	var x: float = randf_range(box.position.x + 8.0, box.end.x - 8.0)
	_add(Vector2(x, box.end.y + 8.0), Vector2(0.0, -38.0 * _speed()), "bubble", 5.0, dmg_b)


## Вертикальная стена капель, плывущая сбоку, с проходом.
func _spawn_vwall() -> void:
	var from_left: bool = randf() < 0.5
	var n: int = 6
	var gap: int = randi() % (n - 1)
	var step: float = (box.size.y - 8.0) / float(n)
	var x: float = box.position.x - 8.0 if from_left else box.end.x + 8.0
	var vx: float = (42.0 if from_left else -42.0) * _speed()
	for k in n:
		if k == gap or k == gap + 1:
			continue
		_add(Vector2(x, box.position.y + 4.0 + step * (float(k) + 0.5)), Vector2(vx, 0.0), "orb", 3.5, dmg_b)


func _spawn_shard() -> void:
	var origin := Vector2(randf_range(box.position.x, box.end.x), box.position.y - 6.0)
	_add(origin, (soul - origin).normalized() * 78.0 * _speed(), "shard", 3.0, dmg_b)


func _spawn_boulder() -> void:
	var x: float = randf_range(box.position.x + 8.0, box.end.x - 8.0)
	_add(Vector2(x, box.position.y - 8.0), Vector2(0.0, 54.0 * _speed()), "rock", 6.0, dmg_b + 1)


## Колонна: сначала красная предупреждающая полоса, потом удар.
func _spawn_pillar() -> void:
	var x: float = clampf(soul.x + randf_range(-18.0, 18.0), box.position.x + 7.0, box.end.x - 7.0)
	bullets.append({"p": Vector2(x, box.get_center().y), "v": Vector2.ZERO, "k": "pillar", "r": 0.0, "dmg": dmg_b + 2, "age": 0.0, "x": x})


func _update_bullets(d: float) -> void:
	inv = maxf(0.0, inv - d)
	var zone: Rect2 = box.grow(26.0)
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		var age: float = float(b["age"]) + d
		b["age"] = age
		var k: String = str(b["k"])
		if k == "pillar":
			if age > 1.15:
				bullets.remove_at(i)
			elif age > 0.7 and inv <= 0.0 and absf(soul.x - float(b["x"])) < 7.5:
				_hurt(int(b["dmg"]))
			continue
		var p: Vector2 = b["p"]
		p += (b["v"] as Vector2) * d
		if k == "bubble":
			p.x += sin(age * 3.0 + float(b["ph"])) * 14.0 * d
		b["p"] = p
		if not zone.has_point(p):
			bullets.remove_at(i)
		elif inv <= 0.0 and p.distance_to(soul) < float(b["r"]) + 2.5:
			_hurt(int(b["dmg"]))


func _hurt(dmg: int) -> void:
	Game.hp = maxi(0, Game.hp - dmg)
	inv = 1.0
	shake = 0.25
	Game.sfx("hit")


# ---------------------------------------------------------------- рисование
func _draw() -> void:
	_draw_background()
	_draw_boss()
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


## Рисует босса по его kind (см. bosses.gd).
func _draw_boss() -> void:
	var calm: bool = mercy_need > 0 and mercy >= mercy_need
	var f: float = 1.0 + flash * 2.0
	match kind:
		"redwood":
			Art.draw_redwood(self, Vector2(160.0, 76.0), "battle", 1 if calm else 0, t, flash)
		"hane":
			var tex: ImageTexture = Art.tex("hane_battle")
			var bob: float = roundf(sin(t * 1.6) * 1.5)
			draw_circle(Vector2(160, 46), 40.0, Color(0.7, 0.1, 0.2, 0.06 * boss_alpha))
			draw_circle(Vector2(160, 46), 28.0, Color(0.8, 0.12, 0.25, 0.06 * boss_alpha))
			draw_texture(tex, Vector2(160.0 - tex.get_width() * 0.5, 78.0 - tex.get_height() + bob), Color(f, f, f, boss_alpha))
			if boss_alpha < 0.99:
				for i in 16:
					var ph: float = fmod(t * 34.0 + float(i) * 11.0, 64.0)
					var px: float = 160.0 + sin(float(i) * 7.1 + t * 2.0) * 20.0
					draw_rect(Rect2(px, 78.0 - ph, 2, 2), Color(1.0, 0.45, 0.6, (1.0 - boss_alpha) * (1.0 - ph / 64.0)))
		"particle":
			_draw_particle(calm, f)
		"spirit":
			Art.draw_spirit(self, 160.0, 46.0, t, calm, f, 1.0)
		"golem":
			Art.draw_golem(self, 160.0, 78.0, t, calm, f, 1.0)


func _draw_particle(calm: bool, f: float) -> void:
	var tex: ImageTexture = Art.tex("particle")
	var c := Vector2(160.0, 46.0)
	var sc: float = 1.0 + 0.04 * sin(t * 3.0)
	var rot: float = t * (0.15 if calm else 0.45)
	draw_circle(c, 38.0, Color(0.8, 0.1, 0.25, 0.07))
	draw_set_transform(c, rot, Vector2(sc, sc))
	var m: Color = Color(f, f, f, 1.0) if not calm else Color(0.85 * f, 0.95 * f, 1.0 * f, 1.0)
	draw_texture(tex, -Vector2(tex.get_width(), tex.get_height()) * 0.5, m)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 4:
		var a: float = t * 1.2 + float(i) * TAU / 4.0
		Art.draw_star(self, c + Vector2(cos(a) * 40.0, sin(a) * 22.0), 3.0, Color(1.0, 0.5, 0.65, 0.9))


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
	for cx in [box.position.x, box.end.x]:
		for cy in [box.position.y, box.end.y]:
			UIKit.diamond(self, Vector2(float(cx), float(cy)), 2.6, RED)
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
				_draw_bullet(b)
			if mode == "dead":
				draw_texture(heart, soul - Vector2(3.5, 1.0), Color(1, 0.3, 0.3))
			elif inv <= 0.0 or int(t * 20.0) % 2 == 0:
				draw_texture(heart, soul - Vector2(3.5, 3.0))


func _draw_bullet(b: Dictionary) -> void:
	var p: Vector2 = b["p"]
	var v: Vector2 = b["v"]
	match str(b["k"]):
		"needle":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-1.5, -4.0), p + Vector2(1.5, -4.0), p + Vector2(0.0, 5.0)]), Color(0.95, 0.15, 0.25))
			draw_rect(Rect2(p.x - 0.5, p.y - 3.0, 1, 4), Color(1.0, 0.6, 0.65))
		"leaf":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0.0, -4.0), p + Vector2(3.5, 0.0), p + Vector2(0.0, 4.0), p + Vector2(-3.5, 0.0)]), Color(0.9, 0.35, 0.2))
		"blade":
			var dir: Vector2 = v.normalized() if v.length() > 0.01 else Vector2.DOWN
			draw_line(p - dir * 6.0, p + dir * 6.0, Color(0.95, 0.2, 0.3), 2.0)
			draw_line(p - dir * 4.0, p + dir * 4.0, Color(1.0, 0.75, 0.8), 1.0)
		"star":
			Art.draw_star(self, p, 2.6, Color(1.0, 0.45, 0.62))
			draw_rect(Rect2(p.x - 0.5, p.y - 0.5, 1, 1), Color.WHITE)
		"drop":
			draw_rect(Rect2(p.x - 1.0, p.y - 4.0, 2, 6), Color(0.55, 0.8, 1.0))
			draw_rect(Rect2(p.x - 0.5, p.y - 4.0, 1, 2), Color.WHITE)
		"bubble":
			draw_arc(p, 5.0, 0.0, TAU, 14, Color(0.7, 0.9, 1.0), 1.5)
			draw_circle(p + Vector2(-1.5, -1.5), 1.0, Color.WHITE)
		"orb":
			draw_circle(p, 3.0, Color(0.55, 0.8, 1.0))
			draw_circle(p + Vector2(-1.0, -1.0), 1.0, Color.WHITE)
		"shard":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0.0, -4.0), p + Vector2(2.5, 0.0), p + Vector2(0.0, 4.0), p + Vector2(-2.5, 0.0)]), Color(0.7, 0.9, 1.0))
		"rock":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-5.0, 2.0), p + Vector2(-3.0, -4.0), p + Vector2(2.0, -5.0), p + Vector2(5.0, -1.0), p + Vector2(4.0, 4.0), p + Vector2(-1.0, 5.0)]), Color(0.42, 0.43, 0.52))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-3.0, -3.0), p + Vector2(1.0, -4.0), p + Vector2(0.0, -1.0)]), Color(0.65, 0.66, 0.76))
		"pillar":
			var x: float = float(b["x"])
			var age: float = float(b["age"])
			if age < 0.7:
				draw_rect(Rect2(x - 5.0, box.position.y, 10.0, box.size.y), Color(1.0, 0.3, 0.3, 0.10 + 0.10 * sin(age * 30.0)))
				draw_rect(Rect2(x - 0.5, box.position.y, 1.0, box.size.y), Color(1.0, 0.4, 0.4, 0.7))
			else:
				draw_rect(Rect2(x - 5.0, box.position.y, 10.0, box.size.y), Color(0.62, 0.6, 0.72))
				draw_rect(Rect2(x - 5.0, box.position.y, 3.0, box.size.y), Color(0.85, 0.84, 0.95))
		_:
			draw_circle(p, 3.0, Color(0.95, 0.78, 0.4))
			draw_circle(p + Vector2(-0.7, -0.7), 1.2, Color(1.0, 0.95, 0.8))


func _draw_bottom_panel() -> void:
	draw_rect(Rect2(view.position.x, 142.0, view.size.x, 60.0), Color(0.05, 0.01, 0.03))
	draw_rect(Rect2(view.position.x, 142.0, view.size.x, 1.0), RED_DARK)
	draw_rect(Rect2(view.position.x, 143.0, view.size.x, 1.0), Color(0.2, 0.03, 0.07))
	draw_string(font, Vector2(14, 154), "%s  LV %d" % [Game.HERO_NAME.to_upper(), Game.lv], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	draw_string(font, Vector2(116, 154), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, RED)
	var wbar: float = float(Game.max_hp) * 1.4
	var frac: float = float(Game.hp) / float(Game.max_hp)
	draw_rect(Rect2(132, 146, wbar, 9), Color(0.22, 0.03, 0.07))
	draw_rect(Rect2(132, 146, wbar * frac, 9), Color(0.88, 0.12, 0.2))
	draw_rect(Rect2(132, 146, wbar * frac, 2), Color(1.0, 0.45, 0.5))
	draw_rect(Rect2(131, 145, wbar + 2.0, 11), Color.WHITE, false, 1.0)
	draw_string(font, Vector2(132.0 + wbar + 8.0, 154), "%d / %d" % [Game.hp, Game.max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
	var dim: float = 0.4 if mode in ["enemy", "enemy_intro", "dead", "none"] else 1.0
	var pulse: float = 0.5 + 0.5 * sin(t * 6.0)
	for i in 4:
		var r := Rect2(12 + i * 78, 159, 70, 18)
		var sel: bool = i == menu_idx and mode in ["menu", "text", "list", "attack"]
		var is_ready: bool = i == 3 and mercy_need > 0 and mercy >= mercy_need
		UIKit.plate(self, r, sel or is_ready, dim, t)
		var txt := Color(1, 1, 1, dim) if (sel or is_ready) else Color(0.85, 0.78, 0.82, dim)
		if is_ready:
			txt = Color(1.0, 0.7 + 0.3 * pulse, 0.78, dim)
		draw_texture(Art.icon(str(ICONS[i])), Vector2(r.position.x + 14.0, r.position.y + 5.0), txt)
		draw_string(font, Vector2(r.position.x + 20.0, r.position.y + 12.0), str(BTN_NAMES[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 24.0, 8, txt)
