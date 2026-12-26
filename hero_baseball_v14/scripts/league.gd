extends RefCounted

const SAVE_PATH := "user://season.json"
const DATA_PATH := "res://data/teams.json"
const GAMES := 144

const HERO_PORTRAIT_BY_TEAM := {
	0: "yeopo",
	1: "zeus",
	2: "ra",
	3: "nobunaga",
	4: "einstein",
	5: "gwanggaeto",
	6: "wanggeon",
	7: "isunsin",
	8: "hangu",
	9: "genghis",
}

const DEFAULT_MANAGERS := [
	{"name": "제갈량", "from_player": false, "trait": "지략 전술형", "bonus_bat": 2, "bonus_pit": 2, "retired_year": 0},
	{"name": "아테나", "from_player": false, "trait": "밸런스 운영형", "bonus_bat": 1, "bonus_pit": 2, "retired_year": 0},
	{"name": "토트", "from_player": false, "trait": "철벽 마운드형", "bonus_bat": 0, "bonus_pit": 3, "retired_year": 0},
	{"name": "도쿠가와 이에야스", "from_player": false, "trait": "인내 수비형", "bonus_bat": 1, "bonus_pit": 2, "retired_year": 0},
	{"name": "아인슈타인", "from_player": false, "trait": "데이터 과학형", "bonus_bat": 3, "bonus_pit": 1, "retired_year": 0},
	{"name": "을지문덕", "from_player": false, "trait": "기동력 전술형", "bonus_bat": 2, "bonus_pit": 1, "retired_year": 0},
	{"name": "강감찬", "from_player": false, "trait": "철벽 마운드형", "bonus_bat": 1, "bonus_pit": 3, "retired_year": 0},
	{"name": "이순신", "from_player": false, "trait": "필승 결단형", "bonus_bat": 2, "bonus_pit": 2, "retired_year": 0},
	{"name": "한신", "from_player": false, "trait": "강타자 육성형", "bonus_bat": 3, "bonus_pit": 0, "retired_year": 0},
	{"name": "수부타이", "from_player": false, "trait": "기동력 전술형", "bonus_bat": 2, "bonus_pit": 1, "retired_year": 0},
]

static var selected_team := -1

var teams: Array = []
var my_team := 0
var season_no := 1
var day := 0
var records: Array = []
var stats: Dictionary = {}
var ages: Dictionary = {}
var managers: Array = []
var retired_log: Array = []
var tired: Dictionary = {}
var last_game: Dictionary = {}
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	teams = data["teams"]


func new_season(team_index: int) -> void:
	my_team = team_index
	season_no = 1
	day = 0
	records = []
	stats = {}
	ages = {}
	managers = []
	retired_log = []
	tired = {}
	last_game = {}
	for i in teams.size():
		records.append({"w": 0, "l": 0, "t": 0, "rs": 0, "ra": 0})
		managers.append(DEFAULT_MANAGERS[i].duplicate(true))
		for p in teams[i]["players"]:
			var pname: String = p["name"]
			stats[pname] = {"pa": 0, "ab": 0, "h": 0, "hr": 0, "rbi": 0, "bb": 0, "so": 0,
				"g": 0, "w": 0, "l": 0, "sv": 0, "outs": 0, "r": 0, "k": 0}
			ages[pname] = rng.randi_range(24, 34)


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"my_team": my_team,
		"season_no": season_no,
		"day": day,
		"records": records,
		"stats": stats,
		"ages": ages,
		"managers": managers,
		"retired_log": retired_log,
		"tired": tired,
		"last_game": last_game,
	}))


func load_game() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data == null:
		return false
	new_season(int(data["my_team"]))
	season_no = int(data.get("season_no", 1))
	day = int(data.get("day", 0))
	records = data.get("records", records)
	for key in data.get("stats", {}):
		stats[key] = data["stats"][key]
	for key in data.get("ages", {}):
		ages[key] = int(data["ages"][key])
	if data.has("managers") and data["managers"].size() == teams.size():
		managers = data["managers"]
	retired_log = data.get("retired_log", [])
	tired = data.get("tired", {})
	last_game = data.get("last_game", {})
	return true


func team_label(index: int) -> String:
	return "%s %s" % [teams[index]["city"], teams[index]["nickname"]]


func portrait_for_team(team_index: int) -> Texture2D:
	var key: String = HERO_PORTRAIT_BY_TEAM.get(team_index, "yeopo")
	var path := "res://assets/heroes/%s.png" % key
	if ResourceLoader.exists(path):
		return load(path)
	return null


func pairings(d: int) -> Array:
	var order := [0]
	var rest := [1, 2, 3, 4, 5, 6, 7, 8, 9]
	var r := d % 9
	order.append_array(rest.slice(r) + rest.slice(0, r))
	var games := []
	for i in 5:
		var a: int = order[i]
		var b: int = order[9 - i]
		games.append([a, b] if int(d / 9.0) % 2 == 0 else [b, a])
	return games


