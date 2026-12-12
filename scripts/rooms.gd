class_name Rooms
extends RefCounted
## Данные комнат: стены, выходы, предметы. Координаты в пикселях, комната 320x180.
## Чтобы добавить новую локацию — добавь ветку в match и выход из соседней комнаты.

static func build(id: String) -> Dictionary:
	var r: Dictionary = {
		"name": id,
		"seed": 1,
		"left_wall": false,
		"solids": [],
		"inner": [],
		"things": [],
		"exits": [],
		"path": Rect2(0, 86, 320, 30),
	}
	var boss: String = str(Game.flags.get("boss1", ""))
	match id:
		"glade":
			r["name"] = "Поляна пробуждения"
			r["seed"] = 11
			r["left_wall"] = true
			r["solids"] = [Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30), Rect2(0, 0, 14, 180)]
			r["inner"] = [Vector2(110, 70), Vector2(240, 132), Vector2(52, 134), Vector2(250, 66)]
			r["things"] = [
				{"kind": "campfire", "rect": Rect2(150, 96, 16, 12), "solid": true},
				{"kind": "stump", "rect": Rect2(74, 60, 14, 12), "solid": true},
			]
			r["exits"] = [{"rect": Rect2(318, 50, 30, 100), "to": "river", "spawn": Vector2(22, 100)}]
		"river":
			r["name"] = "Бурная река"
			r["seed"] = 22
			r["solids"] = [
				Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30),
				Rect2(134, 44, 52, 32), Rect2(134, 106, 52, 44),
			]
			r["inner"] = [Vector2(60, 68), Vector2(214, 130), Vector2(276, 66), Vector2(92, 136)]
			r["water"] = Rect2(134, 44, 52, 106)
			r["bridge"] = Rect2(130, 76, 60, 30)
			var th: Array = [{"kind": "owl", "rect": Rect2(244, 80, 12, 12), "solid": true}]
			if not Game.flags.get("pile", false):
				th.append({"kind": "pile", "rect": Rect2(70, 120, 14, 8), "solid": false})
			r["things"] = th
			r["exits"] = [
				{"rect": Rect2(-30, 50, 32, 100), "to": "glade", "spawn": Vector2(296, 100)},
				{"rect": Rect2(318, 50, 30, 100), "to": "grove", "spawn": Vector2(22, 100)},
			]
		"grove":
			r["name"] = "Сердце леса"
			r["seed"] = 33
			r["solids"] = [Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30)]
			r["inner"] = [Vector2(70, 66), Vector2(120, 136), Vector2(180, 62)]
			var gt: Array = []
			if boss == "killed":
				gt.append({"kind": "stump_big", "rect": Rect2(232, 96, 26, 14), "solid": true})
			else:
				gt.append({"kind": "boss", "rect": Rect2(228, 84, 34, 26), "solid": true})
			r["things"] = gt
			var ex: Array = [{"rect": Rect2(-30, 50, 32, 100), "to": "river", "spawn": Vector2(296, 100)}]
			if boss == "":
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				ex.append({"rect": Rect2(318, 50, 30, 100), "to": "end"})
			r["exits"] = ex
	return r
