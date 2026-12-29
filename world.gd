class_name World
extends Node2D
## Режим исследования: ходьба, столкновения, персонажи, предметы, катсцены, переходы между локациями.

const EXT_X := 120.0

var room_id: String = "glade"
var rd: Dictionary = {}
var pos: Vector2 = Vector2(60, 100)
var facing: String = "down"
var moving: bool = false
var t: float = 0.0
var banner_t: float = 0.0
var solids: Array = []
var things: Array = []
var exits: Array = []
var trees: Array = []
var tufts: Array = []
var rocks: Array = []
var fringe: Array = []
var leaves: Array = []
var open_left: bool = false
var open_right: bool = false
var path_rect: Rect2 = Rect2(0, 86, 320, 30)
var view: Rect2 = Rect2(0, 0, 320, 180)
var vig: Sprite2D

# внешний вид комнаты
var tree_set: String = "red"
var pal: String = "forest"
var curse_k: float = 0.0  # 0 — обычный лес, 1 — самый тёмный (проклятие)
var fog_k: float = 0.0

# катсцены
var hane_on: bool = false
var hane_pos: Vector2 = Vector2.ZERO
var hane_alpha: float = 0.0
var shake_t: float = 0.0
var flash_t: float = 0.0

# спутница, погода, время суток
var owl_trail: Array = []
var owl_pos: Vector2 = Vector2.ZERO
var tod: int = 0  # 0 день, 1 вечер, 2 ночь, 3 утро
var wind_k: float = 0.0
var snow: Array = []
var pano_on: bool = false
var pano_t: float = 0.0
var fall_on: bool = false
var fall_t: float = 0.0
var _autosave_t: float = 0.0

var _leaving: bool = false
var _trig_busy: bool = false


func _ready() -> void:
	room_id = Game.room
	pos = Game.spawn
	view = Game.view_rect()
	_load_room()
	vig = Sprite2D.new()
	vig.texture = Art.vignette()
	vig.centered = false
	vig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vig.z_index = 50
	add_child(vig)
	for i in 34:
		leaves.append({
			"p": Vector2(randf_range(-EXT_X, 320.0 + EXT_X), randf_range(0.0, 180.0)),
			"v": randf_range(10.0, 22.0),
			"ph": randf() * TAU,
			"sz": randf_range(1.0, 2.5),
			"c": randi() % 3,
		})
	for i in 44:
		snow.append({"p": Vector2(randf_range(-EXT_X, 320.0 + EXT_X), randf_range(0.0, 180.0)), "v": randf_range(14.0, 30.0), "ph": randf() * TAU})
	owl_pos = pos + Vector2(-12.0, -6.0)
	_enter()


func _room_track() -> String:
	if tod == 2:
		return "night"
	var tr: String = str(rd["track"])
	if Npcs.cursed(Game.flags) and tr == "forest":
		return "dark"
	return tr


func _enter() -> void:
	Game.busy = true
	await Game.fade_to(0.0, 0.3)
	banner_t = 3.2
	Game.room_track = _room_track()
	Game.play_track(Game.room_track)
	Game.save_game(room_id, pos)
	if Game.revive_pending:
		Game.revive_pending = false
		Game.sfx("revive")
		await Game.say(["* Ты открываешь глаза. Решимость не угасла."])
	if str(rd.get("arrival", "")) == "lake" and not bool(Game.flags.get("fall", false)):
		await _lake_arrival()
	elif bool(Game.flags.get("owl_with", false)):
		var bk: String = "b_" + room_id
		if not bool(Game.flags.get(bk, false)):
			var bl: Array = Npcs.banter(room_id)
			if not bl.is_empty():
				Game.flags[bk] = true
				await Game.say(bl)
	if not Game.flags.get("intro", false):
		Game.flags["intro"] = true
		var h: String = Game.HERO_NAME
		await Game.say([
			"* Холодно. Пахнет хвоей и железом.",
			"* Ты открываешь глаза. Над тобой серое небо без солнца.",
			{"n": h, "t": "Где... я?"},
			"* Лес вокруг пылает багрянцем, но жара нет.",
			"* Нужно найти выход. Или хотя бы того, кто знает, где он.",
			"* (Стрелки — идти. Z — действие. X (держи) — бежать. C — меню.)",
		])
	Game.unlock()


# ---------------------------------------------------------------- загрузка комнаты
func _add_tree(p: Vector2, v: int, rng: RandomNumberGenerator) -> void:
	trees.append({"p": p, "v": v, "k": rng.randf()})


func _load_room() -> void:
	rd = Rooms.build(room_id, Game.flags)
	tree_set = str(rd["trees"])
	pal = str(rd["pal"])
	fog_k = float(rd["fog"])
	wind_k = float(rd.get("wind", 0.0))
	tod = int(Game.flags.get("tod", 0)) if bool(rd.get("tod", false)) else 0
	curse_k = float(rd["dark"]) if Npcs.cursed(Game.flags) else 0.0
	solids = []
	for s in rd["solids"]:
		solids.append(s)
	things = rd["things"]
	exits = rd["exits"]
	for th in things:
		if th.get("solid", false):
			solids.append(th["rect"])
	open_left = false
	open_right = false
	for e in exits:
		var er: Rect2 = e["rect"]
		if er.position.x < 0.0:
			open_left = true
		if er.position.x >= 300.0:
			open_right = true
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rd["seed"])
	trees = []
	var x0: float = -EXT_X - 20.0
	var x1: float = 320.0 + EXT_X + 20.0
	for row in 3:
		var x: float = x0
		while x < x1:
			_add_tree(Vector2(x + rng.randf_range(-3.0, 3.0), 32.0 + row * 6.0 + rng.randf_range(-2.0, 2.0)), rng.randi_range(0, 2), rng)
			x += rng.randf_range(10.0, 15.0)
	for row in 4:
		var x2: float = x0
		while x2 < x1:
			_add_tree(Vector2(x2 + rng.randf_range(-3.0, 3.0), 186.0 + row * 10.0 + rng.randf_range(-2.0, 3.0)), rng.randi_range(3, 5), rng)
			x2 += rng.randf_range(10.0, 15.0)
	if not open_left:
		_fill_side(rng, x0, 12.0)
	if not open_right and not rd.has("cliff"):
		_fill_side(rng, 308.0, x1)
	for p in rd["inner"]:
		var pv: Vector2 = p
		_add_tree(pv, 1, rng)
		solids.append(Rect2(pv.x - 4.0, pv.y - 5.0, 8.0, 5.0))
	trees.sort_custom(func(a, b): return a["p"].y < b["p"].y)
	var lx: float = -EXT_X - 10.0 if open_left else 0.0
	var rx: float = 320.0 + EXT_X + 10.0 if open_right else 320.0
	if rd.has("cliff"):
		rx = 276.0
	var pr: Rect2 = rd["path"]
	path_rect = Rect2(lx, pr.position.y, rx - lx, pr.size.y)
	fringe = []
	var fx: float = path_rect.position.x
	while fx < path_rect.end.x:
		fringe.append(Rect2(fx, path_rect.position.y - rng.randi_range(0, 2), 2.0 + rng.randi_range(0, 2), 2.0))
		fringe.append(Rect2(fx, path_rect.end.y - rng.randi_range(0, 1), 2.0 + rng.randi_range(0, 2), 2.0 + rng.randi_range(0, 1)))
		fx += 3.0
	tufts = []
	for i in 110:
		var tp := Vector2(rng.randf_range(-EXT_X, 320.0 + EXT_X), rng.randf_range(50.0, 172.0))
		if path_rect.grow(3.0).has_point(tp):
			continue
		if rd.has("water") and (rd["water"] as Rect2).grow(8.0).has_point(tp):
			continue
		tufts.append({"p": tp, "v": rng.randi_range(0, 5)})
	rocks = []
	if rd.has("water") and not rd.has("lake"):
		var w: Rect2 = rd["water"]
		var yy: float = w.position.y + 4.0
		while yy < w.end.y - 2.0:
			rocks.append(Vector2(w.position.x - 5.0 + rng.randf_range(-2.0, 1.0), yy))
			rocks.append(Vector2(w.end.x + rng.randf_range(0.0, 3.0), yy + 3.0))
			yy += rng.randf_range(7.0, 13.0)


func _fill_side(rng: RandomNumberGenerator, xa: float, xb: float) -> void:
	var y: float = 52.0
	while y < 160.0:
		var x: float = xa
		while x < xb:
			_add_tree(Vector2(x + rng.randf_range(-3.0, 3.0), y + rng.randf_range(-2.0, 2.0)), rng.randi_range(0, 2), rng)
			x += rng.randf_range(11.0, 16.0)
		y += rng.randf_range(9.0, 13.0)


# ---------------------------------------------------------------- логика
func _process(delta: float) -> void:
	t += delta
	view = Game.view_rect()
	vig.position = view.position
	vig.scale = view.size / Vector2(160.0, 90.0)
	banner_t = maxf(0.0, banner_t - delta)
	flash_t = maxf(0.0, flash_t - delta * 2.0)
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - delta)
		position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_t * 8.0
	else:
		position = Vector2.ZERO
	_update_leaves(delta)
	_update_extras(delta)
	if Game.busy or _leaving:
		moving = false
	else:
		_move(delta)
		if Input.is_action_just_pressed("confirm"):
			_interact()
		elif Input.is_action_just_pressed("menu"):
			Game.open_menu(pos)
	queue_redraw()


