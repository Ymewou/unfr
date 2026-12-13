class_name Art
extends RefCounted
## Графика: маленькие спрайты заданы строками, большие текстуры (небо, горы, деревья, земля)
## запечены в ArtData. Никакой тяжёлой генерации при запуске — игра стартует мгновенно.

static var _cache: Dictionary = {}

# Палитра крон: от тёмного к светлому багровому
const RAMP := [
	Color(0.10, 0.02, 0.05), Color(0.22, 0.04, 0.09), Color(0.36, 0.06, 0.13),
	Color(0.52, 0.09, 0.18), Color(0.68, 0.13, 0.23), Color(0.82, 0.20, 0.29),
]

# ---------------------------------------------------------------- героиня 14x20
const HERO_DOWN := [
	"....dHHHHd....",
	"...dHhHHHHd...",
	"..dHhHHHHHHd..",
	".dHRHHHHHHRHd.",
	".dHHSSSSSSSSHd",
	".dHSSSSSSSSHd.",
	".dHSggSSggSHd.",
	".dRSGGSSGGSHd.",
	".dRSSpSSpSSHd.",
	"..dHSSmmSSHd..",
	"...dHSSSSHd...",
	"..dRRRRRRRRd..",
	".dCCCCRRCCCCd.",
	".dCCCCRRCCCCd.",
	".dcCCCCCCCCcd.",
	".dSCCCCCCCCSd.",
	"..dCCCCCCCCd..",
	"...dDD..DDd...",
	"...dDD..DDd...",
	"...BBB..BBB...",
]

const HERO_UP := [
	"....dHHHHd....",
	"...dHhHHHHd...",
	"..dHhHHHHHHd..",
	".dHRHHHHHHRHd.",
	".dHHHHHHHHHHd.",
	".dRHHHHhHHHHd.",
	".dRHHHHHHHHHd.",
	".dHHHHHHHRHHd.",
	".dHHHHHHHHHHd.",
	"..dHHHHHHHHd..",
	"...dHHHHHHd...",
	"..dRRRRRRRRd..",
	".dCCCCCCCCCCd.",
	".dCCCCCCCCCCd.",
	".dcCCCCCCCCcd.",
	".dSCCCCCCCCSd.",
	"..dCCCCCCCCd..",
	"...dDD..DDd...",
	"...dDD..DDd...",
	"...BBB..BBB...",
]

