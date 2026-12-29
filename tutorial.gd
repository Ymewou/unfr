class_name Tutorial
extends Node2D
## Обучение «с нуля»: ходьба, бег, действие, меню, затем тренировочный бой с манекеном.

var t: float = 0.0
var pos: Vector2 = Vector2(60, 110)
var facing: String = "down"
var moving: bool = false
var active: bool = true
var step: int = 0
var hint: String = ""
var target: Vector2 = Vector2(250, 110)
var ran_time: float = 0.0
var sign_pos: Vector2 = Vector2(160, 66)
var menu_used: bool = false
var view: Rect2 = Rect2(0, 0, 320, 180)


func _ready() -> void:
	Game.play_track("camp")
	_run()


func _alive() -> bool:
	return is_inside_tree() and not is_queued_for_deletion()


func _run() -> void:
	await Game.fade_to(0.0, 0.3)
	Game.busy = true
	await Game.say(["* Добро пожаловать в обучение!", "* Здесь ничего не страшно. Подсказки всегда сверху."])
	if not _alive():
		return
	Game.busy = false
	step = 1
	hint = "Ходьба: двигай стрелками (на телефоне — круг слева). Дойди до светящегося круга."
	target = Vector2(250, 110)
	await _wait_reach(false)
	if not _alive():
		return
	Game.sfx("chime")
	step = 2
	target = Vector2(70, 80)
	ran_time = 0.0
	hint = "Бег: ЗАЖМИ кнопку X во время ходьбы и добеги до второго круга."
	await _wait_reach(true)
	if not _alive():
		return
	Game.sfx("chime")
	step = 3
	hint = "Действие: подойди к табличке (сверху) и нажми Z."
	await _wait_sign()
	if not _alive():
		return
	Game.busy = true
	await Game.say(["* Табличка: «Так читают надписи и разговаривают с жителями. Подходи и жми Z».", "* Кнопка Z — главная: подтвердить, поговорить, продолжить текст."])
	if not _alive():
		return
	Game.busy = false
	step = 4
	menu_used = false
	hint = "Меню: нажми C. Там еда, музыка и выход в главное меню. Закрой его, когда посмотришь."
	await _wait_menu()
	if not _alive():
		return
	Game.sfx("chime")
	Game.busy = true
	await Game.say([
		"* Теперь бой! Появится тренировочный манекен.",
		"* Внизу выбираешь действие: АТАКА, ДЕЙСТВИЕ, ЕДА или ПОЩАДА.",
		"* Потом босс атакует, а ты уворачиваешься зелёным сердцем.",
		"* Подсказки в левом верхнем углу подскажут, как двигаться.",
	])
	if not _alive():
		return
	await _practice_battle()
	if not _alive():
		return
	await Game.say(["* Отлично! Ты знаешь основы.", "* В «Тренировке» можно попробовать любого босса. Удачи, Эйра!"])
	await Game.end_training()


func _wait_reach(need_run: bool) -> void:
	while _alive():
		await get_tree().process_frame
		if not _alive():
			return
		if pos.distance_to(target) < 12.0:
			if need_run and ran_time < 0.6:
				hint = "Нужно бежать: ЗАЖМИ X и иди. Отойди и добеги ещё раз."
				continue
			return


func _wait_sign() -> void:
	while _alive():
		await get_tree().process_frame
		if not _alive():
			return
		if not Game.busy and Input.is_action_just_pressed("confirm") and pos.distance_to(sign_pos) < 24.0:
			return


func _wait_menu() -> void:
	while _alive():
		await get_tree().process_frame
		if not _alive():
			return
		if menu_used and not Game.busy:
			return


func _practice_battle() -> void:
	active = false
	visible = false
	var b := Battle.new()
	b.boss_id = "dummy"
	b.training = true
	b.tutorial = true
	Game.screen_root.add_child(b)
	await Game.fade_to(0.0, 0.2)
	await b.finished
	var quit: bool = b.quit_all
	b.queue_free()
	if quit:
		await Game.end_training()
		return
	visible = true
	active = true


