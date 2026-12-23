class_name Rooms
extends RefCounted
## Данные комнат: стены, выходы, предметы, персонажи, декор. Координаты в пикселях, комната 320x180.
## Скрипт не зависит от остальных (flags передаются параметром) — безопасно добавлять новые локации.
##
## Карта: glade <-> river <-> grove <-> dark1 <-> dark2 <-> dark3 <-> lake <-> canyon <-> fog.
##
## Описание предмета (things):
##   kind  — тип (рисуется в world.gd), rect — зона столкновения и взаимодействия,
##   solid — непроходимый, inter — можно ли нажать Z, text — реплики по нажатию,
##   npc   — id персонажа (для kind == "npc").
##
## Поля комнаты: pal (земля), trees (набор деревьев), dark (насколько темнеет при проклятии, 0..1),
## track (музыка в обычном состоянии), fog (густота тумана), exits, barrier, water, trigger.

static func room_name(id: String) -> String:
	match id:
		"glade":
			return "Поляна пробуждения"
		"river":
			return "Бурная река"
		"grove":
			return "Сердце леса"
		"dark1":
			return "Тёмная тропа"
		"dark2":
			return "Заброшенный лагерь"
		"dark3":
			return "Перекрёсток теней"
		"lake":
			return "Ледяное озеро"
		"canyon":
			return "Каменное ущелье"
		"fog":
			return "Туманная опушка"
		"mount1":
			return "Подножие горы"
		"mount2":
			return "Каменные уступы"
		"mount3":
			return "Тропа ветров"
		"summit":
			return "Вершина Памяти"
		"crystal_lake":
			return "Кристальное озеро"
		"crystal_forest":
			return "Хрустальный лес"
		"village":
			return "Деревня без имён"
		"well":
			return "Зеркальный колодец"
	return id


static func _thing(kind: String, rect: Rect2, solid: bool = true, inter: bool = true, text: Array = [], npc: String = "") -> Dictionary:
	return {"kind": kind, "rect": rect, "solid": solid, "inter": inter, "text": text, "npc": npc}


static func _npc(id: String, rect: Rect2) -> Dictionary:
	return _thing("npc", rect, true, true, [], id)


static func _exit(rect: Rect2, to: String, spawn: Vector2) -> Dictionary:
	return {"rect": rect, "to": to, "spawn": spawn}


