class_name Art
extends RefCounted
## Процедурная пиксель-графика v0.2: спрайты, деревья, земля, небо, горы.
## Всё генерируется кодом, поэтому внешние картинки не нужны. Любой спрайт можно заменить на PNG.

static var _cache: Dictionary = {}

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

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
			var a: float = clampf((d - 0.5) * 0.8, 0.0, 0.75)
			img.set_pixel(x, y, Color(0, 0, 0, a))
	_vig = ImageTexture.create_from_image(img)
	return _vig


# ---------------------------------------------------------------- деревья
## Варианты 0..2 — высокие, 3..5 — низкие (для переднего плана).
static func tree(v: int) -> ImageTexture:
	var key: String = "tree_%d" % v
	if _cache.has(key):
		return _cache[key]
	var dims: Array = [[30, 46, 5], [34, 52, 6], [38, 58, 6], [26, 38, 4], [28, 40, 5], [24, 34, 4]]
	var d: Array = dims[v % 6]
	var tex: ImageTexture = _gen_tree(int(d[0]), int(d[1]), int(d[2]), 100 + v, 5)
	_cache[key] = tex
	return tex


static func _gen_tree(w: int, h: int, tiers: int, seed_v: int, trunk_h: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx: float = w * 0.5
	var ix: int = int(cx)
	for y in range(h - trunk_h, h):
		for x in range(ix - 2, ix + 2):
			if x >= 0 and x < w:
				var tc: Color = Color(0.20, 0.08, 0.10) if x < ix else Color(0.11, 0.04, 0.06)
				img.set_pixel(x, y, tc)
	var body_h: float = float(h - trunk_h + 3)
	var tier_h: float = body_h / float(tiers) * 1.85
	for i in tiers:
		var f0: float = float(i) / float(tiers)
		var yb: float = body_h - f0 * body_h * 0.80
		var y_top: int = int(yb - tier_h)
		var half_w: float = (cx - 1.0) * (1.0 - f0 * 0.78)
		for y in range(maxi(0, y_top), mini(h, int(yb) + 1)):
			var p: float = float(y - y_top) / tier_h
			var hw: float = half_w * p + rng.randf_range(-0.8, 0.8) * p
			var xl: int = int(cx - hw)
			var xr: int = int(cx + hw)
			for x in range(xl, xr + 1):
				if x < 0 or x >= w:
					continue
				if (x <= xl + 1 or x >= xr - 1) and rng.randf() < 0.28:
					continue
				var nx: float = (float(x) - cx) / maxf(hw, 1.0)
				var light: float = 0.60 - nx * 0.30 + (1.0 - p) * 0.12 + float(i) * 0.02
				if p > 0.88:
					light -= 0.25
				light += rng.randf_range(-0.10, 0.10)
				var idx: int = clampi(int(light * 6.0), 0, 5)
				img.set_pixel(x, y, RAMP[idx])
	return ImageTexture.create_from_image(img)


static func boss_tex(kind: String) -> ImageTexture:
	var key: String = "boss_" + kind
	if _cache.has(key):
		return _cache[key]
	var tex: ImageTexture
	if kind == "world":
		tex = _gen_tree(56, 64, 5, 777, 9)
	else:
		tex = _gen_tree(72, 70, 6, 778, 10)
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
				Vector2(ex - 4.5, ey - 4.0 - float(side) * 1.0), Vector2(ex + 4.5, ey - 4.0 + float(side) * 1.0),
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


# ---------------------------------------------------------------- земля, трава, тропа
static func ground() -> ImageTexture:
	if _cache.has("ground"):
		return _cache["ground"]
	var n := FastNoiseLite.new()
	n.seed = 21
	n.frequency = 0.07
	var src: Image = n.get_seamless_image(64, 64)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var c0 := Color(0.075, 0.060, 0.090)
	var c1 := Color(0.105, 0.085, 0.120)
	var c2 := Color(0.140, 0.112, 0.150)
	for y in 64:
		for x in 64:
			var v: float = src.get_pixel(x, y).r
			var th: float = (float(BAYER[(y % 4) * 4 + (x % 4)]) + 0.5) / 16.0 * 0.12
			var col: Color = c1
			if v + th < 0.40:
				col = c0
			elif v + th > 0.62:
				col = c2
			var r: float = rng.randf()
			if r < 0.014:
				col = Color(0.40, 0.07, 0.13)
			elif r < 0.022:
				col = Color(0.24, 0.23, 0.29)
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["ground"] = tex
	return tex


static func path_tile() -> ImageTexture:
	if _cache.has("path"):
		return _cache["path"]
	var w: int = 48
	var h: int = 32
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var seeds: Array = []
	var cols: Array = []
	for i in 11:
		seeds.append(Vector2(rng.randf_range(0.0, w), rng.randf_range(0.0, h)))
		var g: float = rng.randf_range(0.17, 0.25)
		cols.append(Color(g, g * 0.93, g * 1.12))
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var d1: float = 999.0
			var d2: float = 999.0
			var best: int = 0
			for i in seeds.size():
				var sp: Vector2 = seeds[i]
				var dx: float = absf(float(x) - sp.x)
				dx = minf(dx, w - dx)
				var dy: float = absf(float(y) - sp.y)
				dy = minf(dy, h - dy)
				var d: float = sqrt(dx * dx + dy * dy)
				if d < d1:
					d2 = d1
					d1 = d
					best = i
				elif d < d2:
					d2 = d
			var col: Color
			if d2 - d1 < 1.7:
				col = Color(0.07, 0.055, 0.08)
			else:
				var base: Color = cols[best]
				var sp2: Vector2 = seeds[best]
				var lit: float = (sp2.x - float(x)) * 0.004 + (sp2.y - float(y)) * 0.004
				col = Color(base.r + lit, base.g + lit, base.b + lit)
			img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["path"] = tex
	return tex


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


# ---------------------------------------------------------------- небо и горы
static func sky_tex() -> ImageTexture:
	if _cache.has("sky"):
		return _cache["sky"]
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.014
	n.fractal_octaves = 4
	var src: Image = n.get_seamless_image(256, 96)
	var img := Image.create(256, 96, false, Image.FORMAT_RGBA8)
	var top := Color(0.07, 0.07, 0.10)
	var hor := Color(0.30, 0.30, 0.36)
	var cloud := Color(0.46, 0.46, 0.52)
	for y in 96:
		var gy: float = float(y) / 95.0
		var base: Color = top.lerp(hor, gy * gy)
		for x in 256:
			var v: float = src.get_pixel(x, y).r
			var amt: float = clampf((v - 0.46) * 2.4, 0.0, 1.0)
			var th: float = (float(BAYER[(y % 4) * 4 + (x % 4)]) + 0.5) / 16.0
			var lvl: float = floorf(amt * 4.0 + th) / 4.0
			img.set_pixel(x, y, base.lerp(cloud, lvl * 0.85))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["sky"] = tex
	return tex


static func mountains_tex() -> ImageTexture:
	if _cache.has("mount"):
		return _cache["mount"]
	var w: int = 560
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var n1 := FastNoiseLite.new()
	n1.seed = 3
	n1.frequency = 0.010
	n1.fractal_octaves = 4
	var nt := FastNoiseLite.new()
	nt.seed = 5
	nt.frequency = 0.11
	var fog := Color(0.30, 0.30, 0.36)
	var layers: Array = [
		{"off": 0.0, "base": 20.0, "amp": 38.0, "col": Color(0.40, 0.42, 0.51), "fogk": 0.45},
		{"off": 300.0, "base": 10.0, "amp": 30.0, "col": Color(0.24, 0.25, 0.33), "fogk": 0.25},
	]
	for L in layers:
		var off: float = float(L["off"])
		var lc: Color = L["col"]
		for x in w:
			var r: float = 1.0 - absf(n1.get_noise_1d(float(x) + off))
			r = pow(clampf(r, 0.0, 1.0), 2.2)
			var top: int = int(float(h) - (float(L["base"]) + float(L["amp"]) * r))
			var slope: float = n1.get_noise_1d(float(x) + 2.0 + off) - n1.get_noise_1d(float(x) - 2.0 + off)
			for y in range(maxi(0, top), h):
				var depth: float = float(y - top)
				var tn: float = nt.get_noise_2d(float(x), float(y) + off)
				var shade: float = 1.0 - slope * 9.0 + tn * 0.35
				var col: Color = Color(lc.r * shade, lc.g * shade, lc.b * shade)
				var snow_line: float = 4.0 + 12.0 * r + tn * 5.0
				if depth < snow_line and r > 0.45:
					var s: float = clampf(0.78 - slope * 8.0 + tn * 0.2, 0.45, 0.95)
					col = Color(s, s * 1.01, s * 1.08)
				var fg: float = clampf((float(y) - float(h) * 0.55) / (float(h) * 0.45), 0.0, 1.0) * float(L["fogk"]) * 1.4
				col = col.lerp(fog, clampf(fg, 0.0, 0.9))
				col = Color(floorf(col.r * 10.0 + 0.5) / 10.0, floorf(col.g * 10.0 + 0.5) / 10.0, floorf(col.b * 10.0 + 0.5) / 10.0)
				img.set_pixel(x, y, col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["mount"] = tex
	return tex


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