func _process(delta: float) -> void:
	t += delta
	view = Game.view_rect()
	moving = false
	if active and not Game.busy:
		_move(delta)
		if Input.is_action_just_pressed("menu"):
			menu_used = step >= 4 or menu_used
			Game.open_menu(pos)
	queue_redraw()


func _move(delta: float) -> void:
	var dir := Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
	if dir == Vector2.ZERO:
		return
	moving = true
	if absf(dir.x) >= absf(dir.y):
		facing = "right" if dir.x > 0.0 else "left"
	else:
		facing = "down" if dir.y > 0.0 else "up"
	var spd: float = 52.0
	if Input.is_action_pressed("cancel"):
		spd = 95.0
		ran_time += delta
	pos += dir.normalized() * spd * delta
	pos.x = clampf(pos.x, 16.0, 304.0)
	pos.y = clampf(pos.y, 56.0, 150.0)


func _draw() -> void:
	var f: Font = Game.font
	draw_rect(view, Color(0.05, 0.02, 0.05))
	draw_texture_rect(Art.ground_for("forest"), Rect2(view.position.x, 46.0, view.size.x, view.end.y - 46.0), true)
	draw_texture_rect(Art.path_tile(), Rect2(view.position.x, 88.0, view.size.x, 30.0), true)
	var x: float = view.position.x - 10.0
	var i: int = 0
	while x < view.end.x + 10.0:
		var tr: ImageTexture = Art.tree(i % 3)
		draw_texture(tr, Vector2(x - tr.get_width() * 0.5, 50.0 - tr.get_height()))
		x += 13.0
		i += 1
	_draw_sign()
	if step >= 1 and step <= 2:
		var pulse: float = 0.5 + 0.5 * sin(t * 4.0)
		draw_circle(target, 12.0 + 2.0 * pulse, Color(1.0, 0.4, 0.55, 0.18 + 0.12 * pulse))
		draw_arc(target, 12.0, 0.0, TAU, 28, UIKit.ROSE_LIGHT, 1.5)
	_draw_hero()
	var r := Rect2(10, 6, 300, 34)
	draw_rect(Rect2(r.position.x + 2.0, r.position.y + 2.0, r.size.x, r.size.y), Color(0, 0, 0, 0.5))
	UIKit.frame(self, r)
	draw_string(f, Vector2(r.position.x + 10.0, r.position.y + 11.0), Loc.t("ОБУЧЕНИЕ  %d / 5") % clampi(step, 1, 5), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, UIKit.ROSE)
	draw_multiline_string(f, Vector2(r.position.x + 10.0, r.position.y + 21.0), Loc.t(str(hint)), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20.0, 8, 2, Color.WHITE)


func _draw_sign() -> void:
	var p: Vector2 = sign_pos
	draw_rect(Rect2(p.x - 1.0, p.y - 4.0, 2, 10), Color(0.28, 0.17, 0.15))
	draw_rect(Rect2(p.x - 8.0, p.y - 10.0, 16, 8), Color(0.42, 0.28, 0.24))
	draw_rect(Rect2(p.x - 8.0, p.y - 10.0, 16, 1), Color(0.58, 0.42, 0.36))
	if step == 3:
		UIKit.diamond(self, Vector2(p.x, p.y - 16.0 + sin(t * 4.0) * 1.5), 2.5, UIKit.ROSE_LIGHT)


func _draw_hero() -> void:
	var st: int = 0
	if moving:
		st = int(t * 9.0) % 4
	var dname: String = "down"
	match facing:
		"up":
			dname = "up"
		"left", "right":
			dname = "side"
	var tex: ImageTexture = Art.hero(dname, st)
	draw_set_transform(pos, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.35))
	if facing == "left":
		draw_set_transform(Vector2(pos.x, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture(tex, Vector2(-11.0, pos.y - 29.0))
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_texture(tex, Vector2(pos.x - 11.0, pos.y - 29.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