func _update_extras(delta: float) -> void:
	if pano_on:
		pano_t += delta
	if bool(Game.flags.get("owl_with", false)):
		if owl_trail.is_empty() or pos.distance_to(owl_trail[owl_trail.size() - 1]) > 1.5:
			owl_trail.append(pos)
			if owl_trail.size() > 40:
				owl_trail.remove_at(0)
		var tgt: Vector2 = pos + Vector2(-12.0, -6.0)
		if owl_trail.size() > 14:
			tgt = (owl_trail[owl_trail.size() - 14] as Vector2) + Vector2(-6.0, -2.0)
		owl_pos = owl_pos.lerp(tgt, minf(1.0, delta * 6.0))
	for sn in snow:
		var p: Vector2 = sn["p"]
		p.y += float(sn["v"]) * delta
		p.x += (wind_k * 25.0 + sin(t + float(sn["ph"])) * 6.0) * delta
		if p.y > view.end.y + 4.0:
			p.y = view.position.y - 4.0
			p.x = randf_range(view.position.x, view.end.x)
		if p.x > view.end.x + 4.0:
			p.x = view.position.x - 4.0
		sn["p"] = p
	_autosave_t += delta
	if _autosave_t >= 15.0 and not Game.busy and not _leaving:
		_autosave_t = 0.0
		Game.save_game(room_id, pos)


func _update_leaves(d: float) -> void:
	for l in leaves:
		var p: Vector2 = l["p"]
		p.y += float(l["v"]) * d
		p.x += (sin(t * 1.2 + float(l["ph"])) * 14.0 + 6.0) * d
		if p.y > view.end.y + 4.0:
			p.y = view.position.y - 4.0
			p.x = randf_range(view.position.x, view.end.x)
		if p.x > view.end.x + 4.0:
			p.x = view.position.x - 4.0
		l["p"] = p


func _move(delta: float) -> void:
	var dir := Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
	moving = dir != Vector2.ZERO
	if not moving:
		return
	var fx: String = "right" if dir.x > 0.0 else "left"
	var fy: String = "down" if dir.y > 0.0 else "up"
	if dir.x != 0.0 and dir.y == 0.0:
		facing = fx
	elif dir.y != 0.0 and dir.x == 0.0:
		facing = fy
	elif facing != fx and facing != fy:
		facing = fx
	var spd: float = 52.0
	if Input.is_action_pressed("cancel"):
		spd = 95.0
	dir = dir.normalized() * spd * delta
	var nx: Vector2 = pos + Vector2(dir.x, 0.0)
	if not _blocked(nx):
		pos = nx
	var ny: Vector2 = pos + Vector2(0.0, dir.y)
	if not _blocked(ny):
		pos = ny
	var hb := Rect2(pos.x - 4.0, pos.y - 5.0, 8.0, 5.0)
	for e in exits:
		if hb.intersects(e["rect"]):
			_take_exit(e)
			return
	if rd.has("trigger") and not _trig_busy:
		var tr: Dictionary = rd["trigger"]
		if hb.intersects(tr["rect"]):
			_run_trigger(str(tr["id"]))


func _blocked(p: Vector2) -> bool:
	var hb := Rect2(p.x - 4.0, p.y - 5.0, 8.0, 5.0)
	for r: Rect2 in solids:
		if hb.intersects(r):
			return true
	return false


func _take_exit(e: Dictionary) -> void:
	_leaving = true
	Game.busy = true
	await Game.fade_to(1.0, 0.25)
	Game.goto_room(str(e["to"]), e["spawn"])


func _interact() -> void:
	var f := Vector2(0, 1)
	match facing:
		"up":
			f = Vector2(0, -1)
		"left":
			f = Vector2(-1, 0)
		"right":
			f = Vector2(1, 0)
	var c: Vector2 = pos + Vector2(0, -4) + f * 9.0
	var probe := Rect2(c - Vector2(5, 5), Vector2(10, 10))
	if bool(Game.flags.get("owl_with", false)):
		var orect := Rect2(owl_pos.x - 9.0, owl_pos.y - 15.0, 18.0, 18.0)
		if probe.intersects(orect):
			_use_owl()
			return
	for th in things:
		if not th.get("inter", true):
			continue
		var r: Rect2 = th["rect"]
		if probe.intersects(r.grow(2.0)):
			_use(th)
			return


func _use_owl() -> void:
	Game.busy = true
	Game.sfx("select")
	await _npc("owl_comp")
	if is_queued_for_deletion():
		return
	Game.unlock()


func _use(th: Dictionary) -> void:
	Game.busy = true
	Game.sfx("select")
	var kind: String = str(th["kind"])
	var text: Array = th.get("text", [])
	match kind:
		"campfire":
			await _campfire()
		"npc":
			await _npc(str(th["npc"]))
		"pile":
			await _pile()
		"boss":
			await _fight_redwood()
		"particle":
			await _fight_particle(false)
		"spirit":
			await _fight_spirit()
		"spirit_npc":
			await _npc("spirit_npc")
		"frost":
			await _fight_frost()
		"echo":
			await _fight_echo()
		"eagle":
			await _fight_eagle()
		"moth":
			await _fight_moth()
		"puppet":
			await _fight_puppet()
		"mirror":
			await _fight_mirror()
		"golem":
			await _fight_golem()
		"stump_big":
			await Game.say(["* Огромный тёмный пень. Он тёплый, как будто ещё помнит жизнь."])
		"rubble":
			await _rescue(str(th["npc"]))
		_:
			if Story.FIGHTS.has(kind):
				await _fight_story(kind)
			elif not text.is_empty():
				await Game.say(text)
	if is_queued_for_deletion():
		return
	Game.unlock()


func _campfire() -> void:
	if bool(Game.flags.get("fall", false)) and not bool(Game.flags.get("slept", false)) and room_id == "crystal_lake":
		await _camp_sleep()
		return
	Game.hp = Game.max_hp
	var saved: bool = Game.save_game(room_id, pos)
	Game.sfx("heal")
	var first: String = "* Костёр горит без дыма. Тепло наполняет тебя силами."
	if room_id == "dark2":
		first = "* Лагерный костёр трещит. Рядом с ним почти не страшно."
	var note: String = "* HP восстановлено. Игра сохранена." if saved else "* HP восстановлено. (Сохранение отключено.)"
	await Game.say([first, note])


func _pile() -> void:
	Game.flags["pile"] = true
	Game.money += 12
	Game.sfx("coin")
	await Game.say([
		"* Ты разгребаешь красные листья.",
		"* Под ними лежат монеты — кто-то их потерял. (+12 монет)",
	])
	_load_room()


# ---------------------------------------------------------------- персонажи и магазины
func _npc(id: String) -> void:
	var st: int = Npcs.stage(Game.flags)
	var key: String = "t_%s_%d" % [id, st]
	var first: bool = not bool(Game.flags.get(key, false))
	Game.flags[key] = true
	var lines: Array = Npcs.talk(id, st, first)
	if not lines.is_empty():
		await Game.say(lines)
	if first:
		var g: Dictionary = Npcs.gift(id, st)
		var gk: String = "gift_%s_%d" % [id, st]
		if not g.is_empty() and not bool(Game.flags.get(gk, false)):
			Game.flags[gk] = true
			var item: String = str(g["item"])
			Game.items[item] = int(Game.items.get(item, 0)) + 1
			Game.sfx("coin")
			await Game.say([str(g["text"])])
	var sh: Dictionary = Npcs.shop(id)
	if not sh.is_empty():
		await _shop(sh)


func _shop(sh: Dictionary) -> void:
	var who: String = str(sh["name"])
	var ids: Array = sh["items"]
	while true:
		var opts: Array = []
		for id in ids:
			opts.append("%s — %d" % [Loc.t(Game.ITEMS[id]["name"]), Game.ITEMS[id]["price"]])
		opts.append("Уйти")
		var c: int = await Game.ask(Loc.t("%s Монет: %d") % [Loc.t(str(sh["ask"])), Game.money], opts, who)
		if c < 0 or c >= ids.size():
			break
		var iid: String = str(ids[c])
		var price: int = int(Game.ITEMS[iid]["price"])
		if Game.money < price:
			Game.sfx("back")
			await Game.say([str(sh["poor"])], who)
		else:
			Game.money -= price
			Game.items[iid] = int(Game.items.get(iid, 0)) + 1
			Game.sfx("coin")
			await Game.say([str(sh["buy"])], who)
	await Game.say([str(sh["bye"])], who)


# ---------------------------------------------------------------- бои и катсцены
func _finish_boss(flag: String, res: int, coins_ok: int, coins_kill: int, ok_text: Array, kill_text: Array) -> void:
	Game.flags[flag] = "spared" if res == 0 else "killed"
	var coins: int = coins_ok if res == 0 else coins_kill
	Game.money += coins
	var lines: Array = (ok_text if res == 0 else kill_text).duplicate()
	lines.append(Loc.t("* Получено монет: %d.") % coins)
	Game.level_up()
	lines.append(Loc.t("* LV UP! Максимум HP +4 (теперь %d). HP восстановлено.") % Game.max_hp)
	await Game.say(lines)
	_load_room()
	Game.room_track = _room_track()
	Game.play_track(Game.room_track)
	Game.save_game(room_id, pos)


func _fight_redwood() -> void:
	var st: String = str(Game.flags.get("boss1", ""))
	if st == "spared":
		await Game.say(["* Старый Багрянник дремлет. Иглы на его ветвях больше не дрожат."])
		return
	var b: String = "Багрянник"
	await Game.say([
		{"n": b, "t": "Кто... идёт... по моим корням?"},
		{"n": b, "t": "Ты... пахнешь... дождём. Давно... не было дождя."},
		{"n": b, "t": "Останься... со мной. Лес... должен... быть... полным."},
	])
	var res: int = await Game.start_battle("redwood")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("boss1", res, 30, 20,
		["* Путь на восток открыт. Но лес вокруг будто потемнел."],
		["* Путь на восток открыт. Лес вокруг тяжело молчит."])