func standings() -> Array:
	var order := range(teams.size())
	order.sort_custom(func(a, b):
		var wa := float(records[a]["w"])
		var la := float(records[a]["l"])
		var wb := float(records[b]["w"])
		var lb := float(records[b]["l"])
		var pa: float = wa / maxf(1.0, wa + la)
		var pb: float = wb / maxf(1.0, wb + lb)
		return pa > pb
	)
	return order


func _team_power(index: int) -> Dictionary:
	var bat_sum := 0.0
	var pit_sum := 0.0
	var b_cnt := 0
	var p_cnt := 0
	for p in teams[index]["players"]:
		if p["position"] == "투수":
			pit_sum += float(p.get("velocity", 70)) * 0.5 + float(p.get("control", 70)) * 0.5
			p_cnt += 1
		else:
			bat_sum += float(p.get("contact", 70)) * 0.55 + float(p.get("power", 70)) * 0.45
			b_cnt += 1
	var mgr: Dictionary = managers[index] if index < managers.size() else {}
	return {
		"bat": (bat_sum / max(1, b_cnt)) + float(mgr.get("bonus_bat", 0)),
		"pit": (pit_sum / max(1, p_cnt)) + float(mgr.get("bonus_pit", 0)),
	}


func _sim_half_inning(off_idx: int, def_idx: int, inning: int, is_top: bool) -> Dictionary:
	var off_pw := _team_power(off_idx)
	var def_pw := _team_power(def_idx)
	var diff: float = (float(off_pw["bat"]) - float(def_pw["pit"])) * 0.012
	var runs := 0
	var hits := 0
	var hrs := 0
	var outs := 0
	var runners := 0
	var events: Array[String] = []
	var half_txt := "초" if is_top else "말"
	var off_name := team_label(off_idx)

	while outs < 3:
		var roll: float = rng.randf() - diff
		if roll < 0.045:
			var sc := runners + 1
			runs += sc
			hits += 1
			hrs += 1
			runners = 0
			events.append("[%d회%s] %s 솔로/적시 홈런! (+%d점)" % [inning, half_txt, off_name, sc])
		elif roll < 0.24:
			hits += 1
			if runners >= 2:
				runs += 1
				runners = 2
				events.append("[%d회%s] %s 적시 안타! (+1점)" % [inning, half_txt, off_name])
			else:
				runners += 1
		elif roll < 0.31:
			if runners >= 3:
				runs += 1
			else:
				runners += 1
		else:
			outs += 1

	if events.is_empty():
		events.append("[%d회%s] %s 무득점 (안타 %d)" % [inning, half_txt, off_name, hits])
	return {"runs": runs, "hits": hits, "hrs": hrs, "events": events}


func play_days(count: int) -> void:
	for _i in count:
		if day >= GAMES:
			break
		for pair in pairings(day):
			_play_quick_game(pair[0], pair[1])
		day += 1
	save_game()


func _play_quick_game(away_idx: int, home_idx: int) -> void:
	var away_runs := 0
	var home_runs := 0
	for inn in range(1, 10):
		away_runs += int(_sim_half_inning(away_idx, home_idx, inn, true)["runs"])
		if inn == 9 and home_runs > away_runs:
			break
		home_runs += int(_sim_half_inning(home_idx, away_idx, inn, false)["runs"])
	var extra := 10
	while away_runs == home_runs and extra <= 12:
		away_runs += int(_sim_half_inning(away_idx, home_idx, extra, true)["runs"])
		home_runs += int(_sim_half_inning(home_idx, away_idx, extra, false)["runs"])
		extra += 1
	_record_result(away_idx, home_idx, away_runs, home_runs)


func _record_result(away_idx: int, home_idx: int, away_runs: int, home_runs: int) -> void:
	records[away_idx]["rs"] = int(records[away_idx]["rs"]) + away_runs
	records[away_idx]["ra"] = int(records[away_idx]["ra"]) + home_runs
	records[home_idx]["rs"] = int(records[home_idx]["rs"]) + home_runs
	records[home_idx]["ra"] = int(records[home_idx]["ra"]) + away_runs
	if away_runs > home_runs:
		records[away_idx]["w"] = int(records[away_idx]["w"]) + 1
		records[home_idx]["l"] = int(records[home_idx]["l"]) + 1
	elif home_runs > away_runs:
		records[home_idx]["w"] = int(records[home_idx]["w"]) + 1
		records[away_idx]["l"] = int(records[away_idx]["l"]) + 1
	else:
		records[away_idx]["t"] = int(records[away_idx]["t"]) + 1
		records[home_idx]["t"] = int(records[home_idx]["t"]) + 1
	if away_idx == my_team or home_idx == my_team:
		last_game = {
			"away": team_label(away_idx),
			"home": team_label(home_idx),
			"away_runs": away_runs,
			"home_runs": home_runs,
		}


