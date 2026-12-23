class_name TouchControls
extends Control
## Экранные кнопки в стиле игры: орнаментные круги слева (D-pad) и справа (C, Z, X).
## Касания превращаются в действия Input. Кнопки полупрозрачные, яркость задаётся в настройках.

const BTN_R := 11.5
const DPAD_R := 24.0

var dpad_c: Vector2 = Vector2.ZERO
var btn_pos: Dictionary = {}
var touches: Dictionary = {}
var dstate: Dictionary = {"left": false, "right": false, "up": false, "down": false}
var vp: Vector2 = Vector2(320, 180)
var alpha_k: float = 1.0  # множитель яркости (меняется в настройках)
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	vp = get_viewport().get_visible_rect().size
	size = vp
	dpad_c = Vector2(DPAD_R + 14.0, vp.y - DPAD_R - 12.0)
	btn_pos = {
		"menu": Vector2(vp.x - BTN_R - 14.0, vp.y - 82.0),
		"confirm": Vector2(vp.x - BTN_R - 14.0, vp.y - 54.0),
		"cancel": Vector2(vp.x - BTN_R - 44.0, vp.y - 28.0),
	}


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_press(e.index, e.position)
		else:
			_release(e.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if touches.get(d.index, "") == "dpad":
			_update_dpad(d.position)


func _press(idx: int, p: Vector2) -> void:
	if p.distance_to(dpad_c) < DPAD_R * 1.9:
		touches[idx] = "dpad"
		_update_dpad(p)
		return
	for n in btn_pos:
		var c: Vector2 = btn_pos[n]
		if p.distance_to(c) < BTN_R + 9.0:
			touches[idx] = n
			_set_action(str(n), true)
			return


func _release(idx: int) -> void:
	if not touches.has(idx):
		return
	var what: String = str(touches[idx])
	touches.erase(idx)
	if what == "dpad":
		for k in dstate:
			dstate[k] = false
			_set_action(str(k), false)
	else:
		_set_action(what, false)


func _update_dpad(p: Vector2) -> void:
	var v: Vector2 = p - dpad_c
	var want := {"left": false, "right": false, "up": false, "down": false}
	var ax: float = absf(v.x)
	var ay: float = absf(v.y)
	if ax > 6.0 and ax > ay * 0.45:
		want["right" if v.x > 0.0 else "left"] = true
	if ay > 6.0 and ay > ax * 0.45:
		want["down" if v.y > 0.0 else "up"] = true
	for k in want:
		if want[k] != dstate[k]:
			dstate[k] = want[k]
			_set_action(str(k), bool(want[k]))


func _set_action(a: String, down: bool) -> void:
	if down:
		Input.action_press(a)
	else:
		Input.action_release.call_deferred(a)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var f: Font = Game.font
	var a: float = clampf(0.7 * alpha_k, 0.12, 1.0)
	# D-pad
	var any: bool = false
	for k in dstate:
		if dstate[k]:
			any = true
	UIKit.ring(self, dpad_c, DPAD_R, a, any)
	var dirs := {"up": Vector2(0, -1), "down": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}
	for d in dirs:
		var v: Vector2 = dirs[d]
		var c: Vector2 = dpad_c + v * 14.0
		var on: bool = Input.is_action_pressed(str(d))
		var perp := Vector2(-v.y, v.x)
		var pts := PackedVector2Array([c + v * 5.5, c - v * 3.5 + perp * 5.0, c - v * 3.5 - perp * 5.0])
		var col: Color = UIKit.ROSE_LIGHT if on else UIKit.ROSE
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, (0.95 if on else 0.6) * a))
	draw_rect(Rect2(dpad_c - Vector2(5, 5), Vector2(10, 10)), Color(0.12, 0.015, 0.06, 0.6 * a))
	UIKit.diamond(self, dpad_c, 3.0, Color(UIKit.ROSE.r, UIKit.ROSE.g, UIKit.ROSE.b, 0.45 * a))
	# кнопки
	var labels := {"confirm": "Z", "cancel": "X", "menu": "C"}
	for n in btn_pos:
		var c2: Vector2 = btn_pos[n]
		var on2: bool = Input.is_action_pressed(str(n))
		UIKit.ring(self, c2, BTN_R, a, on2)
		draw_string(f, c2 + Vector2(-BTN_R, 4.0), str(labels[n]), HORIZONTAL_ALIGNMENT_CENTER, BTN_R * 2.0, 11, Color(1.0, 0.86, 0.9, (0.98 if on2 else 0.78) * a))
