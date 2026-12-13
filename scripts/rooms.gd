class_name Rooms
extends RefCounted
## Данные комнат: стены, выходы, предметы, декор. Координаты в пикселях, комната 320x180.
## Скрипт не зависит от остальных (flags передаются параметром) — безопасно добавлять новые локации.
##
## Описание предмета (things):
##   kind  — тип (рисуется в world.gd), rect — зона столкновения и взаимодействия,
##   solid — непроходимый, inter — можно ли нажать Z (по умолчанию true), text — реплики по нажатию.

static func room_name(id: String) -> String:
	match id:
		"glade":
			return "Поляна пробуждения"
		"river":
			return "Бурная река"
		"grove":
			return "Сердце леса"
	return id


static func _thing(kind: String, rect: Rect2, solid: bool = true, inter: bool = true, text: Array = []) -> Dictionary:
	return {"kind": kind, "rect": rect, "solid": solid, "inter": inter, "text": text}


static func build(id: String, flags: Dictionary) -> Dictionary:
	var r: Dictionary = {
		"name": room_name(id),
		"seed": 1,
		"left_wall": false,
		"solids": [],
		"inner": [],
		"things": [],
		"exits": [],
		"path": Rect2(0, 86, 320, 30),
	}
	var boss: String = str(flags.get("boss1", ""))
	match id:
		"glade":
			r["seed"] = 11
			r["left_wall"] = true
			r["solids"] = [Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30), Rect2(0, 0, 14, 180)]
			r["inner"] = [Vector2(110, 70), Vector2(240, 136), Vector2(52, 134), Vector2(252, 64)]
			r["things"] = [
				_thing("campfire", Rect2(150, 96, 16, 12)),
				_thing("stump", Rect2(74, 60, 14, 12), true, true, [
					"* На пне вырезано: «Не пей из реки. Не верь деревьям.»",
					"* Кто-то дописал ниже: «Особенно большим.»",
				]),
				_thing("sign", Rect2(236, 100, 8, 10), true, true, [
					"* Деревянная табличка со стрелкой на восток: «К реке».",
					"* Ниже нацарапано: «Не оглядывайся».",
				]),
				_thing("rock", Rect2(206, 56, 14, 9), true, false),
				_thing("log", Rect2(120, 128, 28, 8), true, false),
				_thing("mushroom", Rect2(92, 122, 6, 6), false, false),
				_thing("mushroom", Rect2(262, 112, 6, 6), false, false),
				_thing("mushroom", Rect2(34, 94, 6, 6), false, false),
			]
			r["exits"] = [{"rect": Rect2(318, 50, 30, 100), "to": "river", "spawn": Vector2(22, 100)}]
		"river":
			r["seed"] = 22
			r["solids"] = [
				Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30),
				Rect2(134, 44, 52, 32), Rect2(134, 106, 52, 44),
			]
			r["inner"] = [Vector2(60, 68), Vector2(214, 132), Vector2(276, 66), Vector2(92, 138)]
			r["water"] = Rect2(134, 44, 52, 106)
			r["bridge"] = Rect2(130, 76, 60, 30)
			var th: Array = [
				_thing("owl", Rect2(244, 80, 12, 12)),
				_thing("lantern", Rect2(122, 64, 6, 12), true, true, [
					"* Фонарь на столбе. Пламя внутри не греет, но светит ровно и тихо.",
				]),
				_thing("lantern", Rect2(194, 108, 6, 12), true, true, [
					"* Ещё один фонарь. Его свет дрожит на воде, как будто там кто-то дышит.",
				]),
				_thing("sign", Rect2(100, 98, 8, 10), true, true, [
					"* «Мост. За ним роща Багрянника.»",
					"* Приписка мелом: «Он добрее, чем выглядит».",
				]),
				_thing("rock", Rect2(30, 120, 14, 9), true, false),
				_thing("rock", Rect2(216, 56, 14, 9), true, false),
				_thing("mushroom", Rect2(64, 112, 6, 6), false, false),
				_thing("mushroom", Rect2(286, 126, 6, 6), false, false),
			]
			if not flags.get("pile", false):
				th.append(_thing("pile", Rect2(70, 124, 14, 8), false, true))
			r["things"] = th
			r["exits"] = [
				{"rect": Rect2(-30, 50, 32, 100), "to": "glade", "spawn": Vector2(296, 100)},
				{"rect": Rect2(318, 50, 30, 100), "to": "grove", "spawn": Vector2(22, 100)},
			]
		"grove":
			r["seed"] = 33
			r["solids"] = [Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30)]
			r["inner"] = [Vector2(70, 66), Vector2(120, 138), Vector2(180, 62)]
			var gt: Array = []
			if boss == "killed":
				gt.append(_thing("stump_big", Rect2(232, 96, 26, 14)))
			else:
				gt.append(_thing("boss", Rect2(228, 84, 34, 26)))
			gt.append(_thing("sign", Rect2(60, 102, 8, 10), true, true, [
				"* «Роща. Здесь пахнет смолой и дождём.»",
				"* Табличка треснула пополам, но кто-то аккуратно склеил её.",
			]))
			gt.append(_thing("lantern", Rect2(196, 62, 6, 12), true, true, [
				"* Фонарь. Внутри плавает бледный огонёк. Он тянется к тебе.",
			]))
			gt.append(_thing("thorns", Rect2(30, 120, 16, 10), true, false))
			gt.append(_thing("thorns", Rect2(150, 126, 16, 10), true, false))
			gt.append(_thing("mushroom", Rect2(90, 120, 6, 6), false, false))
			gt.append(_thing("mushroom", Rect2(150, 70, 6, 6), false, false))
			r["things"] = gt
			var ex: Array = [{"rect": Rect2(-30, 50, 32, 100), "to": "river", "spawn": Vector2(296, 100)}]
			if boss == "":
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				ex.append({"rect": Rect2(318, 50, 30, 100), "to": "end"})
			r["exits"] = ex
	return r