# ------------------------------------------------------------------
# Live 1~9 Inning Match API (used by scenes/game_match.tscn)
# ------------------------------------------------------------------
func start_live_match() -> Dictionary:
	var pair: Array = [my_team, (my_team + 1) % teams.size()]
	if day < GAMES:
		for g in pairings(day):
			if g[0] == my_team or g[1] == my_team:
				pair = g
				break
	var away_id: int = pair[0]
	var home_id: int = pair[1]
	return {
		"away": away_id,
		"home": home_id,
		"inning": 1,
		"is_top": true,
		"away_runs": 0,
		"home_runs": 0,
		"top_scores": [],
		"bot_scores": [],
		"logs": ["[경기 시작] %s (원정) vs %s (홈)" % [team_label(away_id), team_label(home_id)]],
		"finished": false,
		"saved": false,
	}


func step_live_match(state: Dictionary) -> void:
	if state.get("finished", false):
		return
	var away_id: int = int(state["away"])
	var home_id: int = int(state["home"])
	var inning: int = int(state["inning"])
	var is_top: bool = bool(state["is_top"])

	var res := _sim_half_inning(away_id if is_top else home_id, home_id if is_top else away_id, inning, is_top)
	var r := int(res["runs"])
	if is_top:
		state["away_runs"] = int(state["away_runs"]) + r
		state["top_scores"].append(r)
	else:
		state["home_runs"] = int(state["home_runs"]) + r
		state["bot_scores"].append(r)
	for ev in res["events"]:
		state["logs"].append(ev)

	# Check walk-off or end of 9th+
	if is_top:
		if inning >= 9 and int(state["home_runs"]) > int(state["away_runs"]):
			state["finished"] = true
		else:
			state["is_top"] = false
	else:
		if inning >= 9 and int(state["home_runs"]) != int(state["away_runs"]):
			state["finished"] = true
		elif inning >= 12:
			state["finished"] = true
		else:
			state["inning"] = inning + 1
			state["is_top"] = true

	if state["finished"] and not state.get("saved", false):
		state["saved"] = true
		state["logs"].append("[경기 종료] 최종 스코어 %d : %d" % [int(state["away_runs"]), int(state["home_runs"])])
		_record_result(away_id, home_id, int(state["away_runs"]), int(state["home_runs"]))
		if day < GAMES:
			for g in pairings(day):
				if g[0] != my_team and g[1] != my_team:
					_play_quick_game(g[0], g[1])
			day += 1
		save_game()


# ------------------------------------------------------------------
# Season Rollover + Player Retirement -> Manager Promotion
# ------------------------------------------------------------------
func advance_season() -> Array[String]:
	var news: Array[String] = []
	for t_idx in teams.size():
		var best_retiree: Dictionary = {}
		var best_score := -1.0
		for p in teams[t_idx]["players"]:
			var pname: String = p["name"]
			var age := int(ages.get(pname, 28)) + 1
			ages[pname] = age
			var limit := 37 if p["position"] == "투수" else 36
			if age >= limit and rng.randf() < 0.65:
				var score := 0.0
				if p["position"] == "투수":
					score = float(p.get("velocity", 70)) * 0.5 + float(p.get("control", 70)) * 0.5
				else:
					score = float(p.get("contact", 70)) * 0.55 + float(p.get("power", 70)) * 0.45
				news.append("%s %s 은퇴 (만 %d세)" % [team_label(t_idx), pname, age])
				if score > best_score:
					best_score = score
					best_retiree = p
				ages[pname] = 20  # 신인 세대교체
		if not best_retiree.is_empty():
			var m_name: String = best_retiree["name"]
			var is_pit: bool = best_retiree["position"] == "투수"
			var trait_str := "철벽 마운드형" if is_pit else "강타자 육성형"
			var b_bat := 1 if is_pit else 3
			var b_pit := 3 if is_pit else 1
			managers[t_idx] = {
				"name": m_name,
				"from_player": true,
				"trait": trait_str,
				"bonus_bat": b_bat,
				"bonus_pit": b_pit,
				"retired_year": season_no,
			}
			var msg := "[감독 취임] %s %s (선수 은퇴 → 감독 전향, %s)" % [team_label(t_idx), m_name, trait_str]
			retired_log.append(msg)
			news.append(msg)

	season_no += 1
	day = 0
	for i in records.size():
		records[i] = {"w": 0, "l": 0, "t": 0, "rs": 0, "ra": 0}
	save_game()
	return news


