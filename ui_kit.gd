class_name UIKit
extends RefCounted
## Общие элементы интерфейса в стиле игры: ромбики, орнаментные кнопки и рамки.
## Все функции рисуют на переданном CanvasItem (вызывать только из его _draw).

const ROSE := Color(0.93, 0.36, 0.5)
const ROSE_DARK := Color(0.45, 0.08, 0.2)
const ROSE_LIGHT := Color(1.0, 0.62, 0.72)
const PLATE := Color(0.10, 0.015, 0.05)


static func diamond(c: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)]), col)


## Кнопка-«гексагон» с заострёнными краями. strong — выбранная (светлая рамка, свечение).
static func plate(c: CanvasItem, r: Rect2, strong: bool, alpha: float = 1.0, t: float = 0.0) -> void:
	var tip: float = minf(10.0, r.size.y * 0.5)
	var cy: float = r.position.y + r.size.y * 0.5
	var pts := PackedVector2Array([
		Vector2(r.position.x + tip, r.position.y), Vector2(r.end.x - tip, r.position.y),
		Vector2(r.end.x, cy), Vector2(r.end.x - tip, r.end.y),
		Vector2(r.position.x + tip, r.end.y), Vector2(r.position.x, cy)])
	var fill: Color = Color(0.17, 0.02, 0.07, 0.92 * alpha) if strong else Color(0.08, 0.015, 0.04, 0.55 * alpha)
	c.draw_colored_polygon(pts, fill)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	if strong:
		var pulse: float = 0.75 + 0.25 * sin(t * 3.0)
		c.draw_polyline(closed, Color(ROSE.r, ROSE.g, ROSE.b, 0.95 * alpha * pulse), 1.5)
		var inner := PackedVector2Array([
			Vector2(r.position.x + tip + 1.5, r.position.y + 2.0), Vector2(r.end.x - tip - 1.5, r.position.y + 2.0),
			Vector2(r.end.x - 3.5, cy), Vector2(r.end.x - tip - 1.5, r.end.y - 2.0),
			Vector2(r.position.x + tip + 1.5, r.end.y - 2.0), Vector2(r.position.x + 3.5, cy),
			Vector2(r.position.x + tip + 1.5, r.position.y + 2.0)])
		c.draw_polyline(inner, Color(ROSE_DARK.r + 0.2, ROSE_DARK.g, ROSE_DARK.b + 0.1, 0.8 * alpha), 1.0)
		diamond(c, Vector2(r.position.x + 9.0, cy), 2.2, Color(ROSE.r, ROSE.g, ROSE.b, alpha))
		diamond(c, Vector2(r.end.x - 9.0, cy), 2.2, Color(ROSE.r, ROSE.g, ROSE.b, alpha))
		diamond(c, Vector2(r.position.x - 4.0, cy), 1.6, Color(ROSE.r, ROSE.g, ROSE.b, 0.7 * alpha))
		diamond(c, Vector2(r.end.x + 4.0, cy), 1.6, Color(ROSE.r, ROSE.g, ROSE.b, 0.7 * alpha))
	else:
		c.draw_polyline(closed, Color(ROSE_DARK.r + 0.15, ROSE_DARK.g + 0.02, ROSE_DARK.b + 0.08, 0.55 * alpha), 1.0)
		diamond(c, Vector2(r.position.x + 9.0, cy), 1.5, Color(ROSE.r, ROSE.g, ROSE.b, 0.65 * alpha))


## Прямоугольная рамка с ромбиками по углам (панели списков, настроек).
static func frame(c: CanvasItem, r: Rect2, alpha: float = 1.0) -> void:
	c.draw_rect(r, Color(PLATE.r, PLATE.g, PLATE.b, 0.88 * alpha))
	c.draw_rect(r, Color(ROSE.r, ROSE.g, ROSE.b, 0.85 * alpha), false, 1.5)
	c.draw_rect(r.grow(-3.0), Color(ROSE_DARK.r + 0.15, ROSE_DARK.g, ROSE_DARK.b + 0.05, 0.7 * alpha), false, 1.0)
	for px in [r.position.x, r.end.x]:
		for py in [r.position.y, r.end.y]:
			diamond(c, Vector2(float(px), float(py)), 2.4, Color(ROSE_LIGHT.r, ROSE_LIGHT.g, ROSE_LIGHT.b, alpha))


## Линия с ромбиками на концах (разделитель, подвал).
static func rule(c: CanvasItem, x0: float, x1: float, y: float, alpha: float = 1.0) -> void:
	var col := Color(ROSE.r, ROSE.g, ROSE.b, 0.55 * alpha)
	c.draw_line(Vector2(x0, y), Vector2(x1, y), col, 1.0)
	diamond(c, Vector2(x0, y), 2.0, Color(ROSE.r, ROSE.g, ROSE.b, alpha))
	diamond(c, Vector2(x1, y), 2.0, Color(ROSE.r, ROSE.g, ROSE.b, alpha))


## Круг-кнопка с ромбиками по сторонам света (кнопки управления).
static func ring(c: CanvasItem, center: Vector2, r: float, alpha: float, pressed: bool) -> void:
	var a: float = alpha
	c.draw_circle(center, r, Color(0.20, 0.02, 0.09, (0.55 if pressed else 0.34) * a))
	c.draw_arc(center, r, 0.0, TAU, 32, Color(ROSE.r, ROSE.g, ROSE.b, (0.95 if pressed else 0.65) * a), 1.4)
	c.draw_arc(center, r - 2.4, 0.0, TAU, 28, Color(ROSE_DARK.r + 0.25, ROSE_DARK.g, ROSE_DARK.b + 0.1, 0.5 * a), 1.0)
	for k in 4:
		var ang: float = float(k) * PI * 0.5
		diamond(c, center + Vector2(cos(ang), sin(ang)) * (r + 1.5), 1.7, Color(ROSE.r, ROSE.g, ROSE.b, 0.8 * a))


## Карточка слота сохранения (меню и окно выбора слота). lines — две строки текста.
static func slot_card(c: CanvasItem, r: Rect2, num: int, lines: Array, empty: bool, on: bool, t: float, f: Font) -> void:
	plate(c, r, on, 1.0, t)
	c.draw_string(f, Vector2(r.position.x + 16.0, r.position.y + 20.0), Loc.t(str(str(num))), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ROSE_LIGHT if on else Color(0.7, 0.4, 0.5))
	c.draw_string(f, Vector2(r.position.x + 36.0, r.position.y + 12.0), Loc.t(str(str(lines[0]))), HORIZONTAL_ALIGNMENT_LEFT, 196.0, 9, Color(0.75, 0.65, 0.7) if empty else Color.WHITE)
	c.draw_string(f, Vector2(r.position.x + 36.0, r.position.y + 23.0), Loc.t(str(str(lines[1]))), HORIZONTAL_ALIGNMENT_LEFT, 196.0, 7, Color(0.85, 0.72, 0.78))
