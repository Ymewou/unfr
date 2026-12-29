class_name Art
extends RefCounted
## Графика: большие текстуры и спрайты запечены в ArtData (PNG/JPG в base64), мелочи рисуются кодом.
## Никакой тяжёлой генерации при запуске — игра стартует мгновенно.

static var _cache: Dictionary = {}

# Палитра крон: от тёмного к светлому багровому
const RAMP := [
	Color(0.10, 0.02, 0.05), Color(0.22, 0.04, 0.09), Color(0.36, 0.06, 0.13),
	Color(0.52, 0.09, 0.18), Color(0.68, 0.13, 0.23), Color(0.82, 0.20, 0.29),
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


## Загружает запечённую текстуру из ArtData (с запасным вариантом, если данных нет).
static func _baked(key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.new()
	var ok: bool = false
	if ArtData.DATA.has(key):
		var bytes: PackedByteArray = Marshalls.base64_to_raw(str(ArtData.DATA[key]))
		if key.begins_with("jpg_"):
			ok = img.load_jpg_from_buffer(bytes) == OK
		else:
			ok = img.load_png_from_buffer(bytes) == OK
	if not ok:
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.2, 0.05, 0.1, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func tex(key: String) -> ImageTexture:
	return _baked(key)


## Героиня: dir — "down" / "up" / "side" (лицом вправо), step — кадр ходьбы 0..3.
static func hero(dir: String, step: int) -> ImageTexture:
	return _baked("hero_%s_%d" % [dir, posmod(step, 4)])


## Спрайты персонажей: moss, archer, mushroom_lady, fisher, gnome, owl, hane.
static func sprite(name: String) -> ImageTexture:
	return _baked("spr_" + name)


static func owl() -> ImageTexture:
	return sprite("owl")


static func soul() -> ImageTexture:
	if _cache.has("soul"):
		return _cache["soul"]
	var tex: ImageTexture = _make(SOUL, {"X": Color("2fe070")})
	_cache["soul"] = tex
	return tex


## Половинки сердца для анимации смерти. side: 0 — левая, 1 — правая; tint — цвет.
static func heart_half(side: int, tint: Color) -> ImageTexture:
	var key: String = "hh_%d_%s" % [side, tint.to_html()]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = [".XX...XX.", "XXXX.XXXX", "XXXXXXXXX", "XXXXXXXXX", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."]
	var split: Array = [4, 3, 4, 3, 4, 3, 4, 4]
	var img := Image.create(9, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		var row: String = rows[y]
		for x in 9:
			if row[x] != "X":
				continue
			var left: bool = x <= int(split[y])
			if (side == 0) == left:
				var c: Color = tint
				if y <= 1 and x <= 2:
					c = tint.lightened(0.35)
				img.set_pixel(x, y, c)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Бордовое сердце целиком (для смерти).
static func heart_full(tint: Color) -> ImageTexture:
	var key: String = "hf_%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]
	var rows: Array = [".XX...XX.", "XXXX.XXXX", "XXXXXXXXX", "XXXXXXXXX", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."]
	rows[1] = "XXXXXXXXX"
	rows[0] = ".XX...XX."
	var tex: ImageTexture = _make(rows, {"X": tint})
	_cache[key] = tex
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


static func vignette() -> ImageTexture:
	return _baked("vignette")


static func sky_tex() -> ImageTexture:
	return _baked("sky")


static func mountains_tex() -> ImageTexture:
	return _baked("mountains")


## Земля по палитре комнаты: forest, dark, stone, ice.
static func ground_for(pal: String) -> ImageTexture:
	match pal:
		"snow":
			return _baked("ground_snow")
		"crystal":
			return _baked("ground_crystal")
		"dirt":
			return _baked("ground_dirt")
		"dark":
			return _baked("ground_dark")
		"stone":
			return _baked("ground_stone")
		"ice":
			return _baked("ground_ice")
	return _baked("ground")


static func ground() -> ImageTexture:
	return ground_for("forest")


static func path_tile() -> ImageTexture:
	return _baked("path")


## Деревья: набор "red" (обычные), "pine" (ледяные ёлки), "dead" (сухие); варианты 0..5.
static func tree_set(set_name: String, v: int) -> ImageTexture:
	var prefix: String = "tree"
	if set_name == "cryst":
		prefix = "cryst"
	elif set_name == "pine":
		prefix = "pine"
	elif set_name == "dead":
		prefix = "dead"
	return _baked("%s%d" % [prefix, posmod(v, 6)])


static func tree(v: int) -> ImageTexture:
	return tree_set("red", v)


static func rock(v: int) -> ImageTexture:
	return _baked("rock%d" % posmod(v, 3))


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


static func draw_star(c: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, -s * 1.6), p + Vector2(s * 0.45, -s * 0.45), p + Vector2(s * 1.6, 0),
		p + Vector2(s * 0.45, s * 0.45), p + Vector2(0, s * 1.6), p + Vector2(-s * 0.45, s * 0.45),
		p + Vector2(-s * 1.6, 0), p + Vector2(-s * 0.45, -s * 0.45)]), col)


static func _blk(c: CanvasItem, r: Rect2, base: Color, f: float) -> void:
	var cc := Color(base.r * f, base.g * f, base.b * f, 1.0)
	c.draw_rect(r, cc)
	c.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color(minf(cc.r + 0.14, 1.0), minf(cc.g + 0.14, 1.0), minf(cc.b + 0.16, 1.0)))
	c.draw_rect(Rect2(r.position.x, r.end.y - 2.0, r.size.x, 2.0), Color(cc.r * 0.55, cc.g * 0.55, cc.b * 0.6))
	c.draw_rect(Rect2(r.end.x - 2.0, r.position.y + 2.0, 2.0, r.size.y - 4.0), Color(cc.r * 0.7, cc.g * 0.7, cc.b * 0.75))


## Каменный страж (блоками). cx, base — центр и низ; s — масштаб; calm — спокойный; f — вспышка.
static func draw_golem(c: CanvasItem, cx: float, base: float, t: float, calm: bool, f: float, s: float) -> void:
	var bob: float = roundf(sin(t * 1.2)) * s
	var stone := Color(0.40, 0.41, 0.50)
	_blk(c, Rect2(cx - 18.0 * s, base - 26.0 * s, 14.0 * s, 26.0 * s), stone, f)
	_blk(c, Rect2(cx + 4.0 * s, base - 26.0 * s, 14.0 * s, 26.0 * s), stone, f)
	_blk(c, Rect2(cx - 22.0 * s, base - 54.0 * s + bob, 44.0 * s, 30.0 * s), stone, f)
	_blk(c, Rect2(cx - 38.0 * s, base - 52.0 * s + bob, 14.0 * s, 32.0 * s), stone, f)
	_blk(c, Rect2(cx + 24.0 * s, base - 52.0 * s + bob, 14.0 * s, 32.0 * s), stone, f)
	_blk(c, Rect2(cx - 11.0 * s, base - 72.0 * s + bob, 22.0 * s, 19.0 * s), Color(0.46, 0.47, 0.56), f)
	var moss := Color(0.25, 0.4, 0.28)
	c.draw_rect(Rect2(cx - 20.0 * s, base - 50.0 * s + bob, 12.0 * s, 4.0 * s), moss)
	c.draw_rect(Rect2(cx + 10.0 * s, base - 54.0 * s + bob, 10.0 * s, 3.0 * s), moss)
	c.draw_rect(Rect2(cx - 36.0 * s, base - 30.0 * s + bob, 8.0 * s, 3.0 * s), moss)
	c.draw_rect(Rect2(cx + 6.0 * s, base - 40.0 * s + bob, maxf(1.0, s), 12.0 * s), Color(0.12, 0.12, 0.17))
	c.draw_rect(Rect2(cx - 4.0 * s, base - 70.0 * s + bob, maxf(1.0, s), 8.0 * s), Color(0.12, 0.12, 0.17))
	var glow: float = 0.75 + 0.25 * sin(t * 4.0)
	var ec := Color(1.0, 0.72, 0.28, glow)
	if calm:
		ec = Color(1.0, 0.86, 0.55, 0.9)
	var eh: float = (2.0 if calm else 4.0) * s
	c.draw_rect(Rect2(cx - 7.0 * s, base - 64.0 * s + bob, 5.0 * s, eh), ec)
	c.draw_rect(Rect2(cx + 2.0 * s, base - 64.0 * s + bob, 5.0 * s, eh), ec)


## Дух реки (волнистая фигура из воды).
static func draw_spirit(c: CanvasItem, cx: float, cy: float, t: float, calm: bool, f: float, s: float) -> void:
	var pts := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 28:
		var a: float = float(i) / 28.0 * TAU
		var rr: float = 1.0 + 0.07 * sin(a * 5.0 + t * 2.5)
		pts.append(Vector2(cx + cos(a) * 22.0 * rr * s, cy + sin(a) * 28.0 * rr * s))
		inner.append(Vector2(cx + cos(a) * 14.0 * rr * s, cy - 3.0 * s + sin(a) * 18.0 * rr * s))
	c.draw_circle(Vector2(cx, cy), 36.0 * s, Color(0.5, 0.75, 1.0, 0.06))
	c.draw_colored_polygon(pts, Color(0.30 * f, 0.52 * f, 0.78 * f, 0.88))
	c.draw_colored_polygon(inner, Color(0.55 * f, 0.78 * f, 0.95 * f, 0.75))
	for i in 5:
		var wy: float = cy + (24.0 + float(i) * 5.0) * s
		var wx: float = sin(t * 2.0 + float(i)) * 3.0 * s
		c.draw_rect(Rect2(cx - (24.0 - float(i) * 3.0) * s + wx, wy, (48.0 - float(i) * 6.0) * s, 3.0 * s), Color(0.45 * f, 0.7 * f, 0.92 * f, 0.7 - float(i) * 0.1))
	var eye := Color(0.05, 0.1, 0.2)
	if calm:
		c.draw_rect(Rect2(cx - 10.0 * s, cy - 4.0 * s, 6.0 * s, maxf(1.0, s)), eye)
		c.draw_rect(Rect2(cx + 4.0 * s, cy - 4.0 * s, 6.0 * s, maxf(1.0, s)), eye)
		c.draw_rect(Rect2(cx - 4.0 * s, cy + 6.0 * s, 8.0 * s, maxf(1.0, s)), eye)
	else:
		c.draw_rect(Rect2(cx - 10.0 * s, cy - 8.0 * s, 5.0 * s, 8.0 * s), eye)
		c.draw_rect(Rect2(cx + 5.0 * s, cy - 8.0 * s, 5.0 * s, 8.0 * s), eye)
		c.draw_rect(Rect2(cx - 9.0 * s, cy - 6.0 * s, 2.0 * s, 3.0 * s), Color(0.8, 0.95, 1.0))
		c.draw_rect(Rect2(cx + 6.0 * s, cy - 6.0 * s, 2.0 * s, 3.0 * s), Color(0.8, 0.95, 1.0))
		c.draw_rect(Rect2(cx - 3.0 * s, cy + 6.0 * s, 6.0 * s, 3.0 * s), eye)
	for i in 3:
		var a2: float = t * 1.5 + float(i) * TAU / 3.0
		c.draw_circle(Vector2(cx + cos(a2) * 34.0 * s, cy + sin(a2) * 10.0 * s - 6.0 * s), 2.0 * s, Color(0.8, 0.93, 1.0, 0.85))


## Тренировочный манекен (обучение): деревянный столб с мишенью.
static func draw_dummy(c: CanvasItem, cx: float, base: float, t: float, f: float) -> void:
	var sway: float = roundf(sin(t * 1.4))
	var wood := Color(0.55 * f, 0.38 * f, 0.24 * f)
	var wl := Color(0.72 * f, 0.52 * f, 0.34 * f)
	var wd := Color(0.32 * f, 0.2 * f, 0.13 * f)
	c.draw_rect(Rect2(cx - 4.0, base - 52.0, 8.0, 52.0), wood)
	c.draw_rect(Rect2(cx - 4.0, base - 52.0, 2.0, 52.0), wl)
	c.draw_rect(Rect2(cx + 2.0, base - 52.0, 2.0, 52.0), wd)
	c.draw_rect(Rect2(cx - 24.0 + sway, base - 42.0, 48.0, 6.0), wood)
	c.draw_rect(Rect2(cx - 24.0 + sway, base - 42.0, 48.0, 2.0), wl)
	c.draw_rect(Rect2(cx - 10.0, base - 28.0, 20.0, 4.0), wd)
	c.draw_circle(Vector2(cx, base - 36.0), 11.0, Color(0.95 * f, 0.9 * f, 0.8 * f))
	c.draw_circle(Vector2(cx, base - 36.0), 8.0, Color(0.85 * f, 0.15 * f, 0.22 * f))
	c.draw_circle(Vector2(cx, base - 36.0), 5.0, Color(0.95 * f, 0.9 * f, 0.8 * f))
	c.draw_circle(Vector2(cx, base - 36.0), 2.5, Color(0.85 * f, 0.15 * f, 0.22 * f))
	c.draw_circle(Vector2(cx, base - 58.0), 7.0, Color(0.85 * f, 0.72 * f, 0.4 * f))
	c.draw_rect(Rect2(cx - 3.0, base - 60.0, 2.0, 2.0), Color(0.1, 0.05, 0.05))
	c.draw_rect(Rect2(cx + 1.0, base - 60.0, 2.0, 2.0), Color(0.1, 0.05, 0.05))
	c.draw_rect(Rect2(cx - 14.0, base - 3.0, 28.0, 3.0), wd)