# ------------------------------------------------------------------
# v12: Pitch-by-pitch / BSO / 3-Out / Base Runners Live Match API
# ------------------------------------------------------------------
func _get_lineup(team_idx: int) -> Array:
	var lineup: Array = []
	for p in teams[team_idx]["players"]:
		if p["position"] != "투수" and p.get("role", "") == "주전":
			lineup.append(p)
	if lineup.is_empty():
		for p in teams[team_idx]["players"]:
			if p["position"] != "투수":
				lineup.append(p)
	return lineup


func _get_pitcher(team_idx: int) -> Dictionary:
	for p in teams[team_idx]["players"]:
		if p["position"] == "투수":
			return p
	return {"name": "에이스", "velocity": 75, "control": 75}


func start_live_match_v12() -> Dictionary:
	var pair: Array = [my_team, (my_team + 1) % teams.size()]
	if day < GAMES:
		for g in pairings(day):
			if g[0] == my_team or g[1] == my_team:
				pair = g
				break
	var away_id: int = int(pair[0])
	var home_id: int = int(pair[1])
	var st: Dictionary = {
		"away": away_id,
		"home": home_id,
		"inning": 1,
		"is_top": true,
		"away_runs": 0,
		"home_runs": 0,
		"away_hits": 0,
		"home_hits": 0,
		"top_scores": [0],
		"bot_scores": [],
		"outs": 0,
		"balls": 0,
		"strikes": 0,
		"bases": [false, false, false], # 1루, 2루, 3루
		"away_bat_idx": 0,
		"home_bat_idx": 0,
		"last_event": "경기 시작! 1회초 공격 준비",
		"last_pitch_desc": "",
		"logs": ["[경기 시작] %s (원정) vs %s (홈)" % [team_label(away_id), team_label(home_id)]],
		"finished": false,
		"saved": false,
	}
	return st


func _advance_runners_on_hit(state: Dictionary, bases_hit: int) -> int:
	var bases: Array = state["bases"]
	var scored: int = 0
	if bases_hit == 4: # 홈런
		scored = 1
		for b in bases:
			if b:
				scored += 1
		state["bases"] = [false, false, false]
		return scored
	var new_bases: Array = [false, false, false]
	for i in range(2, -1, -1):
		if bool(bases[i]):
			var nxt: int = i + bases_hit
			if nxt >= 3:
				scored += 1
			else:
				new_bases[nxt] = true
	if bases_hit <= 3:
		new_bases[bases_hit - 1] = true
	state["bases"] = new_bases
	return scored


func _advance_runners_on_walk(state: Dictionary) -> int:
	var bases: Array = state["bases"]
	var scored: int = 0
	if bool(bases[0]) and bool(bases[1]) and bool(bases[2]):
		scored = 1
	elif bool(bases[0]) and bool(bases[1]):
		bases[2] = true
	elif bool(bases[0]):
		bases[1] = true
	bases[0] = true
	state["bases"] = bases
	return scored


func _add_run_to_state(state: Dictionary, runs: int, is_hit: bool) -> void:
	var is_top: bool = bool(state["is_top"])
	var inn_idx: int = int(state["inning"]) - 1
	if is_top:
		var top_arr: Array = state["top_scores"]
		while top_arr.size() <= inn_idx:
			top_arr.append(0)
		top_arr[inn_idx] = int(top_arr[inn_idx]) + runs
		state["away_runs"] = int(state["away_runs"]) + runs
		if is_hit:
			state["away_hits"] = int(state["away_hits"]) + 1
	else:
		var bot_arr: Array = state["bot_scores"]
		while bot_arr.size() <= inn_idx:
			bot_arr.append(0)
		bot_arr[inn_idx] = int(bot_arr[inn_idx]) + runs
		state["home_runs"] = int(state["home_runs"]) + runs
		if is_hit:
			state["home_hits"] = int(state["home_hits"]) + 1


func _next_batter(state: Dictionary) -> void:
	state["balls"] = 0
	state["strikes"] = 0
	if bool(state["is_top"]):
		var lineup: Array = _get_lineup(int(state["away"]))
		state["away_bat_idx"] = (int(state["away_bat_idx"]) + 1) % max(1, lineup.size())
	else:
		var lineup: Array = _get_lineup(int(state["home"]))
		state["home_bat_idx"] = (int(state["home_bat_idx"]) + 1) % max(1, lineup.size())


