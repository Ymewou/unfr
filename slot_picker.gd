class_name SlotPicker
extends Node2D
## Окно выбора слота сохранения (8 слотов, прокрутка). Использование:
##   var i: int = await Game.pick_slot("Куда сохранить?")   # -1 — отмена

signal chosen(index: int)

var title: String = "Сохранить игру"
var sel: int = 0
var top: int = 0
var cache: Array = []
var confirm: bool = false
var confirm_sel: int = 1
var t: float = 0.0
var _skip_frame: int = -1
const ROWS := 4


func start(ttl: String, start_sel: int) -> void:
	title = ttl
	sel = clampi(start_sel, 0, Game.SLOTS - 1)
	top = clampi(sel - ROWS + 1, 0, maxi(0, Game.SLOTS - ROWS))
	cache = []
	for i in Game.SLOTS:
		cache.append(Game.read_slot(i))
	_skip_frame = Engine.get_process_frames()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if Engine.get_process_frames() <= _skip_frame:
		return
	if confirm:
		if Input.is_action_just_pressed("left") or Input.is_action_just_pressed("right") or Input.is_action_just_pressed("up") or Input.is_action_just_pressed("down"):
			confirm_sel = 1 - confirm_sel
			Game.sfx("move")
		elif Input.is_action_just_pressed("confirm"):
			Game.sfx("select")
			if confirm_sel == 0:
				chosen.emit(sel)
			else:
				confirm = false
		elif Input.is_action_just_pressed("cancel"):
			Game.sfx("back")
			confirm = false
		return
	if Input.is_action_just_pressed("up") and sel > 0:
		sel -= 1
		Game.sfx("move")
	elif Input.is_action_just_pressed("down") and sel < Game.SLOTS - 1:
		sel += 1
		Game.sfx("move")
	if sel < top:
		top = sel
	elif sel >= top + ROWS:
		top = sel - ROWS + 1
	if Input.is_action_just_pressed("confirm"):
		Game.sfx("select")
		if (cache[sel] as Dictionary).is_empty():
			chosen.emit(sel)
		else:
			confirm = true
			confirm_sel = 1
	elif Input.is_action_just_pressed("cancel"):
		Game.sfx("back")
		chosen.emit(-1)


func _draw() -> void:
	var f: Font = Game.font
	var v: Rect2 = Game.view_rect()
	draw_rect(v, Color(0, 0, 0, 0.7))
	UIKit.frame(self, Rect2(24, 8, 272, 164))
	draw_string(f, Vector2(0, 26), Loc.t(title).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, UIKit.ROSE_LIGHT)
	UIKit.rule(self, 96.0, 224.0, 31.0)
	for k in ROWS:
		var i: int = top + k
		if i >= Game.SLOTS:
			break
		var d: Dictionary = cache[i]
		var r := Rect2(36, 38 + k * 31, 248, 28)
		UIKit.slot_card(self, r, i + 1, Game.slot_summary(d), d.is_empty(), i == sel, t, f)
	if top > 0:
		UIKit.diamond(self, Vector2(160, 35), 2.5, UIKit.ROSE_LIGHT)
	if top + ROWS < Game.SLOTS:
		UIKit.diamond(self, Vector2(160, 166), 2.5, UIKit.ROSE_LIGHT)
	draw_string(f, Vector2(0, 166), Loc.t(str("Z — выбрать     X — назад")), HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.85, 0.7, 0.78))
	if confirm:
		var r2 := Rect2(70, 62, 180, 52)
		draw_rect(Rect2(r2.position.x + 2.0, r2.position.y + 3.0, r2.size.x, r2.size.y), Color(0, 0, 0, 0.6))
		UIKit.frame(self, r2)
		draw_string(f, Vector2(r2.position.x, r2.position.y + 16.0), Loc.t(str("Слот занят. Перезаписать?")), HORIZONTAL_ALIGNMENT_CENTER, r2.size.x, 8, UIKit.ROSE_LIGHT)
		for k in 2:
			var pr := Rect2(r2.position.x + 12.0 + k * 84.0, r2.position.y + 26.0, 72, 16)
			UIKit.plate(self, pr, k == confirm_sel, 1.0, t)
			draw_string(f, Vector2(pr.position.x, pr.position.y + 11.0), Loc.t(str("Да" if k == 0 else "Нет")), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 9, Color.WHITE)