static func build(id: String, flags: Dictionary) -> Dictionary:
	var r: Dictionary = {
		"name": room_name(id),
		"seed": 1,
		"left_wall": false,
		"pal": "forest",
		"trees": "red",
		"dark": 0.0,
		"track": "forest",
		"fog": 0.0,
		"solids": [],
		"inner": [],
		"things": [],
		"exits": [],
		"path": Rect2(0, 86, 320, 30),
	}
	var boss: String = str(flags.get("boss1", ""))
	var hane_met: bool = bool(flags.get("hane_met", false))
	var particle: String = str(flags.get("particle", ""))
	var spirit: String = str(flags.get("spirit", ""))
	var golem: String = str(flags.get("golem", ""))
	var walls: Array = [Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30)]
	match id:
		"glade":
			r["seed"] = 11
			r["dark"] = 0.1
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
			r["exits"] = [_exit(Rect2(318, 50, 30, 100), "river", Vector2(22, 100))]
		"river":
			r["seed"] = 22
			r["dark"] = 0.15
			r["solids"] = [
				Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30),
				Rect2(134, 44, 52, 32), Rect2(134, 106, 52, 44),
			]
			r["inner"] = [Vector2(60, 68), Vector2(214, 132), Vector2(276, 66), Vector2(92, 138)]
			r["water"] = Rect2(134, 44, 52, 106)
			r["bridge"] = Rect2(130, 76, 60, 30)
			var th: Array = [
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
			if not bool(flags.get("owl_with", false)):
				th.append(_npc("owl", Rect2(244, 80, 12, 12)))
			if not flags.get("pile", false):
				th.append(_thing("pile", Rect2(70, 124, 14, 8), false, true))
			r["things"] = th
			r["exits"] = [
				_exit(Rect2(-30, 50, 32, 100), "glade", Vector2(296, 100)),
				_exit(Rect2(318, 50, 30, 100), "grove", Vector2(22, 100)),
			]
		"grove":
			r["seed"] = 33
			r["dark"] = 0.25
			r["solids"] = walls.duplicate()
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
			var ex: Array = [_exit(Rect2(-30, 50, 32, 100), "river", Vector2(296, 100))]
			if boss == "":
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				ex.append(_exit(Rect2(318, 50, 30, 100), "dark1", Vector2(22, 100)))
			r["exits"] = ex
		"dark1":
			r["seed"] = 44
			r["dark"] = 0.45
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(80, 66), Vector2(160, 136), Vector2(270, 62), Vector2(40, 138)]
			r["things"] = [
				_npc("moss", Rect2(232, 68, 12, 12)),
				_thing("sign", Rect2(112, 100, 8, 10), true, true, [
					"* Табличка, исцарапанная когтями: «Лагерь — дальше. Не шуми».",
				]),
				_thing("thorns", Rect2(40, 62, 16, 10), true, false),
				_thing("thorns", Rect2(200, 126, 16, 10), true, false),
				_thing("rock", Rect2(120, 56, 14, 9), true, false),
				_thing("mushroom", Rect2(60, 118, 6, 6), false, false),
				_thing("mushroom", Rect2(270, 120, 6, 6), false, false),
			]
			r["exits"] = [
				_exit(Rect2(-30, 50, 32, 100), "grove", Vector2(296, 100)),
				_exit(Rect2(318, 50, 30, 100), "dark2", Vector2(22, 100)),
			]
		"dark2":
			r["seed"] = 55
			r["dark"] = 0.7
			r["track"] = "camp"
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(40, 68), Vector2(300, 66), Vector2(180, 140)]
			r["things"] = [
				_thing("campfire", Rect2(158, 98, 16, 12)),
				_thing("tent", Rect2(60, 52, 32, 24), true, false),
				_thing("tent", Rect2(212, 48, 36, 26), true, false),
				_npc("archer", Rect2(118, 66, 12, 12)),
				_npc("mushroom_lady", Rect2(256, 64, 14, 14)),
				_thing("crate", Rect2(80, 122, 14, 10), true, false),
				_thing("crate", Rect2(94, 126, 12, 9), true, false),
				_thing("lantern", Rect2(190, 120, 6, 12), true, true, [
					"* Фонарь на шесте. В нём тлеет красный уголёк — единственный тёплый огонёк на весь лагерь.",
				]),
				_thing("mushroom", Rect2(30, 100, 6, 6), false, false),
				_thing("thorns", Rect2(250, 124, 16, 10), true, false),
			]
			r["exits"] = [
				_exit(Rect2(-30, 50, 32, 100), "dark1", Vector2(296, 100)),
				_exit(Rect2(318, 50, 30, 100), "dark3", Vector2(22, 100)),
			]
		"dark3":
			r["seed"] = 66
			r["dark"] = 1.0
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(70, 64), Vector2(250, 62), Vector2(120, 140), Vector2(270, 138)]
			var d3: Array = [
				_thing("sign", Rect2(60, 100, 8, 10), true, true, [
					"* «Перекрёсток. Налево — назад. Направо — вперёд.»",
					"* Ниже кто-то дописал красным: «Прямо — не ходи».",
				]),
				_thing("thorns", Rect2(30, 120, 16, 10), true, false),
				_thing("thorns", Rect2(150, 54, 16, 10), true, false),
				_thing("mushroom", Rect2(200, 124, 6, 6), false, false),
			]
			var ex3: Array = [_exit(Rect2(-30, 50, 32, 100), "dark2", Vector2(296, 100))]
			if particle == "":
				if hane_met:
					d3.append(_thing("particle", Rect2(206, 78, 24, 26)))
				else:
					r["trigger"] = {"id": "hane", "rect": Rect2(140, 50, 20, 100)}
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				r["name"] = "Перекрёсток"
				ex3.append(_exit(Rect2(318, 50, 30, 100), "lake", Vector2(22, 100)))
			r["things"] = d3
			r["exits"] = ex3
		"lake":
			r["seed"] = 77
			r["pal"] = "ice"
			r["trees"] = "pine"
			r["track"] = "camp"
			r["solids"] = [Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30), Rect2(0, 44, 320, 38)]
			r["inner"] = [Vector2(60, 140), Vector2(200, 138), Vector2(280, 134)]
			r["water"] = Rect2(0, 44, 320, 38)
			r["lake"] = true
			var lk: Array = [
				_npc("fisher", Rect2(56, 90, 12, 12)),
				_thing("sign", Rect2(130, 100, 8, 10), true, true, [
					"* «Лёд тонкий. Зато озеро помнит каждого, кто по нему ходил».",
				]),
				_thing("lantern", Rect2(250, 98, 6, 12), true, true, [
					"* Фонарь у кромки льда. Его отражение в воде дрожит, будто кто-то машет рукой.",
				]),
				_thing("rock", Rect2(20, 124, 14, 9), true, false),
				_thing("rock", Rect2(160, 124, 14, 9), true, false),
				_thing("mushroom", Rect2(100, 120, 6, 6), false, false),
			]
			if spirit == "":
				lk.append(_thing("spirit", Rect2(196, 62, 30, 22)))
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["barrier_kind"] = "ice"
				r["solids"].append(Rect2(292, 44, 28, 106))
			r["things"] = lk
			var ex4: Array = [_exit(Rect2(-30, 50, 32, 100), "dark3", Vector2(296, 100))]
			if spirit != "":
				ex4.append(_exit(Rect2(318, 50, 30, 100), "canyon", Vector2(22, 100)))
			r["exits"] = ex4
		"canyon":
			r["seed"] = 88
			r["pal"] = "stone"
			r["trees"] = "dead"
			r["track"] = "camp"
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(40, 66), Vector2(150, 62), Vector2(110, 140), Vector2(280, 138)]
			var cn: Array = [
				_npc("gnome", Rect2(66, 66, 14, 12)),
				_thing("boulder", Rect2(20, 118, 32, 20), true, false),
				_thing("boulder", Rect2(170, 120, 32, 20), true, false),
				_thing("rock", Rect2(120, 56, 14, 9), true, false),
				_thing("rock", Rect2(250, 124, 14, 9), true, false),
				_thing("sign", Rect2(120, 100, 8, 10), true, true, [
					"* Выбито на камне: «Страж. Не злить. Угощать».",
				]),
			]
			if golem == "":
				cn.append(_thing("golem", Rect2(220, 66, 42, 36)))
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["barrier_kind"] = "rocks"
				r["solids"].append(Rect2(292, 44, 28, 106))
			r["things"] = cn
			var ex5: Array = [_exit(Rect2(-30, 50, 32, 100), "lake", Vector2(296, 100))]
			if golem != "":
				ex5.append(_exit(Rect2(318, 50, 30, 100), "fog", Vector2(22, 100)))
			r["exits"] = ex5
		"fog":
			r["seed"] = 99
			r["track"] = "fog"
			r["fog"] = 1.0
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(70, 64), Vector2(220, 62), Vector2(140, 140)]
			var fg: Array = [
				_thing("mushroom", Rect2(50, 120, 6, 6), false, false),
				_thing("mushroom", Rect2(180, 122, 6, 6), false, false),
				_thing("rock", Rect2(250, 58, 14, 9), true, false),
			]
			var owl_with: bool = bool(flags.get("owl_with", false))
			var fex: Array = [_exit(Rect2(-30, 50, 32, 100), "canyon", Vector2(296, 100))]
			if owl_with:
				fex.append(_exit(Rect2(318, 50, 30, 100), "mount1", Vector2(22, 100)))
			else:
				fg.append(_npc("owl_fog", Rect2(96, 64, 12, 12)))
				r["trigger"] = {"id": "fog_owl", "rect": Rect2(238, 50, 14, 100)}
			r["things"] = fg
			r["exits"] = fex
		"mount1":
			r["seed"] = 101
			r["pal"] = "snow"
			r["trees"] = "pine"
			r["track"] = "mountain"
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(50, 66), Vector2(150, 140), Vector2(280, 64), Vector2(30, 140)]
			var m1: Array = [
				_npc("goat", Rect2(72, 66, 14, 14)),
				_thing("sign", Rect2(120, 100, 8, 10), true, true, [
					"* «Гора Памяти. Тропа на вершину — три привала».",
					"* Ниже кто-то приписал: «Иней не любит шума».",
				]),
				_thing("boulder", Rect2(20, 120, 32, 20), true, false),
				_thing("rock", Rect2(180, 56, 14, 9), true, false),
			]
			var mex1: Array = [_exit(Rect2(-30, 50, 32, 100), "fog", Vector2(296, 100))]
			if str(flags.get("frost", "")) == "":
				m1.append(_thing("frost", Rect2(212, 76, 40, 28)))
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["barrier_kind"] = "ice"
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				mex1.append(_exit(Rect2(318, 50, 30, 100), "mount2", Vector2(22, 100)))
			r["things"] = m1
			r["exits"] = mex1
		"mount2":
			r["seed"] = 102
			r["pal"] = "stone"
			r["trees"] = "dead"
			r["track"] = "mountain"
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(40, 66), Vector2(150, 62), Vector2(110, 140), Vector2(270, 138)]
			var m2: Array = [
				_npc("marmot", Rect2(60, 66, 12, 12)),
				_thing("boulder", Rect2(20, 118, 32, 20), true, false),
				_thing("boulder", Rect2(170, 120, 32, 20), true, false),
				_thing("sign", Rect2(120, 100, 8, 10), true, true, ["* Выбито на камне: «Шёпотом. Тут всё слышно».", "* Эхо тихо повторяет: «...слышно... слышно...»"]),
			]
			var mex2: Array = [_exit(Rect2(-30, 50, 32, 100), "mount1", Vector2(296, 100))]
			if str(flags.get("echo", "")) == "":
				m2.append(_thing("echo", Rect2(216, 64, 34, 36)))
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["barrier_kind"] = "rocks"
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				mex2.append(_exit(Rect2(318, 50, 30, 100), "mount3", Vector2(22, 100)))
			r["things"] = m2
			r["exits"] = mex2
		"mount3":
			r["seed"] = 103
			r["pal"] = "snow"
			r["trees"] = "pine"
			r["track"] = "mountain"
			r["wind"] = 1.0
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(60, 66), Vector2(200, 140), Vector2(30, 140)]
			var m3: Array = [
				_thing("rock", Rect2(100, 56, 14, 9), true, false),
				_thing("rock", Rect2(250, 124, 14, 9), true, false),
				_thing("sign", Rect2(110, 100, 8, 10), true, true, ["* «Тропа ветров. Не снимай шапку. Не отпускай друга».", "* Табличка дрожит от порывов."]),
			]
			var mex3: Array = [_exit(Rect2(-30, 50, 32, 100), "mount2", Vector2(296, 100))]
			if str(flags.get("eagle", "")) == "":
				m3.append(_thing("eagle", Rect2(214, 66, 36, 26)))
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["barrier_kind"] = "ice"
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				mex3.append(_exit(Rect2(318, 50, 30, 100), "summit", Vector2(22, 100)))
			r["things"] = m3
			r["exits"] = mex3
		"summit":
			r["seed"] = 104
			r["pal"] = "snow"
			r["trees"] = "pine"
			r["track"] = "mountain"
			r["wind"] = 0.6
			r["cliff"] = true
			r["solids"] = [Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30), Rect2(276, 44, 44, 106)]
			r["inner"] = [Vector2(50, 66), Vector2(60, 140)]
			r["things"] = [
				_thing("sign", Rect2(200, 100, 8, 10), true, true, ["* «Вершина Памяти. Отсюда видно всё, что ты когда-либо прошла».", "* А внизу, за краем, — хрустальное озеро среди деревьев."]),
				_thing("rock", Rect2(150, 56, 14, 9), true, false),
			]
			var sex: Array = []
			if not bool(flags.get("fall", false)):
				sex.append(_exit(Rect2(-30, 50, 32, 100), "mount3", Vector2(296, 100)))
				r["trigger"] = {"id": "summit", "rect": Rect2(120, 50, 14, 100)}
			r["exits"] = sex
		"crystal_lake":
			r["seed"] = 105
			r["pal"] = "crystal"
			r["trees"] = "cryst"
			r["track"] = "crystal"
			r["tod"] = true
			r["solids"] = [Rect2(0, 0, 320, 44), Rect2(0, 150, 320, 30), Rect2(0, 44, 320, 38), Rect2(0, 0, 14, 180)]
			r["left_wall"] = true
			r["inner"] = [Vector2(60, 140), Vector2(220, 138)]
			r["water"] = Rect2(0, 44, 320, 38)
			r["lake"] = true
			r["crystal"] = true
			var cl: Array = [
				_thing("spirit_npc", Rect2(118, 62, 26, 22)),
				_thing("campfire", Rect2(170, 100, 16, 12)),
				_npc("frog", Rect2(256, 90, 14, 14)),
				_thing("crystal", Rect2(36, 116, 16, 22), true, false, [], "0"),
				_thing("crystal", Rect2(90, 124, 22, 30), true, false, [], "1"),
				_thing("crystal", Rect2(210, 122, 30, 40), true, false, [], "2"),
				_thing("sign", Rect2(80, 98, 8, 10), true, true, ["* «Кристальное озеро. Вода здесь помнит каждого, кто в неё падал»."]),
			]
			var clex: Array = []
			if not bool(flags.get("fall", false)):
				r["arrival"] = "lake"
			if not bool(flags.get("slept", false)):
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["barrier_kind"] = "ice"
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				clex.append(_exit(Rect2(318, 50, 30, 100), "crystal_forest", Vector2(22, 100)))
			r["things"] = cl
			r["exits"] = clex
		"crystal_forest":
			r["seed"] = 106
			r["pal"] = "crystal"
			r["trees"] = "cryst"
			r["track"] = "crystal"
			r["tod"] = true
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(60, 66), Vector2(150, 140), Vector2(270, 64), Vector2(30, 140)]
			var cf: Array = [
				_npc("firefly", Rect2(96, 66, 12, 12)),
				_thing("crystal", Rect2(30, 120, 22, 30), true, false, [], "1"),
				_thing("crystal", Rect2(130, 56, 16, 22), true, false, [], "0"),
				_thing("crystal", Rect2(180, 124, 30, 40), true, false, [], "2"),
				_thing("sign", Rect2(130, 100, 8, 10), true, true, ["* «Кристаллы не трогать. Они поют, пока их не трогают»."]),
			]
			var cfex: Array = [_exit(Rect2(-30, 50, 32, 100), "crystal_lake", Vector2(296, 100))]
			if str(flags.get("moth", "")) == "":
				cf.append(_thing("moth", Rect2(214, 64, 40, 34)))
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["barrier_kind"] = "ice"
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				cfex.append(_exit(Rect2(318, 50, 30, 100), "village", Vector2(22, 100)))
			r["things"] = cf
			r["exits"] = cfex
		"village":
			r["seed"] = 107
			r["pal"] = "dirt"
			r["trees"] = "pine"
			r["track"] = "village"
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(30, 140), Vector2(280, 140)]
			var vl: Array = [
				_thing("hut", Rect2(24, 56, 44, 20), true, false, [], "0"),
				_thing("hut", Rect2(110, 52, 44, 20), true, false, [], "1"),
				_thing("hut", Rect2(190, 54, 44, 20), true, false, [], "0"),
				_npc("raven", Rect2(160, 96, 14, 14)),
				_npc("seamstress", Rect2(50, 96, 14, 14)),
				_npc("baker", Rect2(86, 124, 14, 14)),
				_npc("doll", Rect2(200, 124, 12, 12)),
				_thing("sign", Rect2(130, 100, 8, 10), true, true, ["* На столбе объявление, но имя внизу стёрто.", "* Все объявления в деревне без подписи."]),
			]
			var vex: Array = [_exit(Rect2(-30, 50, 32, 100), "crystal_forest", Vector2(296, 100))]
			if str(flags.get("puppet", "")) == "":
				vl.append(_thing("puppet", Rect2(238, 78, 30, 40)))
				r["barrier"] = Rect2(292, 44, 28, 106)
				r["solids"].append(Rect2(292, 44, 28, 106))
			else:
				vex.append(_exit(Rect2(318, 50, 30, 100), "well", Vector2(22, 100)))
			r["things"] = vl
			r["exits"] = vex
		"well":
			r["seed"] = 108
			r["pal"] = "stone"
			r["trees"] = "dead"
			r["track"] = "tension"
			r["solids"] = walls.duplicate()
			r["inner"] = [Vector2(50, 66), Vector2(270, 66), Vector2(60, 140), Vector2(260, 140)]
			var wl: Array = [
				_thing("well", Rect2(140, 70, 36, 26), true, true, ["* Колодец. В воде отражаешься не ты, а кто-то, кто смотрит чуть иначе."]),
			]
			if str(flags.get("mirror", "")) == "":
				wl.append(_thing("mirror", Rect2(190, 76, 22, 34)))
				if not bool(flags.get("well_seen", false)):
					r["trigger"] = {"id": "well", "rect": Rect2(90, 50, 14, 100)}
			r["things"] = wl
			r["exits"] = [_exit(Rect2(-30, 50, 32, 100), "village", Vector2(296, 100))]
	return r
