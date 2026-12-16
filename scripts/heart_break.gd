class_name HeartBreak
extends Node2D
## Анимация смерти: бордовое сердце на чёрном, трещина, две половинки, осколки.
## Использование: await Game.heart_break(позиция_души)

signal done

const TINT := Color(0.80, 0.07, 0.20)

var heart_pos: Vector2 = Vector2(160, 100)
var t: float = 0.0
var running: bool = false
var cracked: bool = false
var shattered: bool = false
var shards: Array = []


func play() -> void:
	running = true
	Game.sfx("hit")
	await done


func _process(delta: float) -> void:
	if not running:
		return
	t += delta
	if t >= 1.15 and not cracked:
		cracked = true
		Game.sfx("crack")
	if t >= 1.85 and not shattered:
		shattered = true
		Game.sfx("shatter")
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 9:
			shards.append({
				"p": heart_pos + Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(-6.0, 6.0)),
				"v": Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-90.0, -10.0)),
				"r": rng.randf_range(0.0, TAU), "w": rng.randf_range(-8.0, 8.0),
			})
	if shattered:
		for sh in shards:
			var v: Vector2 = sh["v"]
			v.y += 170.0 * delta
			sh["v"] = v
			sh["p"] = (sh["p"] as Vector2) + v * delta
			sh["r"] = float(sh["r"]) + float(sh["w"]) * delta
	if t >= 3.4:
		running = false
		done.emit()
	queue_redraw()


func _draw() -> void:
	if not running:
		return
	draw_rect(Rect2(-400, -400, 1120, 980), Color(0, 0, 0, clampf(t / 0.35, 0.0, 1.0)))
	var a: float = clampf((t - 0.15) / 0.2, 0.0, 1.0)
	var sz := Vector2(27, 24)
	var tl: Vector2 = heart_pos - sz * 0.5
	if not shattered:
		if not cracked:
			var pulse: float = 1.0 + 0.04 * sin(t * 14.0)
			draw_set_transform(heart_pos, 0.0, Vector2(pulse, pulse))
			draw_texture_rect(Art.heart_full(Color(TINT.r, TINT.g, TINT.b, a)), Rect2(-sz * 0.5, sz), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var k: float = clampf((t - 1.15) / 0.7, 0.0, 1.0)
			var off: float = 1.0 + 3.0 * k
			draw_texture_rect(Art.heart_half(0, TINT), Rect2(tl + Vector2(-off, 0.0), sz), false)
			draw_texture_rect(Art.heart_half(1, TINT), Rect2(tl + Vector2(off, 0.0), sz), false)
	else:
		var fade_out: float = clampf(1.0 - (t - 1.85) / 1.4, 0.0, 1.0)
		for sh in shards:
			draw_set_transform(sh["p"], float(sh["r"]), Vector2.ONE)
			draw_rect(Rect2(-3.0, -1.0, 6.0, 2.0), Color(TINT.r, TINT.g, TINT.b, fade_out))
			draw_rect(Rect2(-3.0, -1.0, 2.0, 1.0), Color(1.0, 0.5, 0.6, fade_out))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