func _check_half_inning_end(state: Dictionary) -> void:
	var inning: int = int(state["inning"])
	var is_top: bool = bool(state["is_top"])
	var away_runs: int = int(state["away_runs"])
	var home_runs: int = int(state["home_runs"])

	# 끝내기 체크 (9회말 이후 홈팀 역전 시 즉시 종료)
	if not is_top and inning >= 9 and home_runs > away_runs:
		state["finished"] = true
		_finalize_live_match(state)
		return

	if int(state["outs"]) < 3:
		return

	var half_txt: String = "초" if is_top else "말"
	state["logs"].append("— %d회%s 3아웃 공수교대 —" % [inning, half_txt])
	state["outs"] = 0
	state["balls"] = 0
	state["strikes"] = 0
	state["bases"] = [false, false, false]

	if is_top:
		if inning >= 9 and home_runs > away_runs:
			state["finished"] = true
			_finalize_live_match(state)
		else:
			state["is_top"] = false
			var bot_arr: Array = state["bot_scores"]
			while bot_arr.size() < inning:
				bot_arr.append(0)
	else:
		if inning >= 9 and home_runs != away_runs:
			state["finished"] = true
			_finalize_live_match(state)
		elif inning >= 12:
			state["finished"] = true
			_finalize_live_match(state)
		else:
			state["inning"] = inning + 1
			state["is_top"] = true
			var top_arr: Array = state["top_scores"]
			while top_arr.size() < int(state["inning"]):
				top_arr.append(0)


func _finalize_live_match(state: Dictionary) -> void:
	if bool(state.get("saved", false)):
		return
	state["saved"] = true
	var away_id: int = int(state["away"])
	var home_id: int = int(state["home"])
	var ar: int = int(state["away_runs"])
	var hr: int = int(state["home_runs"])
	state["last_event"] = "경기 종료! 최종 %d : %d" % [ar, hr]
	state["logs"].append("[경기 종료] 최종 스코어 %s %d : %d %s" % [team_label(away_id), ar, hr, team_label(home_id)])
	_record_result(away_id, home_id, ar, hr)
	if day < GAMES:
		for g in pairings(day):
			if int(g[0]) != my_team and int(g[1]) != my_team:
				_play_quick_game(int(g[0]), int(g[1]))
		day += 1
	save_game()


func current_matchup(state: Dictionary) -> Dictionary:
	var is_top: bool = bool(state["is_top"])
	var off_id: int = int(state["away"]) if is_top else int(state["home"])
	var def_id: int = int(state["home"]) if is_top else int(state["away"])
	var lineup: Array = _get_lineup(off_id)
	var b_idx: int = int(state["away_bat_idx"]) if is_top else int(state["home_bat_idx"])
	var batter: Dictionary = lineup[b_idx % max(1, lineup.size())]
	var pitcher: Dictionary = _get_pitcher(def_id)
	return {"off_id": off_id, "def_id": def_id, "batter": batter, "pitcher": pitcher}