func _run_trigger(id: String) -> void:
	_trig_busy = true
	Game.busy = true
	if id == "hane":
		await _cutscene_hane()
	elif id == "finale":
		await _finale()
	elif id == "fog_owl":
		await _fog_owl()
	elif id == "summit":
		await _summit()
	elif id == "well":
		await _well_intro()
	elif Story.SCENES.has(id):
		await _story_scene(id)
	if is_queued_for_deletion():
		return
	_trig_busy = false
	Game.unlock()


## Засада: Хейн нападает, бой с ней обрывается, остаётся только частица (босс Осколок).
func _cutscene_hane() -> void:
	var h: String = Game.HERO_NAME
	Game.room_track = "tension"
	Game.play_track("tension")
	await Game.say([
		"* Лес замирает. Ни шороха, ни ветра.",
		{"n": h, "t": "Что-то не так..."},
	])
	hane_on = true
	hane_alpha = 0.0
	hane_pos = Vector2(pos.x + 70.0, pos.y)
	Game.sfx("sparkle")
	var tw := create_tween()
	tw.tween_property(self, "hane_alpha", 1.0, 0.7)
	await tw.finished
	await Game.say([
		{"n": "Хейн", "t": "Нашла."},
		{"n": h, "t": "Кто ты?.."},
		{"n": "Хейн", "t": "Не бойся. Сейчас будет больно, но совсем недолго."},
	])
	Game.sfx("attack")
	var tw2 := create_tween()
	tw2.tween_property(self, "hane_pos", Vector2(pos.x + 14.0, pos.y), 0.12)
	await tw2.finished
	shake_t = 0.5
	flash_t = 1.0
	Game.sfx("boss_hit")
	await Game.say([
		"* Ты едва успеваешь уклониться. Хейн отступает на шаг и улыбается.",
		{"n": "Хейн", "t": "Давай посмотрим, что ты помнишь."},
	])
	var res: int = await Game.start_battle("hane")
	if res == 2 or is_queued_for_deletion():
		return
	hane_on = false
	Game.flags["hane_met"] = true
	await Game.say(["* Хейн исчезла. Остались лишь пыль звёзд и вращающаяся частица.", "* Она тянется к тебе."])
	await _fight_particle(true)


func _fight_particle(from_cutscene: bool) -> void:
	if not from_cutscene:
		await Game.say(["* Частица всё ещё висит в воздухе. Она тянется к тебе."])
	var res: int = await Game.start_battle("particle")
	if res == 2 or is_queued_for_deletion():
		return
	Game.flags["particle"] = "spared" if res == 0 else "killed"
	var coins: int = 40 if res == 0 else 30
	Game.money += coins
	Game.sfx("sparkle")
	var tw := create_tween()
	tw.tween_property(self, "curse_k", 0.0, 3.0)
	Game.level_up()
	await Game.say([
		"* Бордовый свет уходит из деревьев. Лес выдыхает, и становится тепло.",
		Loc.t("* Получено монет: %d.") % coins,
		Loc.t("* LV UP! Максимум HP +4 (теперь %d). HP восстановлено.") % Game.max_hp,
		"* Тропа на восток открыта.",
	])
	_load_room()
	curse_k = 0.0
	Game.room_track = _room_track()
	Game.play_track(Game.room_track)
	Game.save_game(room_id, pos)


func _fight_spirit() -> void:
	var d: String = "Дух реки"
	await Game.say([
		"* Лёд под ногами звенит. Из-под него поднимается холодное сияние.",
		{"n": d, "t": "Кто... идёт... по моей воде?"},
		{"n": d, "t": "Все приходят и уходят... Побудь... со мной."},
	])
	var res: int = await Game.start_battle("spirit")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("spirit", res, 40, 30,
		["* Озеро затихает. Лёд на востоке тает, и тропа свободна."],
		["* Озеро замерзает в тишине. Лёд на востоке трескается, и тропа свободна."])


func _fight_golem() -> void:
	var s: String = "Страж"
	await Game.say([
		"* Земля вздрагивает. Каменная гора поднимает голову.",
		{"n": s, "t": "Стой..."},
		{"n": s, "t": "Хейн... велела... никого... не пускать."},
	])
	var res: int = await Game.start_battle("golem")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("golem", res, 50, 40,
		["* Каменная стена на востоке рассыпается. Дальше виден туман."],
		["* Каменная стена на востоке рассыпается. Дальше виден туман."])


func _finale() -> void:
	var h: String = Game.HERO_NAME
	Game.flags["finale"] = true
	Game.play_track("fog")
	await Game.say([
		{"n": h, "t": "Туман такой густой... Но я чувствую: дальше что-то важное."},
		"* Далеко на краю тумана мелькает силуэт в капюшоне.",
	])
	hane_on = true
	hane_pos = Vector2(318.0, 100.0)
	hane_alpha = 0.0
	var tw := create_tween()
	tw.tween_property(self, "hane_alpha", 0.5, 1.2)
	await tw.finished
	await Game.say([{"n": h, "t": "Хейн...?"}])
	var tw2 := create_tween()
	tw2.tween_property(self, "hane_alpha", 0.0, 1.4)
	await tw2.finished
	hane_on = false
	await Game.say([
		"* Силуэт растворяется в тумане.",
		"* Продолжение следует...",
		"* Спасибо, что играешь в unfr! Версия 0.3.",
		"* (Дальше пока ничего нет. Можешь погулять и поговорить с друзьями.)",
	])
	pos.x -= 16.0
	rd.erase("trigger")


# ---------------------------------------------------------------- рисование
func _draw() -> void:
	if fall_on:
		_draw_fall()
		if flash_t > 0.0:
			draw_rect(view, Color(1, 1, 1, flash_t * 0.8))
		return
	_draw_background()
	var dyn: Array = []
	for th in things:
		var r: Rect2 = th["rect"]
		dyn.append([r.end.y - 2.0, 1, th])
	dyn.append([pos.y, 2, null])
	if bool(Game.flags.get("owl_with", false)) and not pano_on:
		dyn.append([owl_pos.y + 8.0, 4, null])
	if hane_on:
		dyn.append([hane_pos.y, 3, null])
	dyn.sort_custom(func(a, b): return a[0] < b[0])
	var ti: int = 0
	for it in dyn:
		var y: float = it[0]
		while ti < trees.size() and float(trees[ti]["p"].y) < y:
			_draw_tree(trees[ti])
			ti += 1
		match int(it[1]):
			1:
				_draw_thing(it[2])
			2:
				_draw_player()
			3:
				_draw_hane()
			4:
				_draw_owl()
	while ti < trees.size():
		_draw_tree(trees[ti])
		ti += 1
	_draw_fog_and_leaves()
	_draw_weather()
	if curse_k > 0.0:
		draw_rect(view, Color(0.18, 0.0, 0.08, 0.24 * curse_k))
	if flash_t > 0.0:
		draw_rect(view, Color(1, 1, 1, flash_t * 0.8))
	_draw_banner()
	if pano_on:
		_draw_pano()


func _tints() -> Dictionary:
	var sky := Color(1, 1, 1).lerp(Color(0.55, 0.45, 0.62), curse_k)
	var ground := Color(1, 1, 1).lerp(Color(0.62, 0.52, 0.68), curse_k)
	if pal == "ice":
		sky = Color(0.78, 0.9, 1.0)
	elif pal == "stone":
		sky = Color(0.85, 0.85, 0.95)
	elif pal == "snow":
		sky = Color(0.9, 0.95, 1.0)
	elif pal == "crystal":
		sky = Color(0.6, 0.85, 1.0)
	elif pal == "dirt":
		sky = Color(0.9, 0.82, 0.82)
	if tod == 1:
		sky = Color(1.0, 0.62, 0.5)
		ground = Color(1.0, 0.82, 0.74)
	elif tod == 2:
		sky = Color(0.38, 0.42, 0.75)
		ground = Color(0.52, 0.56, 0.85)
	elif tod == 3:
		sky = Color(1.0, 0.84, 0.8)
		ground = Color(1.0, 0.92, 0.9)
	return {"sky": sky, "ground": ground}


func _draw_background() -> void:
	var tn: Dictionary = _tints()
	var gt: Color = tn["ground"]
	Art.draw_backdrop(self, view, t, (pos.x - 160.0) * -0.05, tn["sky"], 41.0)
	draw_texture_rect(Art.ground_for(pal), Rect2(view.position.x, 41.0, view.size.x, view.end.y - 41.0 + 4.0), true, gt)
	draw_texture_rect(Art.path_tile(), path_rect, true, gt)
	for f: Rect2 in fringe:
		draw_rect(f, Color(0.08, 0.06, 0.09))
	for tf in tufts:
		var p: Vector2 = tf["p"]
		draw_texture(Art.tuft(int(tf["v"])), p - Vector2(4.0, 7.0), gt)
	if rd.has("water"):
		_draw_water()
	if rd.has("bridge"):
		_draw_bridge()
	if rd.has("cliff"):
		_draw_cliff()
	if rd.has("barrier"):
		_draw_barrier()


