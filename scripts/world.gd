class_name World
extends Node2D
## Режим исследования: ходьба по комнате, столкновения, предметы, переходы между локациями.

var room_id: String = "glade"
var rd: Dictionary = {}
var pos: Vector2 = Vector2(60, 100)
var facing: String = "down"
var moving: bool = false
var t: float = 0.0
var solids: Array = []
var things: Array = []
var exits: Array = []
var trees: Array = []
var specks: Array = []
var mount: Array = []
var leaves: Array = []
var _leaving: bool = false


func _ready() -> void:
	room_id = Game.room
	pos = Game.spawn
	_load_room()
	var vig := Sprite2D.new()
	vig.texture = Art.vignette()
	vig.centered = false
	vig.scale = Vector2(2, 2)
	vig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vig.z_index = 50
	add_child(vig)
	for i in 28:
		leaves.append({
			"p": Vector2(randf_range(0.0, 320.0), randf_range(0.0, 180.0)),
			"v": randf_range(10.0, 22.0),
			"ph": randf() * TAU,
			"sz": randf_range(1.0, 2.5),
		})
	_enter()


func _enter() -> void:
	Game.busy = true
	await Game.fade_to(0.0, 0.3)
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


func _load_room() -> void:
	rd = Rooms.build(room_id)
	solids = []
	for s in rd["solids"]:
		solids.append(s)
	things = rd["things"]
	exits = rd["exits"]
	for th in things:
		if th.get("solid", false):
			solids.append(th["rect"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rd["seed"])
	trees = []
	# верхняя стена леса
	for row in 2:
		var x: float = -6.0
		while x < 330.0:
			trees.append({"p": Vector2(x + rng.randf_range(-3.0, 3.0), 36.0 + row * 8.0 + rng.randf_range(-2.0, 4.0)), "s": rng.randf_range(0.9, 1.2), "v": rng.randf()})
			x += rng.randf_range(11.0, 16.0)
	# нижняя стена леса
	for row in 2:
		var x2: float = -6.0
		while x2 < 330.0:
			trees.append({"p": Vector2(x2 + rng.randf_range(-3.0, 3.0), 172.0 + row * 9.0 + rng.randf_range(-2.0, 3.0)), "s": rng.randf_range(0.8, 1.0), "v": rng.randf()})
			x2 += rng.randf_range(11.0, 16.0)
	# левая стена (только если там нет выхода)
	if rd["left_wall"]:
		var y: float = 54.0
		while y < 152.0:
			trees.append({"p": Vector2(rng.randf_range(2.0, 8.0), y), "s": rng.randf_range(0.9, 1.1), "v": rng.randf()})
			y += rng.randf_range(10.0, 14.0)
	# отдельные деревья внутри комнаты (со столкновением ствола)
	for p in rd["inner"]:
		var pv: Vector2 = p
		trees.append({"p": pv, "s": 1.1, "v": rng.randf()})
		solids.append(Rect2(pv.x - 4.0, pv.y - 5.0, 8.0, 5.0))
	# крапинки земли
	specks = []
	for i in 110:
		var c: float = rng.randf_range(0.05, 0.2)
		specks.append({
			"r": Rect2(rng.randf_range(0.0, 318.0), rng.randf_range(44.0, 150.0), rng.randf_range(1.0, 3.0), 1.0),
			"c": Color(c + 0.04, c, c + 0.05),
		})
	# горы на фоне
	mount = []
	var mx: float = -10.0
	while mx < 340.0:
		mount.append(Vector2(mx, 26.0 - rng.randf_range(0.0, 17.0)))
		mx += rng.randf_range(14.0, 28.0)


# ---------------------------------------------------------------- логика
func _process(delta: float) -> void:
	t += delta
	_update_leaves(delta)
	if Game.busy or _leaving:
		moving = false
	else:
		_move(delta)
		if Input.is_action_just_pressed("confirm"):
			_interact()
		elif Input.is_action_just_pressed("menu"):
			Game.open_menu()
	queue_redraw()


func _update_leaves(d: float) -> void:
	for l in leaves:
		var p: Vector2 = l["p"]
		p.y += float(l["v"]) * d
		p.x += (sin(t * 1.2 + float(l["ph"])) * 14.0 + 6.0) * d
		if p.y > 184.0:
			p.y = -4.0
			p.x = randf_range(0.0, 320.0)
		if p.x > 324.0:
			p.x = -4.0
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


func _blocked(p: Vector2) -> bool:
	var hb := Rect2(p.x - 4.0, p.y - 5.0, 8.0, 5.0)
	for r: Rect2 in solids:
		if hb.intersects(r):
			return true
	return false


func _take_exit(e: Dictionary) -> void:
	_leaving = true
	Game.busy = true
	var to: String = str(e["to"])
	if to == "end":
		await Game.say([
			"* Тропа уходит дальше в туман.",
			"* Но здесь карта пока кончается.",
			"* (Конец демо. Продолжение следует...)",
		])
		pos.x -= 18.0
		_leaving = false
		Game.unlock()
		return
	await Game.fade_to(1.0, 0.25)
	Game.goto_room(to, e["spawn"])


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
	for th in things:
		var r: Rect2 = th["rect"]
		if probe.intersects(r.grow(2.0)):
			_use(th)
			return


func _use(th: Dictionary) -> void:
	Game.busy = true
	Game.sfx("select")
	match str(th["kind"]):
		"campfire":
			await _campfire()
		"stump":
			await Game.say([
				"* На пне вырезано: «Не пей из реки. Не верь деревьям.»",
				"* Кто-то дописал ниже: «Особенно большим.»",
			])
		"stump_big":
			await Game.say(["* Огромный тёмный пень. Он тёплый, как будто ещё помнит жизнь."])
		"owl":
			await _shop()
		"pile":
			await _pile()
		"boss":
			await _boss()
	if is_queued_for_deletion():
		return
	Game.unlock()


func _campfire() -> void:
	Game.hp = Game.max_hp
	Game.save_game(room_id, pos)
	Game.sfx("heal")
	await Game.say([
		"* Костёр горит без дыма. Тепло наполняет тебя силами.",
		"* HP восстановлено. Игра сохранена.",
	])


func _pile() -> void:
	Game.flags["pile"] = true
	Game.money += 12
	Game.sfx("heal")
	await Game.say([
		"* Ты разгребаешь красные листья.",
		"* Под ними лежат монеты — кто-то их потерял. (+12 монет)",
	])
	_load_room()


func _shop() -> void:
	var owl: String = "Сова"
	if not Game.flags.get("owl_met", false):
		Game.flags["owl_met"] = true
		await Game.say([
			{"n": owl, "t": "У-ху. Живая. В этом лесу — редкость."},
			{"n": owl, "t": "Я меняю еду на монеты. Монеты оставляют те, кто сюда уже не вернётся."},
			{"n": owl, "t": "За мостом роща Багрянника. Он не злой. Он просто забыл, как быть лесом."},
		])
	var ids: Array = ["tea", "soup", "pie"]
	while true:
		var opts: Array = []
		for id in ids:
			opts.append("%s — %d" % [Game.ITEMS[id]["name"], Game.ITEMS[id]["price"]])
		opts.append("Уйти")
		var c: int = await Game.ask("Что берёшь? Монет: %d" % Game.money, opts, owl)
		if c < 0 or c >= ids.size():
			break
		var iid: String = str(ids[c])
		var price: int = int(Game.ITEMS[iid]["price"])
		if Game.money < price:
			await Game.say(["Не хватает монет, птенец."], owl)
		else:
			Game.money -= price
			Game.items[iid] = int(Game.items.get(iid, 0)) + 1
			Game.sfx("select")
			await Game.say(["Держи. Ешь, пока горячее."], owl)
	await Game.say(["Береги себя, пока корни не добрались."], owl)


func _boss() -> void:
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
	if res == 0:
		Game.flags["boss1"] = "spared"
		Game.money += 30
		Game.sfx("heal")
		await Game.say(["* Путь на восток открыт. Получено 30 монет."])
	else:
		Game.flags["boss1"] = "killed"
		Game.money += 20
		await Game.say(["* Получено 20 монет. Путь на восток открыт."])
	_load_room()


# ---------------------------------------------------------------- рисование
func _draw() -> void:
	_draw_background()
	var q: Array = []
	for tr in trees:
		var tp: Vector2 = tr["p"]
		q.append([tp.y, 0, tr])
	for th in things:
		var r: Rect2 = th["rect"]
		q.append([r.end.y - 2.0, 1, th])
	q.append([pos.y, 2, null])
	q.sort_custom(func(a, b): return a[0] < b[0])
	for it in q:
		match it[1]:
			0:
				_draw_tree(it[2]["p"], float(it[2]["s"]), float(it[2]["v"]))
			1:
				_draw_thing(it[2])
			2:
				_draw_player()
	_draw_fog_and_leaves()


func _draw_background() -> void:
	draw_rect(Rect2(0, 0, 320, 44), Color(0.36, 0.37, 0.42))
	draw_rect(Rect2(0, 0, 320, 16), Color(0.30, 0.31, 0.36))
	var off: float = (pos.x - 160.0) * -0.04
	var pts := PackedVector2Array()
	pts.append(Vector2(-10, 44))
	for m: Vector2 in mount:
		pts.append(Vector2(m.x + off, m.y))
	pts.append(Vector2(340, 44))
	draw_colored_polygon(pts, Color(0.27, 0.28, 0.34))
	for m2: Vector2 in mount:
		if m2.y < 14.0:
			draw_colored_polygon(PackedVector2Array([Vector2(m2.x + off - 5.0, m2.y + 6.0), Vector2(m2.x + off, m2.y), Vector2(m2.x + off + 5.0, m2.y + 6.0)]), Color(0.8, 0.82, 0.9))
	draw_rect(Rect2(0, 38, 320, 142), Color(0.11, 0.09, 0.12))
	draw_rect(rd["path"], Color(0.17, 0.14, 0.17))
	for s in specks:
		draw_rect(s["r"], s["c"])
	if rd.has("water"):
		var w: Rect2 = rd["water"]
		draw_rect(Rect2(w.position.x - 3.0, w.position.y, w.size.x + 6.0, w.size.y), Color(0.16, 0.16, 0.2))
		draw_rect(w, Color(0.42, 0.58, 0.74))
		for i in 9:
			var y: float = w.position.y + fmod(t * (12.0 + i * 2.0) + i * 17.0, w.size.y)
			draw_rect(Rect2(w.position.x + 4.0 + (i * 11) % 36, y, 10, 1), Color(0.82, 0.9, 0.97, 0.75))
	if rd.has("bridge"):
		var b: Rect2 = rd["bridge"]
		draw_rect(b, Color(0.33, 0.24, 0.22))
		var bx: float = b.position.x
		while bx < b.end.x:
			draw_rect(Rect2(bx, b.position.y, 1, b.size.y), Color(0.2, 0.14, 0.14))
			bx += 6.0
		draw_rect(Rect2(b.position.x, b.position.y - 2.0, b.size.x, 3.0), Color(0.22, 0.15, 0.15))
		draw_rect(Rect2(b.position.x, b.end.y - 1.0, b.size.x, 3.0), Color(0.22, 0.15, 0.15))
	if rd.has("barrier"):
		var br: Rect2 = rd["barrier"]
		var by: float = br.position.y + 8.0
		var k: int = 0
		while by < br.end.y + 10.0:
			var bxx: float = br.position.x + 4.0 + (k * 7) % 20
			draw_colored_polygon(PackedVector2Array([Vector2(bxx - 4.0, by + 10.0), Vector2(bxx + 4.0, by + 10.0), Vector2(bxx, by - 12.0)]), Color(0.55 + (k % 3) * 0.08, 0.05, 0.1))
			by += 7.0
			k += 1


func _draw_tree(base: Vector2, s: float, v: float) -> void:
	var k: float = 0.82 + 0.3 * v
	draw_rect(Rect2(base.x - 2.0 * s, base.y - 7.0 * s, 4.0 * s, 7.0 * s), Color(0.16, 0.07, 0.09))
	for i in 3:
		var hw: float = (12.0 - 3.0 * i) * s
		var yb: float = base.y - (5.0 + 8.0 * i) * s
		var col := Color((0.50 + 0.10 * i) * k, (0.06 + 0.04 * i) * k, (0.12 + 0.04 * i) * k)
		draw_colored_polygon(PackedVector2Array([Vector2(base.x - hw, yb), Vector2(base.x + hw, yb), Vector2(base.x, yb - 14.0 * s)]), col)


func _draw_thing(th: Dictionary) -> void:
	var r: Rect2 = th["rect"]
	match str(th["kind"]):
		"campfire":
			var c := Vector2(r.position.x + r.size.x * 0.5, r.end.y - 2.0)
			draw_circle(c + Vector2(0, -4), 24.0, Color(1.0, 0.45, 0.1, 0.07))
			draw_rect(Rect2(c.x - 7.0, c.y - 3.0, 14.0, 3.0), Color(0.30, 0.17, 0.10))
			draw_rect(Rect2(c.x - 5.0, c.y - 5.0, 10.0, 3.0), Color(0.38, 0.22, 0.12))
			var fl: float = sin(t * 12.0) * 1.5
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 4.0, c.y - 5.0), Vector2(c.x + fl * 0.4, c.y - 15.0 + fl), Vector2(c.x + 4.0, c.y - 5.0)]), Color(0.95, 0.45, 0.12))
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 2.0, c.y - 5.0), Vector2(c.x, c.y - 10.0 + fl * 0.5), Vector2(c.x + 2.0, c.y - 5.0)]), Color(1.0, 0.85, 0.3))
		"stump":
			draw_rect(Rect2(r.position.x + 1.0, r.position.y + 4.0, r.size.x - 2.0, r.size.y - 4.0), Color(0.30, 0.18, 0.15))
			draw_rect(Rect2(r.position.x, r.position.y + 1.0, r.size.x, 5.0), Color(0.45, 0.30, 0.24))
			draw_rect(Rect2(r.position.x + 3.0, r.position.y + 2.0, 8.0, 1.0), Color(0.25, 0.14, 0.12))
		"stump_big":
			draw_rect(Rect2(r.position.x + 1.0, r.position.y + 5.0, r.size.x - 2.0, r.size.y - 5.0), Color(0.24, 0.13, 0.12))
			draw_rect(Rect2(r.position.x, r.position.y + 1.0, r.size.x, 8.0), Color(0.38, 0.24, 0.2))
			draw_rect(Rect2(r.position.x + 5.0, r.position.y + 3.0, r.size.x - 10.0, 1.0), Color(0.22, 0.12, 0.1))
		"owl":
			var bob: float = round(sin(t * 2.0)) * 1.0
			draw_set_transform(Vector2(r.position.x + 6.0, r.end.y), 0.0, Vector2(1.0, 0.35))
			draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.35))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_texture(Art.owl(), Vector2(r.position.x + 1.0, r.end.y - 11.0 + bob))
		"pile":
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y), Vector2(r.position.x + 7.0, r.position.y - 1.0), Vector2(r.end.x, r.end.y)]), Color(0.7, 0.1, 0.18))
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 3.0, r.end.y), Vector2(r.position.x + 9.0, r.position.y + 1.0), Vector2(r.end.x - 1.0, r.end.y)]), Color(0.85, 0.2, 0.25))
			if sin(t * 4.0) > 0.7:
				draw_rect(Rect2(r.position.x + 6.0, r.position.y + 1.0, 2, 2), Color(1.0, 0.9, 0.5))
		"boss":
			var mood: int = 0
			if str(Game.flags.get("boss1", "")) == "spared":
				mood = 2
			Art.draw_redwood(self, Vector2(r.position.x + r.size.x * 0.5, r.end.y), 0.58, mood, t)


func _draw_player() -> void:
	var step: int = 0
	var bob: float = 0.0
	if moving:
		step = int(t * 8.0) % 2
		bob = -1.0 if step == 1 else 0.0
	var dname: String = "down"
	match facing:
		"up":
			dname = "up"
		"left", "right":
			dname = "side"
	var tex: ImageTexture = Art.hero(dname, step)
	draw_set_transform(pos, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.35))
	if facing == "left":
		draw_set_transform(Vector2(pos.x, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture(tex, Vector2(-5.0, pos.y - 14.0 + bob))
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_texture(tex, Vector2(pos.x - 5.0, pos.y - 14.0 + bob))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_fog_and_leaves() -> void:
	for i in 3:
		var x: float = fmod(t * (3.0 + i) + i * 140.0, 460.0) - 70.0
		draw_set_transform(Vector2(x, 60.0 + i * 40.0), 0.0, Vector2(4.0, 0.8))
		draw_circle(Vector2.ZERO, 40.0, Color(0.75, 0.75, 0.82, 0.05))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for l in leaves:
		var p: Vector2 = l["p"]
		var sz: float = float(l["sz"])
		draw_rect(Rect2(p, Vector2(sz, sz)), Color(0.9, 0.18, 0.24, 0.75))
