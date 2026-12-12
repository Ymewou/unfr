class_name Title
extends Node2D
## Титульный экран.

var sel: int = 0
var opts: Array = []
var t: float = 0.0
var leaves: Array = []


func _ready() -> void:
	if Game.has_save():
		opts = ["Продолжить", "Новая игра"]
	else:
		opts = ["Новая игра"]
	for i in 34:
		leaves.append({"p": Vector2(randf() * 320.0, randf() * 180.0), "v": randf_range(8.0, 24.0), "ph": randf() * TAU})
	Game.fade_to(0.0, 0.5)


func _process(delta: float) -> void:
	t += delta
	for l in leaves:
		var p: Vector2 = l["p"]
		p.y += float(l["v"]) * delta
		p.x += sin(t + float(l["ph"])) * 10.0 * delta
		if p.y > 184.0:
			p.y = -4.0
			p.x = randf() * 320.0
		l["p"] = p
	if not Game.busy:
		if Input.is_action_just_pressed("up") and sel > 0:
			sel -= 1
			Game.sfx("move")
		elif Input.is_action_just_pressed("down") and sel < opts.size() - 1:
			sel += 1
			Game.sfx("move")
		elif Input.is_action_just_pressed("confirm"):
			Game.busy = true
			Game.sfx("select")
			if str(opts[sel]) == "Продолжить":
				Game.continue_game()
			else:
				Game.new_game()
	queue_redraw()


func _draw() -> void:
	var f: Font = Game.font
	for i in 6:
		var k: float = float(i) / 5.0
		draw_rect(Rect2(0, i * 30, 320, 30), Color(0.08 + 0.10 * k, 0.03 + 0.02 * k, 0.05 + 0.03 * k))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 120), Vector2(50, 70), Vector2(90, 100), Vector2(150, 50), Vector2(210, 105), Vector2(270, 65), Vector2(320, 110), Vector2(320, 140), Vector2(0, 140)]), Color(0.16, 0.12, 0.17))
	for i in 16:
		var x: float = i * 21.0 + 6.0
		var h: float = 38.0 + (i * 13 % 17)
		var by: float = 182.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 14.0, by), Vector2(x + 14.0, by), Vector2(x, by - h)]), Color(0.42, 0.05, 0.11))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 10.0, by - 12.0), Vector2(x + 10.0, by - 12.0), Vector2(x, by - h - 10.0)]), Color(0.6, 0.09, 0.17))
	for l in leaves:
		var p: Vector2 = l["p"]
		draw_rect(Rect2(p, Vector2(2, 2)), Color(0.9, 0.2, 0.25, 0.8))
	draw_string(f, Vector2(2, 62), "unfr", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 40, Color(0.0, 0.0, 0.0, 0.6))
	draw_string(f, Vector2(0, 60), "unfr", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 40, Color(0.9, 0.18, 0.27))
	draw_string(f, Vector2(0, 76), "К р а с н ы й   Л е с", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 10, Color(0.8, 0.85, 0.95))
	for i in opts.size():
		var s: String = str(opts[i])
		var col := Color(1.0, 0.9, 0.3) if i == sel else Color(0.85, 0.85, 0.9)
		draw_string(f, Vector2(0, 108 + i * 16), ("> " if i == sel else "") + s, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 11, col)
	draw_string(f, Vector2(0, 172), "v0.1  •  MIT  •  Ymewou", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 7, Color(0.6, 0.6, 0.65))