func _draw_water() -> void:
	var w: Rect2 = rd["water"]
	if rd.has("lake"):
		draw_rect(Rect2(w.position.x, w.end.y, w.size.x, 3.0), Color(0.16, 0.22, 0.30))
		draw_rect(w, Color(0.18, 0.55, 0.66) if rd.has("crystal") else Color(0.26, 0.42, 0.58))
		var rowy: int = 0
		while rowy < int(w.size.y):
			var k: float = 0.5 + 0.5 * sin(t * 1.3 + rowy * 0.5)
			draw_rect(Rect2(w.position.x, w.position.y + rowy, w.size.x, 2.0), Color(0.6, 0.78, 0.92, 0.08 + 0.12 * k))
			rowy += 2
		for j in 14:
			var sx: float = fmod(t * (6.0 + j) + j * 41.0, w.size.x + 20.0) - 10.0
			draw_rect(Rect2(w.position.x + sx, w.position.y + 3.0 + float((j * 5) % int(w.size.y - 6.0)), 14, 1), Color(0.88, 0.95, 1.0, 0.7))
		return
	draw_rect(Rect2(w.position.x - 3.0, w.position.y, w.size.x + 6.0, w.size.y), Color(0.10, 0.10, 0.14))
	draw_rect(w, Color(0.30, 0.45, 0.60))
	var i: int = 0
	while i < int(w.size.y):
		var k2: float = 0.5 + 0.5 * sin(t * 1.6 + i * 0.45)
		draw_rect(Rect2(w.position.x, w.position.y + i, w.size.x, 2.0), Color(0.55, 0.72, 0.86, 0.10 + 0.14 * k2))
		i += 2
	for j in 12:
		var y: float = w.position.y + fmod(t * (10.0 + j * 2.0) + j * 17.0, w.size.y)
		draw_rect(Rect2(w.position.x + 4.0 + (j * 11) % 36, y, 8, 1), Color(0.86, 0.93, 0.98, 0.75))
	for j in 9:
		var fy: float = w.position.y + fmod(t * 22.0 + j * 5.0, 16.0)
		draw_rect(Rect2(w.position.x + 2.0 + (j * 7) % 44, fy, 5, 2), Color(0.95, 0.98, 1.0, 0.8))
	for rp: Vector2 in rocks:
		draw_rect(Rect2(rp.x, rp.y, 5, 3), Color(0.30, 0.30, 0.36))
		draw_rect(Rect2(rp.x, rp.y, 5, 1), Color(0.48, 0.48, 0.55))
		draw_rect(Rect2(rp.x + 1.0, rp.y + 3.0, 4, 1), Color(0.10, 0.10, 0.14))


func _draw_bridge() -> void:
	var b: Rect2 = rd["bridge"]
	draw_rect(Rect2(b.position.x, b.position.y + 2.0, b.size.x, b.size.y), Color(0.05, 0.04, 0.06, 0.5))
	draw_rect(b, Color(0.36, 0.26, 0.24))
	var bx: float = b.position.x
	var n: int = 0
	while bx < b.end.x:
		draw_rect(Rect2(bx, b.position.y, 1, b.size.y), Color(0.18, 0.12, 0.13))
		if n % 2 == 0:
			draw_rect(Rect2(bx + 1.0, b.position.y, 5, 1), Color(0.5, 0.38, 0.34))
		bx += 6.0
		n += 1
	for rail in [b.position.y - 3.0, b.end.y - 1.0]:
		draw_rect(Rect2(b.position.x - 2.0, float(rail), b.size.x + 4.0, 3.0), Color(0.24, 0.16, 0.16))
		draw_rect(Rect2(b.position.x - 2.0, float(rail), b.size.x + 4.0, 1.0), Color(0.42, 0.3, 0.28))
	for px in [b.position.x - 2.0, b.end.x - 1.0]:
		draw_rect(Rect2(float(px), b.position.y - 6.0, 3.0, 8.0), Color(0.2, 0.13, 0.13))
		draw_rect(Rect2(float(px), b.end.y - 4.0, 3.0, 8.0), Color(0.2, 0.13, 0.13))


func _draw_barrier() -> void:
	var br: Rect2 = rd["barrier"]
	var kind: String = str(rd.get("barrier_kind", "thorns"))
	var by: float = br.position.y + 8.0
	var k: int = 0
	while by < br.end.y + 12.0:
		var bxx: float = br.position.x + 4.0 + (k * 7) % 20
		if kind == "ice":
			draw_colored_polygon(PackedVector2Array([Vector2(bxx - 5.0, by + 10.0), Vector2(bxx + 5.0, by + 10.0), Vector2(bxx + 1.0, by - 14.0)]), Color(0.45, 0.65, 0.85))
			draw_colored_polygon(PackedVector2Array([Vector2(bxx - 2.0, by + 10.0), Vector2(bxx + 1.0, by + 10.0), Vector2(bxx, by - 12.0)]), Color(0.8, 0.92, 1.0))
		elif kind == "rocks":
			var rt: ImageTexture = Art.rock(1 + (k % 2))
			draw_texture(rt, Vector2(bxx - rt.get_width() * 0.5, by - rt.get_height() + 10.0))
		else:
			var cc: float = 0.55 + (k % 3) * 0.08
			draw_colored_polygon(PackedVector2Array([Vector2(bxx - 4.0, by + 10.0), Vector2(bxx + 4.0, by + 10.0), Vector2(bxx, by - 14.0)]), Color(cc * 0.6, 0.04, 0.08))
			draw_colored_polygon(PackedVector2Array([Vector2(bxx - 2.0, by + 10.0), Vector2(bxx + 1.0, by + 10.0), Vector2(bxx - 0.5, by - 12.0)]), Color(cc, 0.07, 0.13))
		by += 7.0
		k += 1


func _draw_tree(tr: Dictionary) -> void:
	var p: Vector2 = tr["p"]
	if p.x < view.position.x - 24.0 or p.x > view.end.x + 24.0 or p.y < view.position.y - 10.0 or p.y - 60.0 > view.end.y:
		return
	var tex: ImageTexture = Art.tree_set(tree_set, int(tr["v"]))
	var k: float = 0.85 + 0.2 * float(tr["k"])
	var tint := Color(1, 1, 1).lerp(Color(0.66, 0.56, 0.78), curse_k)
	if tod == 1:
		tint = Color(1.0, 0.82, 0.74)
	elif tod == 2:
		tint = Color(0.55, 0.6, 0.9)
	draw_texture(tex, Vector2(p.x - tex.get_width() * 0.5, p.y - tex.get_height()), Color(k * tint.r, k * tint.g, k * tint.b, 1.0))


