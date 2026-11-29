extends RefCounted

# 全深圳地铁线路与站点注册表（数据来自 assets/data/shenzhen_metro.json，涵盖全部 17 条运营线路）。
# 站台大屏、入口灯箱、站台门盖板、列车外部涂装色带、车厢 LED、公交电子站牌、信息卡与路人描述
# 均统一从此处读取当前线路、站名、方向及标准线路色。

const DATA_PATH := "res://assets/data/shenzhen_metro.json"
const CHOICE := "3号线·华新"

static var _loaded := false
static var _lines: Array = []
static var _by_num: Dictionary = {}
static var _by_line_name: Dictionary = {}
static var _all_choices: Array = []
static var _active_num := "3"
static var _active_idx := 7
static var active_choice := CHOICE

static func _ensure_loaded() -> void:
	if _loaded: return
	_loaded = true
	var raw := FileAccess.get_file_as_string(DATA_PATH)
	var parsed: Variant = JSON.parse_string(raw) if raw != "" else null
	if parsed is Dictionary and parsed.has("lines"):
		_lines = parsed.lines
	for entry in _lines:
		var num := str(entry.number)
		_by_num[num] = entry
		_by_line_name[str(entry.line)] = entry
		var stations: Array = entry.stations
		for st in stations:
			_all_choices.append("%s·%s" % [str(entry.line), str(st.zh)])
	_apply_choice_string(CHOICE)

static func _apply_choice_string(choice: String) -> bool:
	var parts := choice.split("·")
	if parts.size() != 2: return false
	var line_zh := parts[0]
	var st_zh := parts[1]
	if not _by_line_name.has(line_zh): return false
	var entry: Dictionary = _by_line_name[line_zh]
	var stations: Array = entry.stations
	for i in range(stations.size()):
		if str(stations[i].zh) == st_zh:
			_active_num = str(entry.number)
			_active_idx = i
			active_choice = "%s·%s" % [str(entry.line), st_zh]
			return true
	return false

static func choices() -> Array:
	_ensure_loaded()
	return _all_choices

static func has_choice(choice: String) -> bool:
	_ensure_loaded()
	return _all_choices.has(choice)

static func line_numbers() -> Array[String]:
	_ensure_loaded()
	var res: Array[String] = []
	for entry in _lines:
		res.append(str(entry.number))
	return res

static func line_info(num: String) -> Dictionary:
	_ensure_loaded()
	return _by_num.get(num, _by_num.get("3", {}))

static func stations_for(num: String) -> Array:
	var info := line_info(num)
	return info.get("stations", [])

static func total_station_count() -> int:
	_ensure_loaded()
	return _all_choices.size()

static func active_number() -> String:
	_ensure_loaded()
	return _active_num

static func active_station_index() -> int:
	_ensure_loaded()
	return _active_idx

static func select_line(num: String) -> void:
	_ensure_loaded()
	if not _by_num.has(num): return
	var entry: Dictionary = _by_num[num]
	var stations: Array = entry.stations
	var def_st := str(entry.get("default_station", ""))
	var idx := 0
	for i in range(stations.size()):
		if str(stations[i].zh) == def_st:
			idx = i
			break
	set_line_station(num, idx)

static func set_line_station(num: String, station_idx: int) -> void:
	_ensure_loaded()
	if not _by_num.has(num): return
	var entry: Dictionary = _by_num[num]
	var stations: Array = entry.stations
	if stations.is_empty(): return
	_active_num = num
	_active_idx = clampi(station_idx, 0, stations.size() - 1)
	active_choice = "%s·%s" % [str(entry.line), str(stations[_active_idx].zh)]

static func get_choice() -> String:
	_ensure_loaded()
	return active_choice

static func set_choice(choice: String) -> void:
	_ensure_loaded()
	_apply_choice_string(choice)

static func current() -> Dictionary:
	_ensure_loaded()
	var entry: Dictionary = _by_num.get(_active_num, _lines[0] if not _lines.is_empty() else {})
	var stations: Array = entry.get("stations", [])
	var idx := clampi(_active_idx, 0, maxi(0, stations.size() - 1))
	var cur_st: Dictionary = stations[idx] if not stations.is_empty() else {"zh": "华新", "en": "Huaxin"}
	var forward := idx < stations.size() - 1
	var toward_zh: String = str(stations[stations.size() - 1].zh) if forward else str(stations[0].zh)
	var next_idx := mini(idx + 1, stations.size() - 1) if forward else maxi(idx - 1, 0)
	var next_zh: String = str(stations[next_idx].zh) if not stations.is_empty() else toward_zh
	var sample_places: Array = []
	if stations.size() > 1:
		var step_n := maxi(1, stations.size() / 6)
		for k in range(0, stations.size(), step_n):
			if k != idx and sample_places.size() < 6:
				sample_places.append(str(stations[k].zh))
		if not sample_places.has(toward_zh):
			if sample_places.size() >= 6: sample_places[-1] = toward_zh
			else: sample_places.append(toward_zh)
	return {
		"number": str(entry.get("number", "3")),
		"line": str(entry.get("line", "3号线")),
		"line_en": str(entry.get("line_en", "Line 3")),
		"colour": str(entry.get("colour", "00a2e2")),
		"station": str(cur_st.zh),
		"station_en": str(cur_st.en),
		"toward": toward_zh,
		"next": next_zh,
		"places": sample_places,
	}

static func number() -> String: return str(current().number)
static func line() -> String: return str(current().line)
static func line_en() -> String: return str(current().line_en)
static func colour() -> Color: return Color(str(current().colour))
static func station() -> String: return str(current().station)
static func station_en() -> String: return str(current().station_en)
static func toward() -> String: return str(current().toward)
static func next_stop() -> String: return str(current().next)
static func places() -> Array: return current().places
static func ring_key() -> String: return "line" + number() + "_" + str(current().colour)

static func localize(text: String) -> String:
	_ensure_loaded()
	if active_choice == "3号线·华新": return text
	return text.replace("3 号线", line()).replace("3号线", line()).replace("华新站", station() + "站").replace("在华新下车", "在%s下车" % station()).replace("到华新", "到" + station()).replace("坪地六联", toward())