func step_pitch(state: Dictionary, action: String = "normal") -> void:
	if bool(state.get("finished", false)):
		return
	var mu: Dictionary = current_matchup(state)
	var batter: Dictionary = mu["batter"]
	var pitcher: Dictionary = mu["pitcher"]
	var b_name: String = str(batter.get("name", "타자"))
	var p_name: String = str(pitcher.get("name", "투수"))
	var inning: int = int(state["inning"])
	var half_txt: String = "초" if bool(state["is_top"]) else "말"

	var contact: float = float(batter.get("contact", 70))
	var power: float = float(batter.get("power", 70))
	var vel: float = float(pitcher.get("velocity", 70))
	var ctrl: float = float(pitcher.get("control", 70))
	var mod: float = (contact - vel) * 0.002 + (power - ctrl) * 0.001

	# action: "normal"(일반), "swing"(강공), "take"(지켜보기)
	var roll: float = rng.randf()
	var msg: String = ""
	var short_ev: String = ""

	if action == "take":
		if roll < 0.03:
			var sc: int = _advance_runners_on_walk(state)
			_add_run_to_state(state, sc, false)
			short_ev = "사구(몸에 맞는 공)!"
			msg = "[%d회%s] %s, %s의 공에 맞았습니다! (사구 1루 출루%s)" % [inning, half_txt, b_name, p_name, (" +%d득점" % sc) if sc > 0 else ""]
			_next_batter(state)
		elif roll < 0.62:
			state["balls"] = int(state["balls"]) + 1
			short_ev = "볼!"
			msg = "[%d회%s] %s, 유인구를 잘 참아냅니다. (볼 %d-%d)" % [inning, half_txt, b_name, int(state["balls"]), int(state["strikes"])]
			if int(state["balls"]) >= 4:
				var sc: int = _advance_runners_on_walk(state)
				_add_run_to_state(state, sc, false)
				short_ev = "볼넷 출루!"
				msg = "[%d회%s] %s, 볼넷으로 1루 출루!%s" % [inning, half_txt, b_name, (" (+%d득점)" % sc) if sc > 0 else ""]
				_next_batter(state)
		else:
			state["strikes"] = int(state["strikes"]) + 1
			short_ev = "스트라이크!"
			msg = "[%d회%s] %s, 지켜봤으나 스트라이크! (%d-%d)" % [inning, half_txt, b_name, int(state["balls"]), int(state["strikes"])]
			if int(state["strikes"]) >= 3:
				state["outs"] = int(state["outs"]) + 1
				short_ev = "루킹 삼진!"
				msg = "[%d회%s] %s, 루킹 삼진 아웃! (%d아웃)" % [inning, half_txt, b_name, int(state["outs"])]
				_next_batter(state)
	else:
		var hit_boost: float = 0.04 if action == "swing" else 0.0
		var hr_boost: float = 0.025 if action == "swing" else 0.0
		var whiff_boost: float = 0.06 if action == "swing" else 0.0

		if roll < 0.02: # 사구 (몸에 맞는 공)
			var sc: int = _advance_runners_on_walk(state)
			_add_run_to_state(state, sc, false)
			short_ev = "사구!"
			msg = "[%d회%s] %s, 사구(몸에 맞는 공)로 1루 출루!%s" % [inning, half_txt, b_name, (" (+%d득점)" % sc) if sc > 0 else ""]
			_next_batter(state)
		elif roll < 0.25: # 볼
			state["balls"] = int(state["balls"]) + 1
			short_ev = "볼!"
			msg = "[%d회%s] 볼! %s의 공이 존을 벗어납니다. (B:%d S:%d)" % [inning, half_txt, p_name, int(state["balls"]), int(state["strikes"])]
			if int(state["balls"]) >= 4:
				var sc: int = _advance_runners_on_walk(state)
				_add_run_to_state(state, sc, false)
				short_ev = "볼넷!"
				msg = "[%d회%s] %s, 볼넷으로 걸어나갑니다!%s" % [inning, half_txt, b_name, (" (+%d득점)" % sc) if sc > 0 else ""]
				_next_batter(state)
		elif roll < 0.45 + whiff_boost: # 스트라이크 / 헛스윙
			state["strikes"] = int(state["strikes"]) + 1
			short_ev = "헛스윙 스트라이크!" if action == "swing" else "스트라이크!"
			msg = "[%d회%s] %s %s (B:%d S:%d)" % [inning, half_txt, b_name, short_ev, int(state["balls"]), int(state["strikes"])]
			if int(state["strikes"]) >= 3:
				state["outs"] = int(state["outs"]) + 1
				short_ev = "삼진 아웃!"
				msg = "[%d회%s] %s, 삼진 아웃! (%d아웃)" % [inning, half_txt, b_name, int(state["outs"])]
				_next_batter(state)
		elif roll < 0.58: # 파울
			if int(state["strikes"]) < 2:
				state["strikes"] = int(state["strikes"]) + 1
			short_ev = "파울!"
			msg = "[%d회%s] %s, 파울 커트! (B:%d S:%d)" % [inning, half_txt, b_name, int(state["balls"]), int(state["strikes"])]
		elif roll < 0.62 + hr_boost + mod: # 홈런
			var sc: int = _advance_runners_on_hit(state, 4)
			_add_run_to_state(state, sc, true)
			short_ev = "홈런!! (+%d점)" % sc
			msg = "[%d회%s] ★★★ %s 대형 홈런!! (+%d점) ★★★" % [inning, half_txt, b_name, sc]
			_next_batter(state)
		elif roll < 0.65 + hit_boost + mod: # 3루타
			var sc: int = _advance_runners_on_hit(state, 3)
			_add_run_to_state(state, sc, true)
			short_ev = "3루타!"
			msg = "[%d회%s] %s 좌중간 3루타!%s" % [inning, half_txt, b_name, (" (+%d득점)" % sc) if sc > 0 else ""]
			_next_batter(state)
		elif roll < 0.70 + hit_boost + mod: # 2루타
			var sc: int = _advance_runners_on_hit(state, 2)
			_add_run_to_state(state, sc, true)
			short_ev = "2루타!"
			msg = "[%d회%s] %s 우중간 2루타!%s" % [inning, half_txt, b_name, (" (+%d득점)" % sc) if sc > 0 else ""]
			_next_batter(state)
		elif roll < 0.80 + hit_boost + mod: # 안타
			var sc: int = _advance_runners_on_hit(state, 1)
			_add_run_to_state(state, sc, true)
			short_ev = "안타!"
			msg = "[%d회%s] %s 깔끔한 안타!%s" % [inning, half_txt, b_name, (" (+%d득점)" % sc) if sc > 0 else ""]
			_next_batter(state)
		else: # 범타 아웃
			state["outs"] = int(state["outs"]) + 1
			var out_types := ["내야 땅볼", "외야 뜬공", "직선타 아웃"]
			var o_txt: String = out_types[rng.randi_range(0, 2)]
			short_ev = o_txt
			msg = "[%d회%s] %s, %s! (%d아웃)" % [inning, half_txt, b_name, o_txt, int(state["outs"])]
			_next_batter(state)

	state["last_event"] = short_ev
	state["logs"].append(msg)
	_check_half_inning_end(state)


