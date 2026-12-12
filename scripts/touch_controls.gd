class_name TouchControls
extends Control
## Экранные кнопки: D-pad слева, Z / X / C справа. Превращает касания в действия Input.

const BTN_R := 17.0

var dpad_c: Vector2 = Vector2.ZERO
var dpad_r: float = 34.0
var btn_pos: Dictionary = {}
var touches: Dictionary = {}
var dstate: Dictionary = {"left": false, "right": false, "up": false, "down": false}
var vp: Vector2 = Vector2(320, 180)
var alpha_k: float = 1.0  # прозрачность кнопок (меняется в настройках)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	vp = get_viewport().get_visible_rect().size
	size = vp
	dpad_c = Vector2(40.0, vp.y - 42.0)
	btn_pos = {
		"confirm": Vector2(vp.x - 30.0, vp.y - 50.0),
		"cancel": Vector2(vp.x - 64.0, vp.y - 26.0),
		"menu": Vector2(vp.x - 30.0, vp.y - 92.0),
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
	if p.distance_to(dpad_c) < dpad_r * 1.7:
		touches[idx] = "dpad"
		_update_dpad(p)
		return
	for n in btn_pos:
		var c: Vector2 = btn_pos[n]
		if p.distance_to(c) < BTN_R + 7.0:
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
	if ax > 7.0 and ax > ay * 0.45:
		want["right" if v.x > 0.0 else "left"] = true
	if ay > 7.0 and ay > ax * 0.45:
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


func _process(_d: float) -> void:
	queue_redraw()


func _a(x: float) -> float:
	return clampf(x * alpha_k, 0.0, 1.0)


func _draw() -> void:
	var f: Font = Game.font
	draw_circle(dpad_c, dpad_r, Color(1, 1, 1, _a(0.07)))
	draw_arc(dpad_c, dpad_r, 0.0, TAU, 32, Color(1, 1, 1, _a(0.35)), 1.0)
	var dirs := {"up": Vector2(0, -1), "down": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}
	for d in dirs:
		var v: Vector2 = dirs[d]
		var c: Vector2 = dpad_c + v * 21.0
		var on: bool = Input.is_action_pressed(str(d))
		var perp := Vector2(-v.y, v.x)
		var pts := PackedVector2Array([c + v * 7.0, c - v * 4.0 + perp * 6.0, c - v * 4.0 - perp * 6.0])
		draw_colored_polygon(pts, Color(1, 1, 1, _a(0.8 if on else 0.35)))
	var labels := {"confirm": "Z", "cancel": "X", "menu": "C"}
	for n in btn_pos:
		var c2: Vector2 = btn_pos[n]
		var on2: bool = Input.is_action_pressed(str(n))
		draw_circle(c2, BTN_R, Color(1, 1, 1, _a(0.22 if on2 else 0.08)))
		draw_arc(c2, BTN_R, 0.0, TAU, 28, Color(1, 1, 1, _a(0.4)), 1.0)
		draw_string(f, c2 + Vector2(-BTN_R, 4.0), str(labels[n]), HORIZONTAL_ALIGNMENT_CENTER, BTN_R * 2.0, 12, Color(1, 1, 1, _a(0.7)))
