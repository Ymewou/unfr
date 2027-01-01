extends Node
## Проверка запуска. Если какой-то скрипт не загрузился (не обновлён, повреждён или потерян),
## на экране появится понятная причина вместо чёрного экрана.

const SCRIPTS := [
	"art_data.gd", "art.gd", "ui_kit.gd", "rooms.gd", "npcs.gd", "story.gd", "loc_data.gd", "loc.gd", "backup.gd", "bosses.gd", "dialog.gd",
	"touch_controls.gd", "heart_break.gd", "slot_picker.gd", "tutorial.gd", "title.gd", "world.gd", "battle.gd", "game.gd",
	"sfx_data.gd", "music_data.gd",
]


func _ready() -> void:
	var bad: Array = []
	for f in SCRIPTS:
		var p: String = "res://scripts/%s" % f
		if not ResourceLoader.exists(p):
			bad.append("%s — missing from the project" % f)
			continue
		var s = load(p)
		if s == null:
			bad.append("%s — failed to load" % f)
		elif s is GDScript and not (s as GDScript).can_instantiate():
			bad.append("%s — code error (file not updated?)" % f)
	for f2 in DATA_FILES:
		if not ResourceLoader.exists("res://scripts/%s" % f2):
			bad.append("%s — missing from the project" % f2)
	if bad.is_empty() and get_node_or_null("/root/Game") == null:
		bad.append("Game — autoload did not start")
	if bad.is_empty():
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.0, 0.02)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var lb := Label.new()
	lb.set_anchors_preset(Control.PRESET_FULL_RECT)
	lb.offset_left = 24.0
	lb.offset_top = 24.0
	lb.offset_right = -24.0
	lb.add_theme_font_size_override("font_size", 28)
	lb.add_theme_color_override("font_color", Color(1.0, 0.7, 0.72))
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.text = "unfr: startup error\n\nProblem files:\n" + "\n".join(PackedStringArray(bad)) + "\n\nUpload ALL files from scripts/ (versions must match) and rebuild the APK."
	layer.add_child(lb)
