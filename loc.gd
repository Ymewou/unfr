class_name Loc
extends RefCounted
## Перевод. Строки в коде русские; если выбран английский, берётся перевод из LocData.

static func t(s: String) -> String:
	if str(Game.settings.get("lang", "en")) == "en":
		return str(LocData.EN.get(s, s))
	return s
