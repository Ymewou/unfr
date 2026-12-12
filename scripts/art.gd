class_name Art
extends RefCounted
## Процедурная пиксель-графика: спрайты заданы строками, поэтому игра работает без внешних картинок.
## Потом любой спрайт можно заменить на настоящий PNG.

static var _cache: Dictionary = {}

const HERO_DOWN := [
	"...HHHH...",
	"..HHHRHH..",
	".HHHHHHHH.",
	".HRSSSSRH.",
	".HSGSSGSH.",
	".HSSSSSSH.",
	"..HHSSHH..",
	"..CCCCCC..",
	".SCCCCCCS.",
	".SCCCCCCS.",
	"..CCCCCC..",
	"..DD..DD..",
	"..DD..DD..",
	"..BB..BB..",
]

const HERO_UP := [
	"...HHHH...",
	"..HHHRHH..",
	".HHHHHHHH.",
	".HHHHHHHH.",
	".HRHHHHRH.",
	".HHHHHHHH.",
	"..HHHHHH..",
	"..CCCCCC..",
	".SCCCCCCS.",
	".SCCCCCCS.",
	"..CCCCCC..",
	"..DD..DD..",
	"..DD..DD..",
	"..BB..BB..",
]

const HERO_SIDE := [
	"...HHHH...",
	"..HHHRHH..",
	".HHHHHHHH.",
	".HHHRSSSH.",
	".HHHHSSGS.",
	".HRHHSSSS.",
	"..HHHSSH..",
	"..CCCCCC..",
	"..CCCCCS..",
	"..CCCCCS..",
	"..CCCCCC..",
	"...DDDD...",
	"...DDDD...",
	"...BBBBB..",
]

const OWL := [
	".BB....BB.",
	".BBBBBBBB.",
	"BBWWBBWWBB",
	"BBWKBBWKBB",
	"BBWWYYWWBB",
	".BBBBBBBB.",
	".BBWWWWBB.",
	".BBWWWWBB.",
	"..BBBBBB..",
	"..YY..YY..",
]

const SOUL := [
	".XX.XX.",
	"XXXXXXX",
	"XXXXXXX",
	".XXXXX.",
	"..XXX..",
	"...X...",
]

static var _vig: ImageTexture = null


static func _make(rows: Array, pal: Dictionary) -> ImageTexture:
	var h: int = rows.size()
	var w: int = String(rows[0]).length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var row: String = rows[y]
		for x in w:
			var ch: String = row[x]
			if pal.has(ch):
				img.set_pixel(x, y, pal[ch])
	return ImageTexture.create_from_image(img)


static func hero(dir: String, step: int) -> ImageTexture:
	var key: String = "h_%s_%d" % [dir, step]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = []
	match dir:
		"up":
			rows = HERO_UP.duplicate()
		"side":
			rows = HERO_SIDE.duplicate()
		_:
			rows = HERO_DOWN.duplicate()
	if step == 1:
		var n: int = rows.size()
		if dir == "side":
			rows[n - 3] = "...DDDD..."
			rows[n - 2] = "....DDD..."
			rows[n - 1] = "....BBBB.."
		else:
			rows[n - 3] = "..DD..DD.."
			rows[n - 2] = "...DD.DD.."
			rows[n - 1] = "...BB.BB.."
	var pal := {
		"H": Color("6b3f26"), "R": Color("e0202f"), "S": Color("f2cba6"), "G": Color("2fe070"),
		"C": Color("55607f"), "D": Color("2b2638"), "B": Color("18141f"),
	}
	var tex: ImageTexture = _make(rows, pal)
	_cache[key] = tex
	return tex


static func owl() -> ImageTexture:
	if _cache.has("owl"):
		return _cache["owl"]
	var pal := {
		"B": Color("7a5a3a"), "W": Color("f3ead8"), "K": Color("14101a"), "Y": Color("e8b840"),
	}
	var tex: ImageTexture = _make(OWL, pal)
	_cache["owl"] = tex
	return tex


static func soul() -> ImageTexture:
	if _cache.has("soul"):
		return _cache["soul"]
	var tex: ImageTexture = _make(SOUL, {"X": Color("2fe070")})
	_cache["soul"] = tex
	return tex


static func vignette() -> ImageTexture:
	if _vig != null:
		return _vig
	var w: int = 160
	var h: int = 90
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx: float = (x - w * 0.5) / (w * 0.5)
			var dy: float = (y - h * 0.5) / (h * 0.5)
			var d: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf((d - 0.55) * 0.75, 0.0, 0.7)
			img.set_pixel(x, y, Color(0, 0, 0, a))
	_vig = ImageTexture.create_from_image(img)
	return _vig


## Рисует Старого Багрянника (босс 1). mood: 0 — злой, 1 — спокойный, 2 — спит.
static func draw_redwood(c: CanvasItem, base: Vector2, s: float, mood: int, t: float, flash: float = 0.0) -> void:
	var bark := Color(0.17, 0.07, 0.09).lerp(Color.WHITE, flash)
	var bark2 := Color(0.27, 0.11, 0.14).lerp(Color.WHITE, flash)
	c.draw_rect(Rect2(base.x - 12.0 * s, base.y - 44.0 * s, 24.0 * s, 44.0 * s), bark)
	c.draw_rect(Rect2(base.x - 4.0 * s, base.y - 44.0 * s, 3.0 * s, 44.0 * s), bark2)
	var hws: Array = [48.0, 40.0, 30.0, 19.0]
	var cols: Array = [
		Color(0.45, 0.05, 0.10), Color(0.58, 0.07, 0.14),
		Color(0.70, 0.10, 0.18), Color(0.82, 0.16, 0.24),
	]
	for i in 4:
		var hw: float = float(hws[i]) * s
		var yb: float = base.y - (24.0 + 16.0 * i) * s
		var sw: float = sin(t * 1.3 + i) * 1.4 * s
		var col: Color = (cols[i] as Color).lerp(Color.WHITE, flash)
		var pts := PackedVector2Array([
			Vector2(base.x - hw + sw, yb),
			Vector2(base.x + hw + sw, yb),
			Vector2(base.x + sw * 1.6, yb - 30.0 * s),
		])
		c.draw_colored_polygon(pts, col)
	var ey: float = base.y - 56.0 * s
	var eye_col := Color(0.8, 0.95, 1.0)
	var eh: float = 4.0 * s
	if mood == 1:
		eye_col = Color(0.65, 0.9, 0.75)
		eh = 2.5 * s
	elif mood == 2:
		eye_col = Color(0.1, 0.03, 0.05)
		eh = 1.0 * s
	c.draw_rect(Rect2(base.x - 12.0 * s, ey, 7.0 * s, eh), eye_col)
	c.draw_rect(Rect2(base.x + 5.0 * s, ey, 7.0 * s, eh), eye_col)
	c.draw_rect(Rect2(base.x - 8.0 * s, ey + 11.0 * s, 16.0 * s, 3.0 * s), Color(0.06, 0.01, 0.03))