func _shadow(c: Vector2, rad: float) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, rad, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_thing(th: Dictionary) -> void:
	var r: Rect2 = th["rect"]
	match str(th["kind"]):
		"campfire":
			var c := Vector2(r.position.x + r.size.x * 0.5, r.end.y - 2.0)
			for i in 8:
				var a: float = float(i) / 8.0 * TAU
				var sp := Vector2(c.x + cos(a) * 9.0, c.y - 2.0 + sin(a) * 4.5)
				draw_rect(Rect2(sp.x - 1.5, sp.y - 1.0, 4, 3), Color(0.32, 0.31, 0.38))
				draw_rect(Rect2(sp.x - 1.5, sp.y - 1.0, 4, 1), Color(0.5, 0.5, 0.58))
			draw_rect(Rect2(c.x - 7.0, c.y - 3.0, 14.0, 3.0), Color(0.30, 0.17, 0.10))
			draw_rect(Rect2(c.x - 5.0, c.y - 5.0, 10.0, 3.0), Color(0.40, 0.23, 0.12))
			var fl: float = sin(t * 12.0) * 1.5
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 5.0, c.y - 5.0), Vector2(c.x + fl * 0.4, c.y - 17.0 + fl), Vector2(c.x + 5.0, c.y - 5.0)]), Color(0.9, 0.3, 0.1))
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 3.0, c.y - 5.0), Vector2(c.x, c.y - 13.0 + fl * 0.6), Vector2(c.x + 3.0, c.y - 5.0)]), Color(1.0, 0.65, 0.2))
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 1.5, c.y - 5.0), Vector2(c.x, c.y - 9.0), Vector2(c.x + 1.5, c.y - 5.0)]), Color(1.0, 0.92, 0.55))
			for i in 4:
				var ph: float = fmod(t * 0.9 + i * 0.27, 1.0)
				draw_rect(Rect2(c.x - 4.0 + i * 3.0 + sin(t * 3.0 + i) * 2.0, c.y - 8.0 - ph * 22.0, 1, 1), Color(1.0, 0.7, 0.3, 1.0 - ph))
		"stump":
			draw_rect(Rect2(r.position.x + 1.0, r.position.y + 4.0, r.size.x - 2.0, r.size.y - 4.0), Color(0.30, 0.18, 0.15))
			draw_rect(Rect2(r.position.x, r.position.y + 1.0, r.size.x, 5.0), Color(0.45, 0.30, 0.24))
			draw_rect(Rect2(r.position.x + 3.0, r.position.y + 2.0, 8.0, 1.0), Color(0.25, 0.14, 0.12))
			draw_rect(Rect2(r.position.x + 2.0, r.position.y + 3.0, 10.0, 1.0), Color(0.34, 0.21, 0.18))
		"stump_big":
			draw_rect(Rect2(r.position.x + 1.0, r.position.y + 5.0, r.size.x - 2.0, r.size.y - 5.0), Color(0.24, 0.13, 0.12))
			draw_rect(Rect2(r.position.x, r.position.y + 1.0, r.size.x, 8.0), Color(0.38, 0.24, 0.2))
			draw_rect(Rect2(r.position.x + 5.0, r.position.y + 3.0, r.size.x - 10.0, 1.0), Color(0.22, 0.12, 0.1))
		"sign":
			draw_rect(Rect2(r.position.x + 3.0, r.position.y + 3.0, 2, r.size.y - 3.0), Color(0.28, 0.17, 0.15))
			draw_rect(Rect2(r.position.x - 3.0, r.position.y - 2.0, r.size.x + 6.0, 7.0), Color(0.42, 0.28, 0.24))
			draw_rect(Rect2(r.position.x - 3.0, r.position.y - 2.0, r.size.x + 6.0, 1.0), Color(0.58, 0.42, 0.36))
			draw_rect(Rect2(r.position.x - 1.0, r.position.y + 1.0, r.size.x + 2.0, 1.0), Color(0.22, 0.13, 0.12))
			draw_rect(Rect2(r.position.x - 1.0, r.position.y + 3.0, r.size.x - 2.0, 1.0), Color(0.22, 0.13, 0.12))
		"lantern":
			var lx: float = r.position.x + r.size.x * 0.5
			draw_rect(Rect2(lx - 1.0, r.position.y + 4.0, 2, r.size.y - 4.0), Color(0.22, 0.15, 0.16))
			draw_rect(Rect2(lx - 3.0, r.position.y, 6, 6), Color(0.14, 0.09, 0.10))
			draw_rect(Rect2(lx - 2.0, r.position.y + 1.0, 4, 4), Color(1.0, 0.82, 0.45, 0.9 - 0.15 * sin(t * 9.0 + lx)))
			draw_rect(Rect2(lx - 3.0, r.position.y - 1.0, 6, 1), Color(0.3, 0.2, 0.2))
		"rock":
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), r.size.x * 0.6)
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y), Vector2(r.position.x + 2.0, r.position.y + 2.0), Vector2(r.position.x + r.size.x * 0.5, r.position.y), Vector2(r.end.x - 1.0, r.position.y + 3.0), Vector2(r.end.x, r.end.y)]), Color(0.26, 0.26, 0.32))
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 2.0, r.position.y + 3.0), Vector2(r.position.x + r.size.x * 0.5, r.position.y + 1.0), Vector2(r.position.x + r.size.x * 0.5 + 2.0, r.position.y + 4.0)]), Color(0.42, 0.42, 0.50))
		"boulder":
			var bt: ImageTexture = Art.rock(1)
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), r.size.x * 0.55)
			draw_texture(bt, Vector2(r.position.x + r.size.x * 0.5 - bt.get_width() * 0.5, r.end.y - bt.get_height()))
		"log":
			draw_rect(Rect2(r.position.x, r.position.y + 2.0, r.size.x, r.size.y - 2.0), Color(0.26, 0.14, 0.13))
			draw_rect(Rect2(r.position.x, r.position.y + 2.0, r.size.x, 2.0), Color(0.40, 0.24, 0.20))
			draw_rect(Rect2(r.position.x - 1.0, r.position.y + 2.0, 3, r.size.y - 2.0), Color(0.50, 0.32, 0.26))
			draw_rect(Rect2(r.position.x + 8.0, r.position.y + 4.0, 6, 1), Color(0.18, 0.09, 0.09))
		"tent":
			var tx: float = r.position.x + r.size.x * 0.5
			_shadow(Vector2(tx, r.end.y), r.size.x * 0.6)
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y), Vector2(tx, r.position.y - 2.0), Vector2(r.end.x, r.end.y)]), Color(0.36, 0.22, 0.22))
			draw_colored_polygon(PackedVector2Array([Vector2(tx - 1.0, r.position.y), Vector2(tx, r.position.y - 2.0), Vector2(r.end.x, r.end.y), Vector2(tx + 3.0, r.end.y)]), Color(0.26, 0.15, 0.16))
			draw_colored_polygon(PackedVector2Array([Vector2(tx - 4.0, r.end.y), Vector2(tx, r.end.y - 10.0), Vector2(tx + 4.0, r.end.y)]), Color(0.08, 0.04, 0.06))
		"crate":
			draw_rect(r, Color(0.40, 0.27, 0.20))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color(0.55, 0.40, 0.30))
			draw_rect(Rect2(r.position.x, r.end.y - 2.0, r.size.x, 2.0), Color(0.22, 0.13, 0.10))
			draw_rect(Rect2(r.position.x + 2.0, r.position.y + 2.0, 1, r.size.y - 4.0), Color(0.25, 0.15, 0.11))
			draw_rect(Rect2(r.end.x - 3.0, r.position.y + 2.0, 1, r.size.y - 4.0), Color(0.25, 0.15, 0.11))
		"mushroom":
			var mx: float = r.position.x + 3.0
			draw_rect(Rect2(mx - 1.0, r.position.y + 3.0, 2, 3), Color(0.82, 0.80, 0.86))
			draw_rect(Rect2(mx - 3.0, r.position.y, 6, 3), Color(0.45, 0.62, 0.78))
			draw_rect(Rect2(mx - 2.0, r.position.y - 1.0, 4, 1), Color(0.62, 0.80, 0.92))
			draw_circle(Vector2(mx, r.position.y + 1.0), 6.0 + 1.0 * sin(t * 2.0 + mx), Color(0.45, 0.7, 0.9, 0.07))
		"thorns":
			for i in 5:
				var tx2: float = r.position.x + 2.0 + i * 3.0
				var hh: float = 7.0 + float((i * 5) % 4)
				draw_colored_polygon(PackedVector2Array([Vector2(tx2 - 2.0, r.end.y), Vector2(tx2 + 2.0, r.end.y), Vector2(tx2 + float(i % 2) - 0.5, r.end.y - hh)]), Color(0.45, 0.05, 0.10))
				draw_rect(Rect2(tx2, r.end.y - hh + 1.0, 1, hh - 2.0), Color(0.7, 0.12, 0.2))
		"spirit_npc":
			Art.draw_spirit(self, r.position.x + r.size.x * 0.5, r.position.y + 6.0, t, true, 1.0, 0.6)
		"hut":
			var ht: ImageTexture = Art.tex("hut%s" % str(th["npc"]))
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), r.size.x * 0.55)
			draw_texture(ht, Vector2(r.position.x + r.size.x * 0.5 - ht.get_width() * 0.5, r.end.y - ht.get_height()))
		"well":
			var wt: ImageTexture = Art.tex("well")
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), 18.0)
			draw_texture(wt, Vector2(r.position.x + r.size.x * 0.5 - wt.get_width() * 0.5, r.end.y - wt.get_height() + 2.0))
		"crystal":
			var ct: ImageTexture = Art.tex("crystal%s" % str(th["npc"]))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.end.y - 6.0), r.size.x * 0.8, Color(0.4, 0.8, 1.0, 0.07 + 0.03 * sin(t * 2.0 + r.position.x)))
			draw_texture(ct, Vector2(r.position.x + r.size.x * 0.5 - ct.get_width() * 0.5, r.end.y - ct.get_height()))
		"frost":
			var lt: ImageTexture = Art.tex("b_leopard")
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), 22.0)
			draw_texture(lt, Vector2(r.position.x + r.size.x * 0.5 - lt.get_width() * 0.5, r.end.y - lt.get_height() + roundf(sin(t * 2.0))))
		"echo":
			var gt2: ImageTexture = Art.tex("b_gargoyle")
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), 20.0)
			draw_texture(gt2, Vector2(r.position.x + r.size.x * 0.5 - gt2.get_width() * 0.5, r.end.y - gt2.get_height() + 4.0))
		"eagle":
			var ebt: ImageTexture = Art.tex("b_eagle_body")
			var ewt: ImageTexture = Art.tex("b_eagle_wing")
			var ec := Vector2(r.position.x + r.size.x * 0.5, r.position.y - 6.0 + roundf(sin(t * 2.0) * 3.0))
			var ea: float = sin(t * 4.0) * 0.35
			_shadow(Vector2(ec.x, r.end.y), 14.0)
			draw_set_transform(ec + Vector2(-8, 4), ea, Vector2.ONE)
			draw_texture(ewt, Vector2(-33, -20))
			draw_set_transform(ec + Vector2(8, 4), -ea, Vector2(-1, 1))
			draw_texture(ewt, Vector2(-33, -20))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_texture(ebt, ec - Vector2(ebt.get_width() * 0.5, 20.0))
		"moth":
			var mbt: ImageTexture = Art.tex("b_moth_body")
			var mwt: ImageTexture = Art.tex("b_moth_wing")
			var mc := Vector2(r.position.x + r.size.x * 0.5, r.position.y + 4.0 + roundf(sin(t * 2.0) * 3.0))
			var mf: float = 0.75 + 0.25 * sin(t * 5.0)
			draw_circle(mc, 30.0, Color(0.7, 0.5, 1.0, 0.10))
			draw_set_transform(mc + Vector2(-7, 0), 0.0, Vector2(1.0, mf))
			draw_texture(mwt, Vector2(-33, -16))
			draw_set_transform(mc + Vector2(7, 0), 0.0, Vector2(-1.0, mf))
			draw_texture(mwt, Vector2(-33, -16))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_texture(mbt, mc - Vector2(mbt.get_width() * 0.5, 16.0))
		"puppet":
			var pp: ImageTexture = Art.tex("b_puppet")
			var base := Vector2(r.position.x + r.size.x * 0.5, r.end.y)
			_shadow(base, 14.0)
			for k in 3:
				draw_line(Vector2(base.x + (k - 1) * 9.0, 40.0), Vector2(base.x + (k - 1) * 6.0, base.y - 50.0), Color(0.9, 0.85, 0.9, 0.6), 1.0)
			draw_texture(pp, Vector2(base.x - pp.get_width() * 0.5 + roundf(sin(t * 1.5)), base.y - pp.get_height() + 2.0))
		"mirror":
			var mh: ImageTexture = Art.hero("down", 0)
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), 9.0)
			draw_texture(mh, Vector2(r.position.x + r.size.x * 0.5 - 11.0, r.end.y - 30.0 + roundf(sin(t * 2.0))), Color(0.75, 0.3, 0.55, 0.85))
		"torch", "traitor", "fang", "morok", "swamp", "hane3":
			var look: Array = Story.LOOK[str(th["kind"])]
			var et: ImageTexture = Art.tex(str(look[0]))
			var sc: float = float(look[4]) * (0.8 if float(look[4]) > 1.0 else 1.0)
			var es := Vector2(et.get_width(), et.get_height()) * sc
			var ex2: float = r.position.x + r.size.x * 0.5
			_shadow(Vector2(ex2, r.end.y), 14.0)
			draw_texture_rect(et, Rect2(ex2 - es.x * 0.5, r.end.y - es.y + 2.0 + roundf(sin(t * 2.0)), es.x, es.y), false, Color(float(look[1]), float(look[2]), float(look[3])))
		"fire":
			var fc := Vector2(r.position.x + r.size.x * 0.5, r.end.y)
			draw_circle(fc + Vector2(0, -8), 18.0, Color(1.0, 0.4, 0.1, 0.10))
			for k in 3:
				var fx2: float = fc.x + (k - 1) * 5.0
				var fh: float = 12.0 + 4.0 * sin(t * 9.0 + k * 2.0)
				draw_colored_polygon(PackedVector2Array([Vector2(fx2 - 4.0, fc.y), Vector2(fx2, fc.y - fh), Vector2(fx2 + 4.0, fc.y)]), Color(1.0, 0.35 + 0.15 * k, 0.08))
		"rubble":
			draw_rect(Rect2(r.position.x, r.position.y + 5.0, r.size.x, r.size.y - 5.0), Color(0.28, 0.24, 0.24))
			draw_rect(Rect2(r.position.x + 2.0, r.position.y + 1.0, 9, 5), Color(0.40, 0.34, 0.32))
			draw_line(r.position + Vector2(0, 9), r.position + Vector2(r.size.x, 2), Color(0.45, 0.28, 0.16), 2.0)
			UIKit.diamond(self, r.position + Vector2(8, -6 + sin(t * 4.0) * 2.0), 2.5, UIKit.ROSE_LIGHT)
		"npc":
			var tex: ImageTexture = Art.sprite(Npcs.sprite_key(str(th["npc"])))
			var bob: float = roundf(sin(t * 2.0 + r.position.x))
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), 7.0)
			draw_texture(tex, Vector2(r.position.x + r.size.x * 0.5 - tex.get_width() * 0.5, r.end.y - tex.get_height() + 2.0 + bob))
		"pile":
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y), Vector2(r.position.x + 7.0, r.position.y - 1.0), Vector2(r.end.x, r.end.y)]), Color(0.6, 0.09, 0.16))
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 3.0, r.end.y), Vector2(r.position.x + 9.0, r.position.y + 1.0), Vector2(r.end.x - 1.0, r.end.y)]), Color(0.8, 0.18, 0.24))
			if sin(t * 4.0) > 0.7:
				draw_rect(Rect2(r.position.x + 6.0, r.position.y + 1.0, 2, 2), Color(1.0, 0.9, 0.5))
		"boss":
			var mood: int = 0
			if str(Game.flags.get("boss1", "")) == "spared":
				mood = 2
			Art.draw_redwood(self, Vector2(r.position.x + r.size.x * 0.5, r.end.y), "world", mood, t)
		"particle":
			var pt: ImageTexture = Art.tex("particle_small")
			var c2 := Vector2(r.position.x + r.size.x * 0.5, r.position.y + 10.0 + roundf(sin(t * 2.0) * 2.0))
			draw_circle(c2, 18.0, Color(0.8, 0.1, 0.25, 0.07))
			draw_texture(pt, c2 - Vector2(pt.get_width(), pt.get_height()) * 0.5)
			for i in 3:
				var a3: float = t * 1.4 + float(i) * TAU / 3.0
				Art.draw_star(self, c2 + Vector2(cos(a3) * 19.0, sin(a3) * 10.0), 2.0, Color(1.0, 0.5, 0.65, 0.9))
		"spirit":
			Art.draw_spirit(self, r.position.x + r.size.x * 0.5, r.position.y + 8.0, t, false, 1.0, 0.7)
		"golem":
			_shadow(Vector2(r.position.x + r.size.x * 0.5, r.end.y), 20.0)
			Art.draw_golem(self, r.position.x + r.size.x * 0.5, r.end.y, t, false, 1.0, 0.72)