func step_half_inning_v12(state: Dictionary) -> void:
	if bool(state.get("finished", false)):
		return
	var start_inn: int = int(state["inning"])
	var start_top: bool = bool(state["is_top"])
	var safety: int = 0
	while not bool(state.get("finished", false)) and int(state["inning"]) == start_inn and bool(state["is_top"]) == start_top and safety < 80:
		step_pitch(state, "normal")
		safety += 1


# ------------------------------------------------------------------
# v13: Ages (고졸 18세~), Draft, Golden Glove Awards, Trade Deadline
# ------------------------------------------------------------------
var year: int = 2027
var hall_of_fame: Array = []
var draft_pool: Array = []
var draft_round: int = 1
var draft_done_this_year: bool = false
var last_awards: Dictionary = {}

const TRADE_DEADLINE_RATIO: float = 0.60


func _ensure_ages_and_stats() -> void:
	for t in teams:
		for p in t["players"]:
			if not p.has("age"):
				var role_txt: String = str(p.get("role", ""))
				if role_txt == "후보" or role_txt.ends_with("5"):
					p["age"] = rng.randi_range(18, 21) # 고졸~신인급
				elif role_txt.ends_with("1"):
					p["age"] = rng.randi_range(26, 32)
				else:
					p["age"] = rng.randi_range(20, 29)
			if not p.has("edu"):
				p["edu"] = "고졸" if int(p["age"]) <= 20 else "대졸"
			if not p.has("season_score"):
				p["season_score"] = 0.0


func is_trade_open() -> bool:
	return day < int(GAMES * TRADE_DEADLINE_RATIO)


func trade_days_left() -> int:
	return max(0, int(GAMES * TRADE_DEADLINE_RATIO) - day)


func player_ovr(p: Dictionary) -> int:
	if str(p.get("position", "")) == "투수":
		return int(round((float(p.get("velocity", 70)) + float(p.get("control", 70)) + float(p.get("stamina", 70))) / 3.0))
	return int(round((float(p.get("contact", 70)) + float(p.get("power", 70)) + float(p.get("speed", 70)) + float(p.get("defense", 70))) / 4.0))


func calc_trade_chance(my_player: Dictionary, target_player: Dictionary) -> int:
	var my_v: float = float(player_ovr(my_player)) + maxf(0.0, 28.0 - float(my_player.get("age", 25))) * 0.8
	var tg_v: float = float(player_ovr(target_player)) + maxf(0.0, 28.0 - float(target_player.get("age", 25))) * 0.8
	var diff: float = my_v - tg_v
	var pct: int = int(clampf(52.0 + diff * 5.0, 8.0, 95.0))
	return pct


func attempt_trade(my_p_idx: int, other_team_idx: int, other_p_idx: int) -> Dictionary:
	_ensure_ages_and_stats()
	if not is_trade_open():
		return {"ok": false, "msg": "트레이드 데드라인이 마감되었습니다."}
	var my_list: Array = teams[my_team]["players"]
	var ot_list: Array = teams[other_team_idx]["players"]
	if my_p_idx < 0 or my_p_idx >= my_list.size() or other_p_idx < 0 or other_p_idx >= ot_list.size():
		return {"ok": false, "msg": "잘못된 선수 선택입니다."}
	var mp: Dictionary = my_list[my_p_idx]
	var op: Dictionary = ot_list[other_p_idx]
	var chance: int = calc_trade_chance(mp, op)
	var roll: int = rng.randi_range(1, 100)
	if roll <= chance:
		my_list[my_p_idx] = op
		ot_list[other_p_idx] = mp
		save_game()
		return {"ok": true, "chance": chance, "msg": "트레이드 성사! (%d%%) %s ↔ %s" % [chance, str(mp["name"]), str(op["name"])]}
	return {"ok": false, "chance": chance, "msg": "상대 구단이 거절했습니다. (성사 확률 %d%%)" % chance}