const HERO_SIDE := [
	"....dHHHHd....",
	"...dHhHHHHd...",
	"..dHhHHHHHHd..",
	".dHHHHHHHHRHd.",
	".dHHHHHHSSSSd.",
	".dHHRHHSSSSSd.",
	".dHHRHHSSSgSd.",
	".dHHRHHSSSGSd.",
	".dHHHHHSSpSSd.",
	"..dHHHHSSmSd..",
	"...dHHHSSSd...",
	"..dHRRRRRRd...",
	"..dCCCCCCCCd..",
	"..dCCCCCCCSd..",
	"..dcCCCCCCCd..",
	"..dCCCCCCCSd..",
	"..dCCCCCCCCd..",
	"...dDDDDDDd...",
	"...dDDDDDDd...",
	"...BBBBBBBB...",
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

const ICON_ATTACK := [
	"......XX",
	".....XXX",
	"....XXX.",
	".X.XXX..",
	"..XXX...",
	"..XX....",
	".X.X....",
	"X.......",
]
const ICON_ACT := [
	"...XX...",
	"...XX...",
	"XXXXXXXX",
	".XXXXXX.",
	"..XXXX..",
	".XXXXXX.",
	".XX..XX.",
	"XX....XX",
]
const ICON_ITEM := [
	"..XXXX..",
	".XXXXXX.",
	"XXXXXXXX",
	"XXXXXXXX",
	"...XX...",
	"...XX...",
	"...XX...",
	"..XXXX..",
]
const ICON_MERCY := [
	".XX..XX.",
	"XXXXXXXX",
	"XXXXXXXX",
	"XXXXXXXX",
	".XXXXXX.",
	"..XXXX..",
	"...XX...",
	"........",
]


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
			rows[n - 3] = "..dDD..DDd...."
			rows[n - 2] = "..dDD..DDd...."
			rows[n - 1] = "..BBB..BBB...."
		else:
			rows[n - 3] = "...dDD...DDd.."
			rows[n - 2] = "...dDD....DD.."
			rows[n - 1] = "..BBB....BBB.."
	var pal := {
		"d": Color("3a2018"), "H": Color("7a4a2e"), "h": Color("9b6440"),
		"R": Color("c92c3c"), "S": Color("f3cfae"), "p": Color("e8a39b"), "m": Color("b25f62"),
		"g": Color("2a5c37"), "G": Color("4fae68"),
		"C": Color("4d5878"), "c": Color("38405a"), "D": Color("2c2738"), "B": Color("1b1620"),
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


static func icon(n: String) -> ImageTexture:
	var key: String = "icon_" + n
	if _cache.has(key):
		return _cache[key]
	var rows: Array = ICON_ATTACK
	match n:
		"act":
			rows = ICON_ACT
		"item":
			rows = ICON_ITEM
		"mercy":
			rows = ICON_MERCY
	var tex: ImageTexture = _make(rows, {"X": Color.WHITE})
	_cache[key] = tex
	return tex


## Загружает запечённую PNG-текстуру из ArtData (с запасным вариантом, если данных нет).
static func _baked(key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.new()
	var ok: bool = false
	if ArtData.DATA.has(key):
		var bytes: PackedByteArray = Marshalls.base64_to_raw(str(ArtData.DATA[key]))
		ok = img.load_png_from_buffer(bytes) == OK
	if not ok:
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.2, 0.05, 0.1, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func vignette() -> ImageTexture:
	return _baked("vignette")


static func sky_tex() -> ImageTexture:
	return _baked("sky")


static func mountains_tex() -> ImageTexture:
	return _baked("mountains")


static func ground() -> ImageTexture:
	return _baked("ground")


static func path_tile() -> ImageTexture:
	return _baked("path")


## Деревья: варианты 0..2 — высокие, 3..5 — низкие (для переднего плана).
static func tree(v: int) -> ImageTexture:
	return _baked("tree%d" % posmod(v, 6))


static func boss_tex(kind: String) -> ImageTexture:
	return _baked("boss_world" if kind == "world" else "boss_battle")


## Пучок травы (маленький спрайт, рисуется кодом один раз).
static func tuft(v: int) -> ImageTexture:
	var key: String = "tuft_%d" % v
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + v
	var w: int = 9
	var h: int = 7
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var blades: int = 3 + v % 3
	for i in blades:
		var x0: int = 1 + rng.randi_range(0, 6)
		var bh: int = rng.randi_range(3, 6)
		var lean: int = rng.randi_range(-1, 1)
		for k in bh:
			var yy: int = h - 1 - k
			var xx: int = clampi(x0 + int(float(k) * float(lean) * 0.4), 0, w - 1)
			var col := Color(0.22, 0.05, 0.10)
			if k >= bh - 1:
				col = Color(0.72, 0.16, 0.24)
				if v % 4 == 3:
					col = Color(0.50, 0.56, 0.66)
			elif k >= 2:
				col = Color(0.48, 0.09, 0.17)
			img.set_pixel(xx, yy, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Старый Багрянник. kind: "world" или "battle"; mood: 0 — злой, 1 — спокойный, 2 — спит.
static func draw_redwood(c: CanvasItem, base: Vector2, kind: String, mood: int, t: float, flash: float = 0.0) -> void:
	var tex: ImageTexture = boss_tex(kind)
	var tw: int = tex.get_width()
	var th: int = tex.get_height()
	var sw: float = roundf(sin(t * 1.3))
	var f: float = 1.0 + flash * 2.0
	c.draw_texture(tex, Vector2(base.x - tw * 0.5 + sw, base.y - th), Color(f, f, f, 1.0))
	var ey: float = base.y - th * 0.56
	var sp: float = tw * 0.14
	var cx: float = base.x + sw
	for side in [-1.0, 1.0]:
		var ex: float = cx + float(side) * sp
		c.draw_rect(Rect2(ex - 4.0, ey - 3.0, 8.0, 6.0), Color(0.05, 0.01, 0.03))
		if mood == 0:
			c.draw_rect(Rect2(ex - 2.5, ey - 1.0, 5.0, 3.0), Color(0.84, 0.95, 1.0))
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(ex - 4.5, ey - 4.0 - float(side)), Vector2(ex + 4.5, ey - 4.0 + float(side)),
				Vector2(ex + 4.5, ey - 2.0), Vector2(ex - 4.5, ey - 2.0)]), Color(0.05, 0.01, 0.03))
		elif mood == 1:
			c.draw_rect(Rect2(ex - 2.5, ey - 0.5, 5.0, 2.0), Color(0.62, 0.86, 0.72))
		else:
			c.draw_rect(Rect2(ex - 2.5, ey, 5.0, 1.0), Color(0.55, 0.15, 0.2))
	var my: float = ey + 9.0
	if mood == 0:
		for i in 5:
			c.draw_rect(Rect2(cx - 7.0 + i * 3.0, my + (i % 2) * 2.0, 3.0, 2.0), Color(0.05, 0.01, 0.03))
	else:
		c.draw_rect(Rect2(cx - 5.0, my + 1.0, 10.0, 1.0), Color(0.05, 0.01, 0.03))


## Небо, горы, далёкий лес и следы реки. view — видимая область, horizon — где начинается земля.
static func draw_backdrop(c: CanvasItem, view: Rect2, t: float, par: float, tint: Color, horizon: float) -> void:
	c.draw_rect(Rect2(view.position.x, view.position.y - 60.0, view.size.x, horizon - view.position.y + 140.0), Color(0.06, 0.06, 0.09) * tint)
	var sky: ImageTexture = sky_tex()
	var scroll: float = fmod(t * 2.0, 512.0)
	var sx: float = -scroll - 512.0
	var sy: float = horizon - 189.0
	while sx < view.end.x:
		if sx + 512.0 > view.position.x:
			c.draw_texture_rect(sky, Rect2(sx, sy, 512.0, 192.0), false, tint)
		sx += 512.0
	var mt: ImageTexture = mountains_tex()
	var mx: float = view.position.x + view.size.x * 0.5 - 280.0 + par
	var my: float = horizon - 55.0
	c.draw_texture(mt, Vector2(mx, my), tint)
	# следы реки между гор
	var river := PackedVector2Array([
		Vector2(mx + 268.0, my + 22.0), Vector2(mx + 262.0, my + 34.0),
		Vector2(mx + 272.0, my + 42.0), Vector2(mx + 266.0, my + 52.0), Vector2(mx + 276.0, my + 60.0),
	])
	c.draw_polyline(river, Color(0.60, 0.72, 0.86, 0.55) * tint, 2.0)
	# далёкий лес на горизонте
	var tr: ImageTexture = tree(5)
	var x: float = view.position.x - 14.0
	var i: int = 0
	while x < view.end.x + 14.0:
		var dy: float = float((i * 37) % 7) - 3.0
		c.draw_texture(tr, Vector2(x, horizon - 2.0 + dy - 34.0), Color(0.40, 0.30, 0.34) * tint)
		x += 9.0
		i += 1
	for k in 5:
		c.draw_rect(Rect2(view.position.x, horizon - 16.0 + k * 3.0, view.size.x, 3.0), Color(0.5, 0.5, 0.56, 0.05))