func _draw_player() -> void:
	var step: int = 0
	if moving:
		step = int(t * 9.0) % 4
	var dname: String = "down"
	match facing:
		"up":
			dname = "up"
		"left", "right":
			dname = "side"
	var tex: ImageTexture = Art.hero(dname, step)
	_shadow(pos, 7.0)
	if facing == "left":
		draw_set_transform(Vector2(pos.x, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture(tex, Vector2(-11.0, pos.y - 29.0))
	else:
		draw_texture(tex, Vector2(pos.x - 11.0, pos.y - 29.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if bool(Game.flags.get("bandage", false)) and facing != "up":
		var off: float = 0.0
		if facing == "right":
			off = 3.5
		elif facing == "left":
			off = -3.5
		draw_rect(Rect2(pos.x + off - 4.0, pos.y - 22.0, 8.0, 2.0), Color(0.95, 0.93, 0.88))
		draw_rect(Rect2(pos.x + off + 1.0, pos.y - 22.0, 2.0, 2.0), Color(0.75, 0.2, 0.25))


func _draw_hane() -> void:
	var tex: ImageTexture = Art.sprite("hane")
	_shadow(hane_pos, 7.0 * hane_alpha)
	draw_texture(tex, Vector2(hane_pos.x - tex.get_width() * 0.5, hane_pos.y - tex.get_height() + 2.0), Color(1, 1, 1, hane_alpha))


func _draw_fog_and_leaves() -> void:
	_draw_glow()
	var fg: float = fog_k + 0.12 * curse_k
	var blobs: int = 3 + int(fog_k * 3.0)
	for i in blobs:
		var x: float = fmod(t * (3.0 + i) + i * 190.0, 640.0) - 160.0
		draw_set_transform(Vector2(x, 50.0 + i * 24.0), 0.0, Vector2(4.0, 0.8))
		draw_circle(Vector2.ZERO, 40.0, Color(0.75, 0.75, 0.82, 0.045 * (1.0 + fg * 2.5)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if fog_k > 0.0:
		draw_rect(view, Color(0.78, 0.78, 0.86, 0.16 * fog_k))
	var cols: Array = [Color(0.9, 0.18, 0.24, 0.8), Color(0.7, 0.1, 0.18, 0.8), Color(1.0, 0.35, 0.3, 0.7)]
	for l in leaves:
		var p: Vector2 = l["p"]
		var sz: float = float(l["sz"])
		var lc: Color = cols[int(l["c"])]
		draw_rect(Rect2(p.round(), Vector2(sz, sz)), Color(lc.r * (1.0 - 0.35 * curse_k), lc.g, lc.b * (1.0 + 0.3 * curse_k), lc.a))


func _draw_banner() -> void:
	if banner_t <= 0.0:
		return
	var a: float = clampf(banner_t, 0.0, 1.0) * clampf((3.2 - banner_t) * 2.0, 0.0, 1.0)
	var f: Font = Game.font
	var s: String = Loc.t(str(rd["name"])).to_upper()
	draw_string(f, Vector2(1, 23), Loc.t(str(s)), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, Color(0, 0, 0, a * 0.8))
	draw_string(f, Vector2(0, 22), Loc.t(str(s)), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, Color(0.96, 0.85, 0.88, a))
	UIKit.rule(self, 112.0, 208.0, 28.0, a)


## Тёплое свечение костра и фонарей (полупрозрачные круги поверх сцены).
func _draw_glow() -> void:
	for th in things:
		var kind: String = str(th["kind"])
		if kind != "campfire" and kind != "lantern":
			continue
		var r: Rect2 = th["rect"]
		var fl: float = 0.85 + 0.15 * sin(t * 11.0 + r.position.x) + 0.05 * sin(t * 23.0)
		if kind == "campfire":
			var cc := Vector2(r.position.x + r.size.x * 0.5, r.end.y - 8.0)
			for i in 6:
				draw_circle(cc, (10.0 + i * 9.0) * fl, Color(0.55, 0.20, 0.04, 0.045))
		else:
			var lc := Vector2(r.position.x + r.size.x * 0.5, r.position.y + 2.0)
			for i in 4:
				draw_circle(lc, (6.0 + i * 6.0) * fl, Color(0.60, 0.50, 0.25, 0.05))


# ================================================================ Глава 2: гора, озеро, деревня
## Туман: Сова присоединяется к Эйре.
func _fog_owl() -> void:
	var h: String = Game.HERO_NAME
	await Game.say([
		{"n": h, "t": "Туман такой густой... Но я чувствую: дальше что-то важное."},
		"* Далеко на краю тумана мелькает силуэт в капюшоне.",
	])
	hane_on = true
	hane_pos = Vector2(312.0, 100.0)
	hane_alpha = 0.0
	var tw := create_tween()
	tw.tween_property(self, "hane_alpha", 0.5, 1.2)
	await tw.finished
	await Game.say([{"n": h, "t": "Хейн...?"}])
	var tw2 := create_tween()
	tw2.tween_property(self, "hane_alpha", 0.0, 1.4)
	await tw2.finished
	hane_on = false
	Game.sfx("flap")
	await Game.say([
		"* Крылья хлопают за твоей спиной.",
		{"n": "Сова", "t": "У-ху! Я не пущу тебя одну. Такие, как Хейн, не умирают так просто."},
		{"n": "Сова", "t": "Пойду с тобой. Я знаю эти горы: с вершины видно всё, что ты прошла."},
		{"n": h, "t": "Спасибо, Сова."},
	])
	Game.flags["owl_with"] = true
	Game.flags["finale"] = true
	Game.sfx("chime")
	owl_pos = pos + Vector2(14.0, -10.0)
	await Game.say(["* Сова теперь путешествует с тобой! Подойди к ней и нажми Z, чтобы поговорить или купить что-нибудь.", "* Тропа на восток ведёт к горе."])
	_load_room()
	Game.save_game(room_id, pos)


# ---------------------------------------------------------------- вершина и падение
func _summit() -> void:
	var h: String = Game.HERO_NAME
	Game.room_track = "mountain"
	await Game.say([
		"* Последний уступ. Ветер стихает, и открывается весь мир.",
		{"n": "Сова", "t": "У-ху... Смотри, Эйра. Отсюда видно всё."},
	])
	pano_on = true
	pano_t = 0.0
	Game.sfx("chime")
	await Game.say([
		{"n": h, "t": "Это... всё, что мы прошли? Поляна, река, роща..."},
		{"n": "Сова", "t": "Да. А там, за туманом, — дым деревни и мерцающий лес."},
		{"n": h, "t": "Значит, туда мы и пойдём."},
	])
	pano_on = false
	Game.play_track("tension")
	Game.room_track = "tension"
	await Game.say(["* За спиной хрустит камень."])
	hane_on = true
	hane_alpha = 0.0
	hane_pos = Vector2(pos.x + 60.0, pos.y)
	Game.sfx("sparkle")
	var tw := create_tween()
	tw.tween_property(self, "hane_alpha", 1.0, 0.8)
	await tw.finished
	await Game.say([
		{"n": "Хейн", "t": "Красивый вид. Жаль, что ты видишь его в последний раз."},
		{"n": h, "t": "Ты же рассыпалась!"},
		{"n": "Хейн", "t": "Почти. Моя частица ещё жива. Чуть-чуть. Этого хватит."},
		{"n": "Сова", "t": "Эйра, у-ху! Держись подальше от края!"},
	])
	shake_t = 0.6
	flash_t = 0.8
	Game.sfx("boss_hit")
	Game.room_track = "hane"
	var res: int = await Game.start_battle("hane2")
	if res == 2 or is_queued_for_deletion():
		return
	await _fall_scene()


func _fall_scene() -> void:
	var h: String = Game.HERO_NAME
	shake_t = 0.5
	Game.sfx("rumble")
	await Game.say([{"n": "Хейн", "t": "Лети."}])
	fall_on = true
	fall_t = 0.0
	hane_on = false
	Game.play_track("")
	Game.sfx("whoosh")
	var tw := create_tween()
	tw.tween_property(self, "fall_t", 1.0, 4.0)
	await Game.say([
		{"n": h, "t": "Нет!.."},
		{"n": "Сова", "t": "Держись за меня! Я замедлю падение!"},
		{"n": h, "t": "Это... всё?.."},
	])
	if tw.is_running():
		await tw.finished
	flash_t = 1.0
	Game.sfx("splash")
	Game.flags["fall"] = false
	Game.flags["tod"] = 1
	await Game.fade_to(1.0, 0.5)
	Game.goto_room("crystal_lake", Vector2(150, 118))


## Выныривание в Кристальном озере: Дух реки, перевязка, вечер.
func _lake_arrival() -> void:
	var h: String = Game.HERO_NAME
	var killed: bool = str(Game.flags.get("spirit", "")) == "killed"
	var sname: String = "Дух реки"
	tod = 1
	Game.flags["tod"] = 1
	owl_pos = pos + Vector2(-16.0, -8.0)
	Game.sfx("splash")
	await Game.say([
		"* Холодная вода... Ты выныриваешь, кашляя.",
		{"n": h, "t": "Жива... Сова?!"},
		{"n": "Сова", "t": "У-ху... здесь я. Мокрая, но целая."},
		"* Крылья Совы замедлили падение. Это и спасло тебя.",
		"* Из воды поднимается знакомое холодное сияние.",
	])
	if killed:
		await Game.say([
			{"n": sname, "t": "Ты разбила мой лёд... но вода всё равно тебя поймала."},
			{"n": sname, "t": "Я осматривал озеро. Не смог пройти мимо."},
		])
	else:
		await Game.say([
			{"n": sname, "t": "Я осматривал озеро. И вдруг — вы падаете. Вода вас поймала."},
		])
	await Game.say([
		{"n": h, "t": "Спасибо... правда."},
		"* Ты вся в царапинах и ссадинах. На руках немного крови.",
		"* Ты достаёшь из сумки бинт и перевязываешь себя. Сова держит конец в клюве.",
	])
	Game.flags["bandage"] = true
	Game.hp = maxi(1, int(Game.max_hp * 0.5))
	Game.sfx("heal")
	await Game.say([
		"* Постепенно боль утихает. Вечереет, небо над озером темнеет.",
		{"n": "Сова", "t": "Давай переночуем здесь."},
		{"n": sname, "t": "Я постою на страже. Спите спокойно."},
		"* (Подойди к костру, чтобы переночевать.)",
	])
	Game.flags["fall"] = true
	Game.save_game(room_id, pos)


## Ночёвка: ночь и сон пропускаются, утро.
func _camp_sleep() -> void:
	var c: int = await Game.ask("Переночевать у костра?", ["Да", "Не сейчас"])
	if c != 0:
		return
	tod = 2
	Game.flags["tod"] = 2
	Game.room_track = "night"
	Game.play_track("night")
	await Game.say(["* Вы садитесь у костра. Дух реки встаёт на страже у воды."])
	await Game.fade_to(1.0, 1.0)
	Game.sfx("chime")
	await Game.say([
		"* Сон приходит сам...",
		"* Ты стоишь в тумане. Перед тобой Хейн, но моложе, и глаз у неё не зашит.",
		{"n": "Хейн", "t": "Я тоже когда-то потерялась в этом лесу. Как и ты."},
		{"n": "Хейн", "t": "Найди меня там, где всё отражается."},
		"* Ты просыпаешься.",
	])
	tod = 3
	Game.flags["tod"] = 3
	Game.flags["slept"] = true
	Game.hp = Game.max_hp
	Game.room_track = str(rd["track"])
	Game.play_track(Game.room_track)
	_load_room()
	await Game.fade_to(0.0, 1.0)
	Game.sfx("heal")
	await Game.say([
		"* Утро. Раны почти зажили.",
		{"n": "Дух реки", "t": "Путь свободен. Я видел, куда ушли звёзды: в Хрустальный лес."},
		{"n": "Сова", "t": "У-ху. Мы и так знаем: смотрели с вершины."},
		"* Тропа на восток открыта.",
	])
	Game.save_game(room_id, pos)


# ---------------------------------------------------------------- новые боссы
func _fight_frost() -> void:
	var n: String = "Иней"
	await Game.say([
		"* Метель расступается. На тропе стоит снежный барс.",
		{"n": n, "t": "Ррр... Назад."},
		{"n": n, "t": "Здесь... лавины. Был кто-то... громкий..."},
	])
	var res: int = await Game.start_battle("frost")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("frost", res, 45, 35,
		["* Иней отходит в сторону. Путь наверх свободен."],
		["* Путь наверх свободен. Но в горах слишком тихо."])


func _fight_echo() -> void:
	var n: String = "Эхо"
	await Game.say([
		"* В узком проходе над тобой нависает горгулья.",
		{"n": n, "t": "...Эйра... Эйра..."},
	])
	var res: int = await Game.start_battle("echo")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("echo", res, 50, 40,
		["* Эхо отступает в тень. Проход открыт."],
		["* Проход открыт. Слова больше не возвращаются."])


func _fight_eagle() -> void:
	var n: String = "Высь"
	await Game.say([
		"* Ветер стихает на миг. Над тропой кружит орёл.",
		{"n": "Сова", "t": "У-ху! Орёл! Эйра, держи меня крепче!"},
		{"n": n, "t": "Кто идёт по моей тропе? И с совой на плече?"},
	])
	var res: int = await Game.start_battle("eagle")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("eagle", res, 55, 45,
		["* Высь взмывает в небо. Тропа на вершину свободна."],
		["* Тропа на вершину свободна. Сова долго молчит."])


func _fight_moth() -> void:
	var n: String = "Люмен"
	await Game.say([
		"* Лес вспыхивает слепящим светом.",
		{"n": n, "t": "Не подходи! Темно! Темно!"},
	])
	var res: int = await Game.start_battle("moth")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("moth", res, 60, 50,
		["* Свет Люмена становится мягким. Тропа в деревню открыта."],
		["* Лес меркнет. Тропа в деревню открыта."])


func _fight_puppet() -> void:
	var n: String = "Нитка"
	await Game.say([
		"* На площади медленно поворачивается деревянная фигура.",
		{"n": n, "t": "Новая кукла? Танцуй со мной."},
		{"n": n, "t": "Останешься. Все остаются."},
	])
	var res: int = await Game.start_battle("puppet")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("puppet", res, 65, 55,
		["* Нити рвутся. В окнах зажигается свет: жители вспоминают имена.", "* Путь к колодцу открыт."],
		["* Нити рвутся разом. Деревня просыпается. Путь к колодцу открыт."])


func _well_intro() -> void:
	Game.flags["well_seen"] = true
	var h: String = Game.HERO_NAME
	await Game.say([
		{"n": "Сова", "t": "У-ху... Колодец. Не нравится мне, как он смотрит."},
		"* В воде отражаешься ты. Но отражение улыбается, а ты — нет.",
		{"n": h, "t": "Кто ты?"},
	])
	await _fight_mirror()


func _fight_mirror() -> void:
	var n: String = "Отражение"
	await Game.say([{"n": n, "t": "Я — это ты. Та, что всё помнит."}])
	var res: int = await Game.start_battle("mirror")
	if res == 2 or is_queued_for_deletion():
		return
	await _finish_boss("mirror", res, 80, 60,
		["* Отражение растворяется в воде."],
		["* Отражение рассыпается брызгами."])
	await _final_scene()


func _final_scene() -> void:
	var h: String = Game.HERO_NAME
	Game.sfx("chime")
	await Game.say([
		"* Колодец светлеет. В воде появляется лестница, уходящая вглубь.",
		{"n": h, "t": "Хейн ждёт там?"},
		{"n": "Сова", "t": "У-ху... там, где всё началось."},
		"* Из глубины доносится тихий голос: «Я жду. Спускайся, когда будешь готова».",
		"* Но сначала — дым на востоке. Там город Ясень. Тропа открыта.",
	])
	_load_room()
	Game.save_game(room_id, pos)


# ---------------------------------------------------------------- рисование главы 2
func _draw_owl() -> void:
	var o: ImageTexture = Art.sprite("owl")
	var bob: float = roundf(sin(t * 4.0) * 1.5)
	_shadow(Vector2(owl_pos.x, owl_pos.y + 10.0), 4.0)
	draw_texture(o, Vector2(owl_pos.x - o.get_width() * 0.5, owl_pos.y - o.get_height() + bob))


func _draw_weather() -> void:
	if pal == "snow" or wind_k > 0.0:
		for sn in snow:
			var p: Vector2 = sn["p"]
			draw_rect(Rect2(p.round(), Vector2(1, 1)), Color(0.94, 0.97, 1.0, 0.85))
	if wind_k > 0.0:
		for i in 9:
			var wx: float = view.position.x + fmod(t * 140.0 * wind_k + float(i) * 71.0, view.size.x + 40.0) - 20.0
			var wy: float = 52.0 + fmod(float(i) * 37.0, 100.0)
			draw_rect(Rect2(wx, wy, 14, 1), Color(0.85, 0.92, 1.0, 0.25))
	if tod == 1:
		draw_rect(view, Color(0.45, 0.14, 0.0, 0.10))
	elif tod == 2:
		draw_rect(view, Color(0.02, 0.04, 0.18, 0.30))
		for i in 36:
			var sx: float = view.position.x + fmod(float(i) * 97.0 + 13.0, view.size.x)
			var sy: float = view.position.y + fmod(float(i) * 53.0, 34.0)
			draw_rect(Rect2(sx, sy, 1, 1), Color(1, 1, 1, 0.5 + 0.4 * sin(t * 2.0 + float(i))))
		draw_circle(Vector2(262, 18), 8.0, Color(0.92, 0.94, 1.0, 0.9))
		draw_circle(Vector2(266, 16), 7.0, Color(0.14, 0.17, 0.34, 0.9))
	elif tod == 3:
		draw_rect(view, Color(1.0, 0.8, 0.6, 0.06))


func _draw_cliff() -> void:
	var x0: float = 276.0
	var w: float = view.end.x - x0 + 4.0
	draw_rect(Rect2(x0, 41.0, w, view.end.y - 41.0), Color(0.09, 0.11, 0.20))
	for i in 5:
		draw_rect(Rect2(x0 + 6.0, 60.0 + i * 22.0, w, 14.0), Color(0.20, 0.30, 0.42, 0.10 + 0.05 * i))
	for i in 3:
		var cx: float = x0 + 30.0 + fmod(t * (3.0 + i) + float(i) * 33.0, 60.0)
		draw_set_transform(Vector2(cx, 80.0 + float(i) * 32.0), 0.0, Vector2(2.6, 0.7))
		draw_circle(Vector2.ZERO, 14.0, Color(0.8, 0.85, 0.95, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(x0 + 24.0, 136.0), 12.0, Color(0.3, 0.75, 0.82, 0.35))
	var edge := PackedVector2Array([Vector2(x0 - 8.0, 41.0), Vector2(x0 + 4.0, 62.0), Vector2(x0 - 2.0, 90.0), Vector2(x0 + 6.0, 118.0), Vector2(x0 - 4.0, 150.0), Vector2(x0, view.end.y), Vector2(x0 - 16.0, view.end.y), Vector2(x0 - 16.0, 41.0)])
	draw_colored_polygon(edge, Color(0.45, 0.48, 0.58))
	draw_polyline(PackedVector2Array([Vector2(x0 - 8.0, 41.0), Vector2(x0 + 4.0, 62.0), Vector2(x0 - 2.0, 90.0), Vector2(x0 + 6.0, 118.0), Vector2(x0 - 4.0, 150.0), Vector2(x0, view.end.y)]), Color(0.82, 0.88, 0.98), 2.0)


## Панорама с вершины: пройденный путь и куда идти дальше.
func _draw_pano() -> void:
	var a: float = clampf(pano_t / 0.6, 0.0, 1.0)
	draw_rect(view, Color(0.03, 0.02, 0.08, 0.86 * a))
	var f: Font = Game.font
	draw_string(f, Vector2(0, 22), Loc.t(str("ВЕСЬ ПУТЬ")), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 10, Color(1.0, 0.85, 0.9, a))
	var pts: Array = [Vector2(26, 130), Vector2(52, 112), Vector2(80, 128), Vector2(106, 108), Vector2(132, 122), Vector2(160, 100), Vector2(188, 114), Vector2(214, 82), Vector2(238, 56)]
	var names: Array = ["Поляна", "Река", "Роща", "Тропа", "Озеро", "Ущелье", "Туман", "Гора", "Вершина"]
	var shown: int = clampi(int(pano_t * 2.2), 0, pts.size())
	for i in range(1, shown):
		draw_line(pts[i - 1], pts[i], UIKit.ROSE, 1.5)
	for i in shown:
		var p: Vector2 = pts[i]
		UIKit.diamond(self, p, 3.5, UIKit.ROSE_LIGHT)
		draw_string(f, Vector2(p.x - 24.0, p.y + (14.0 if i % 2 == 0 else -7.0)), Loc.t(str(str(names[i]))), HORIZONTAL_ALIGNMENT_CENTER, 48.0, 7, Color(1, 0.95, 0.97, a))
	if pano_t > 4.6:
		var pulse: float = 0.5 + 0.5 * sin(t * 5.0)
		draw_line(pts[8], Vector2(270, 100), Color(0.5, 0.9, 1.0, 0.8), 1.0)
		draw_line(pts[8], Vector2(298, 70), Color(1.0, 0.8, 0.5, 0.8), 1.0)
		UIKit.diamond(self, Vector2(270, 100), 4.0 + pulse, Color(0.55, 0.92, 1.0))
		UIKit.diamond(self, Vector2(298, 70), 4.0 + pulse, Color(1.0, 0.82, 0.5))
		draw_string(f, Vector2(240, 118), Loc.t(str("Хрустальный лес")), HORIZONTAL_ALIGNMENT_CENTER, 70.0, 7, Color(0.7, 0.95, 1.0))
		draw_string(f, Vector2(262, 60), Loc.t(str("Дым деревни")), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 7, Color(1.0, 0.85, 0.6))


## Падение в пропасть.
func _draw_fall() -> void:
	var k: float = clampf(fall_t, 0.0, 1.0)
	draw_rect(view, Color(0.08, 0.10, 0.22).lerp(Color(0.16, 0.45, 0.55), k))
	draw_texture_rect(Art.sky_tex(), Rect2(view.position.x, view.position.y, maxf(512.0, view.size.x), 192.0), false, Color(0.7, 0.8, 1.0, 0.45))
	for i in 18:
		var tx: float = view.position.x + fmod(float(i) * 37.0, view.size.x)
		var ty: float = view.end.y + 60.0 - fmod(float(i) * 53.0 + fall_t * 900.0, view.size.y + 100.0)
		var tr: ImageTexture = Art.tree_set("cryst", i)
		draw_texture(tr, Vector2(tx - tr.get_width() * 0.5, ty - tr.get_height()), Color(0.7, 0.85, 0.95, 0.3 + 0.55 * k))
	var cx: float = 160.0 + sin(fall_t * 22.0) * 5.0
	draw_texture(Art.hero("down", 0), Vector2(cx - 11.0, 72.0 + sin(fall_t * 16.0) * 3.0))
	var o: ImageTexture = Art.sprite("owl")
	draw_texture(o, Vector2(cx + 8.0, 54.0 + sin(fall_t * 60.0) * 2.0))
	for i in 7:
		var ly: float = view.end.y - fmod(fall_t * 700.0 + float(i) * 41.0, view.size.y)
		draw_rect(Rect2(view.position.x + fmod(float(i) * 67.0, view.size.x), ly, 1, 12), Color(1, 1, 1, 0.3))


# ---------------------------------------------------------------- финал главы 1
func _story_scene(id: String) -> void:
	if id == "war":
		Game.play_track("tension")
		shake_t = 0.6
		Game.sfx("rumble")
	elif id == "night":
		Game.flags["tod"] = 2
	elif id == "chapter2":
		Game.flags["tod"] = 3
	await Game.say(Story.SCENES[id])
	Game.flags[id] = true
	_load_room()
	Game.room_track = _room_track()
	Game.play_track(Game.room_track)
	Game.save_game(room_id, pos)


func _rescue(who: String) -> void:
	Game.flags["save_" + who] = true
	Game.money += 15
	Game.sfx("coin")
	await Game.say(["* Ты разбираешь завал. Житель жив и спешит в укрытие.", "* В благодарность он отдаёт тебе монеты."])
	_load_room()
	Game.save_game(room_id, pos)


func _fight_story(id: String) -> void:
	var data: Dictionary = Story.FIGHTS[id]
	await Game.say(data["pre"])
	var res: int = await Game.start_battle(id)
	if res == 2 or is_queued_for_deletion():
		return
	var coins: int = int(data["coins"])
	await _finish_boss(id, res, coins, coins - 10, ["* Путь дальше свободен."], ["* Путь дальше свободен."])