func generate_draft_pool() -> void:
	_ensure_ages_and_stats()
	draft_pool.clear()
	draft_round = 1
	var surnames := ["김", "이", "박", "최", "정", "강", "조", "윤", "장", "임", "한", "오", "서", "신", "권", "황"]
	var names := ["민수", "지훈", "성우", "도윤", "시우", "하준", "예준", "건우", "우진", "선우", "연우", "유준", "정우", "현우", "준혁", "승현", "재민", "태윤"]
	var positions := ["투수", "포수", "1루수", "2루수", "3루수", "유격수", "좌익수", "중견수", "우익수"]
	for i in 24:
		var is_hs: bool = rng.randf() < 0.60 # 60% 고졸, 40% 대졸
		var age: int = rng.randi_range(18, 19) if is_hs else 22
		var edu: String = "고졸" if is_hs else "대졸"
		var pos: String = positions[rng.randi_range(0, positions.size() - 1)]
		var base: int = rng.randi_range(58, 76) if is_hs else rng.randi_range(64, 80)
		var p: Dictionary = {
			"name": surnames[rng.randi_range(0, surnames.size() - 1)] + names[rng.randi_range(0, names.size() - 1)],
			"position": pos,
			"role": "후보",
			"age": age,
			"edu": edu,
			"potential": rng.randi_range(75, 97) if is_hs else rng.randi_range(70, 88),
		}
		if pos == "투수":
			p["velocity"] = clampi(base + rng.randi_range(-6, 10), 50, 95)
			p["control"] = clampi(base + rng.randi_range(-6, 8), 50, 92)
			p["stamina"] = clampi(base + rng.randi_range(-6, 8), 50, 92)
		else:
			p["contact"] = clampi(base + rng.randi_range(-6, 10), 50, 95)
			p["power"] = clampi(base + rng.randi_range(-6, 10), 50, 95)
			p["speed"] = clampi(base + rng.randi_range(-6, 10), 50, 95)
			p["defense"] = clampi(base + rng.randi_range(-6, 10), 50, 95)
		draft_pool.append(p)
	draft_pool.sort_custom(func(a, b): return player_ovr(a) > player_ovr(b))


func pick_draft_player(pool_idx: int) -> Dictionary:
	if pool_idx < 0 or pool_idx >= draft_pool.size():
		return {}
	var chosen: Dictionary = draft_pool[pool_idx]
	draft_pool.remove_at(pool_idx)
	teams[my_team]["players"].append(chosen)
	# 타 구단도 1명씩 자동 지명 (3명 예시)
	var picked_others: int = 0
	while picked_others < 3 and not draft_pool.is_empty():
		var ot_idx: int = (my_team + 1 + picked_others) % teams.size()
		var take: Dictionary = draft_pool[0]
		draft_pool.remove_at(0)
		teams[ot_idx]["players"].append(take)
		picked_others += 1
	draft_round += 1
	if draft_round > 3 or draft_pool.is_empty():
		draft_done_this_year = true
	save_game()
	return chosen


func compute_season_awards() -> Dictionary:
	_ensure_ages_and_stats()
	var order: Array = standings()
	var champ_idx: int = int(order[0])
	var best_mvp: Dictionary = {}
	var best_mvp_team: String = ""
	var best_mvp_score: float = -1.0

	var best_rookie: Dictionary = {}
	var best_rookie_team: String = ""
	var best_rookie_score: float = -1.0

	var gg_by_pos: Dictionary = {}
	var gg_positions := ["투수", "포수", "1루수", "2루수", "3루수", "유격수", "좌익수", "중견수", "우익수", "지명타자"]
	for pos in gg_positions:
		gg_by_pos[pos] = {"name": "-", "team": "-", "ovr": -1, "age": 20}

	for ti in teams.size():
		var t_name: String = team_label(ti)
		for p in teams[ti]["players"]:
			var ovr: int = player_ovr(p)
			var age: int = int(p.get("age", 25))
			var score: float = float(ovr) + rng.randf_range(0.0, 6.0)
			if ti == champ_idx:
				score += 4.0
			if score > best_mvp_score:
				best_mvp_score = score
				best_mvp = p
				best_mvp_team = t_name
			if age <= 22 and score > best_rookie_score:
				best_rookie_score = score
				best_rookie = p
				best_rookie_team = t_name
			var pos: String = str(p.get("position", ""))
			if gg_by_pos.has(pos):
				var cur: Dictionary = gg_by_pos[pos]
				if ovr > int(cur["ovr"]):
					gg_by_pos[pos] = {"name": str(p["name"]), "team": t_name, "ovr": ovr, "age": age}

	var rec: Dictionary = {
		"year": year,
		"champ": team_label(champ_idx),
		"champ_w": int(records[champ_idx]["w"]),
		"champ_l": int(records[champ_idx]["l"]),
		"mvp": "%s (%s, %d세)" % [str(best_mvp.get("name", "-")), best_mvp_team, int(best_mvp.get("age", 25))],
		"rookie": "%s (%s, %d세)" % [str(best_rookie.get("name", "-")), best_rookie_team, int(best_rookie.get("age", 19))],
		"golden_gloves": gg_by_pos,
	}
	last_awards = rec
	hall_of_fame.push_front(rec)
	save_game()
	return rec


func advance_to_next_year() -> void:
	year += 1
	day = 0
	for i in records.size():
		records[i] = {"w": 0, "l": 0, "rf": 0, "ra": 0}
	for t in teams:
		for p in t["players"]:
			p["age"] = int(p.get("age", 22)) + 1
	draft_done_this_year = false
	save_game()
