extends Control

const League := preload("res://scripts/league.gd")
const GOLD := Color("#ffd35a")

var league := League.new()
var match_state: Dictionary = {}

var score_label: Label
var linescore_label: Label
var bso_panel_label: Label
var matchup_label: Label
var banner_label: Label
var pitcher_card: TextureRect
var batter_card: TextureRect
var log_box: RichTextLabel
var field_canvas: Control

var pitch_btn: Button
var swing_btn: Button
var take_btn: Button
var half_btn: Button
var sim_rest_btn: Button


func _ready() -> void:
	if not league.load_game():
		league.new_season(0)
	league._ensure_ages_and_stats()
	match_state = league.start_live_match_v12()
	build_ui()
	refresh_ui()


func _make_box(fill: Color, border: Color, bw: int = 2, radius: int = 10) -> StyleBoxFlat:
	var pb := StyleBoxFlat.new()
	pb.bg_color = fill
	pb.border_color = border
	pb.set_border_width_all(bw)
	pb.set_corner_radius_all(radius)
	pb.set_content_margin_all(8)
	return pb


func build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0c111d")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 10)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	# 1. 상단 스코어보드
	var sb_panel := PanelContainer.new()
	sb_panel.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.08, 0.16, 0.96), GOLD, 2))
	root.add_child(sb_panel)

	var sb_v := VBoxContainer.new()
	sb_v.add_theme_constant_override("separation", 2)
	sb_panel.add_child(sb_v)

	score_label = Label.new()
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 24)
	score_label.add_theme_color_override("font_color", GOLD)
	sb_v.add_child(score_label)

	linescore_label = Label.new()
	linescore_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linescore_label.add_theme_font_size_override("font_size", 15)
	linescore_label.add_theme_color_override("font_color", Color("#dce6f7"))
	sb_v.add_child(linescore_label)

	# 2. 야구장 필드 뷰 (1루/2루/3루 + 수비 위치 + 우측 대형 BSO LED)
	var field_wrap := PanelContainer.new()
	field_wrap.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.24, 0.12, 1.0), Color("#4a6b4f"), 2, 12))
	field_wrap.custom_minimum_size = Vector2(0, 260)
	root.add_child(field_wrap)

	field_canvas = Control.new()
	field_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_canvas.draw.connect(_draw_baseball_field)
	field_wrap.add_child(field_canvas)

	# 3. 현재 결과 배너 & 매치업
	var banner_panel := PanelContainer.new()
	banner_panel.add_theme_stylebox_override("panel", _make_box(Color(0.18, 0.12, 0.04, 0.94), GOLD, 2))
	root.add_child(banner_panel)

	banner_label = Label.new()
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.add_theme_font_size_override("font_size", 22)
	banner_label.add_theme_color_override("font_color", GOLD)
	banner_panel.add_child(banner_label)

	matchup_label = Label.new()
	matchup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	matchup_label.add_theme_font_size_override("font_size", 16)
	matchup_label.add_theme_color_override("font_color", Color("#f0f4ff"))
	root.add_child(matchup_label)

	# 4. 실사풍 투수/타자 초상화
	var portraits := HBoxContainer.new()
	portraits.add_theme_constant_override("separation", 10)
	root.add_child(portraits)

	pitcher_card = TextureRect.new()
	pitcher_card.custom_minimum_size = Vector2(140, 150)
	pitcher_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pitcher_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pitcher_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portraits.add_child(pitcher_card)

	batter_card = TextureRect.new()
	batter_card.custom_minimum_size = Vector2(140, 150)
	batter_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	batter_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	batter_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portraits.add_child(batter_card)

	# 5. 문자 중계 로그
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_box(Color(0.03, 0.05, 0.11, 0.92), Color("#c9a24a"), 2))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(panel)

	log_box = RichTextLabel.new()
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.bbcode_enabled = true
	log_box.add_theme_font_size_override("normal_font_size", 16)
	panel.add_child(log_box)

	# 6. 타석 조작 버튼
	var bat_actions := HBoxContainer.new()
	bat_actions.add_theme_constant_override("separation", 8)
	root.add_child(bat_actions)

	pitch_btn = Button.new()
	pitch_btn.text = "투구 / 스윙"
	pitch_btn.custom_minimum_size.y = 54
	pitch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pitch_btn.add_theme_font_size_override("font_size", 18)
	pitch_btn.pressed.connect(func(): league.step_pitch(match_state, "normal"); refresh_ui())
	bat_actions.add_child(pitch_btn)

	swing_btn = Button.new()
	swing_btn.text = "강공 (장타)"
	swing_btn.custom_minimum_size.y = 54
	swing_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swing_btn.add_theme_font_size_override("font_size", 18)
	swing_btn.pressed.connect(func(): league.step_pitch(match_state, "swing"); refresh_ui())
	bat_actions.add_child(swing_btn)

	take_btn = Button.new()
	take_btn.text = "지켜보기 (볼)"
	take_btn.custom_minimum_size.y = 54
	take_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	take_btn.add_theme_font_size_override("font_size", 18)
	take_btn.pressed.connect(func(): league.step_pitch(match_state, "take"); refresh_ui())
	bat_actions.add_child(take_btn)

	# 7. 진행/복귀 버튼
	var flow_actions := HBoxContainer.new()
	flow_actions.add_theme_constant_override("separation", 8)
	root.add_child(flow_actions)

	half_btn = Button.new()
	half_btn.text = "이닝 끝까지"
	half_btn.custom_minimum_size.y = 46
	half_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	half_btn.pressed.connect(func(): league.step_half_inning_v12(match_state); refresh_ui())
	flow_actions.add_child(half_btn)

	sim_rest_btn = Button.new()
	sim_rest_btn.text = "9회까지 종료"
	sim_rest_btn.custom_minimum_size.y = 46
	sim_rest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_rest_btn.pressed.connect(_on_finish_match)
	flow_actions.add_child(sim_rest_btn)

	var back_btn := Button.new()
	back_btn.text = "시즌 화면"
	back_btn.custom_minimum_size.y = 46
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/season.tscn"))
	flow_actions.add_child(back_btn)


func _draw_baseball_field() -> void:
	var w: float = field_canvas.size.x
	var h: float = field_canvas.size.y
	if w <= 10.0 or h <= 10.0:
		return

	# 잔디 스트라이프
	for i in 8:
		var col := Color(0.11, 0.30, 0.14) if i % 2 == 0 else Color(0.09, 0.25, 0.12)
		field_canvas.draw_rect(Rect2(0, i * (h / 8.0), w, h / 8.0 + 1), col)

	# 외야 펜스 호
	var cx: float = w * 0.42
	var cy: float = h * 0.88
	var out_r: float = minf(w * 0.42, h * 0.82)
	field_canvas.draw_arc(Vector2(cx, cy), out_r, -PI * 0.82, -PI * 0.18, 36, Color(0.9, 0.86, 0.65, 0.6), 3.0)

	# 내야 흙 다이아몬드
	var d_size: float = minf(w * 0.22, h * 0.40)
	var p_home := Vector2(cx, cy - 10)
	var p_1b := Vector2(cx + d_size, cy - 10 - d_size * 0.72)
	var p_2b := Vector2(cx, cy - 10 - d_size * 1.44)
	var p_3b := Vector2(cx - d_size, cy - 10 - d_size * 0.72)

	var dirt_pts := PackedVector2Array([
		p_home + Vector2(0, 14),
		p_1b + Vector2(18, 0),
		p_2b + Vector2(0, -16),
		p_3b + Vector2(-18, 0),
	])
	field_canvas.draw_colored_polygon(dirt_pts, Color(0.62, 0.44, 0.26, 0.92))

	# 베이스라인
	field_canvas.draw_polyline(PackedVector2Array([p_home, p_1b, p_2b, p_3b, p_home]), Color(1, 1, 1, 0.75), 2.0)

	# 투수 마운드
	var p_mound := (p_home + p_2b) * 0.5
	field_canvas.draw_circle(p_mound, 12.0, Color(0.55, 0.37, 0.21))
	field_canvas.draw_rect(Rect2(p_mound.x - 6, p_mound.y - 2, 12, 4), Color.WHITE)

	# 1루 / 2루 / 3루 베이스 (주자 있으면 노란색 점등)
	var bases: Array = match_state.get("bases", [false, false, false])
	var base_pts := [p_1b, p_2b, p_3b]
	var base_names := ["1루", "2루", "3루"]
	var font := ThemeDB.fallback_font
	for i in 3:
		var bp: Vector2 = base_pts[i]
		var has_runner: bool = bool(bases[i])
		var sq := PackedVector2Array([
			bp + Vector2(0, -11), bp + Vector2(11, 0), bp + Vector2(0, 11), bp + Vector2(-11, 0)
		])
		field_canvas.draw_colored_polygon(sq, Color("#ffd35a") if has_runner else Color(0.95, 0.95, 0.95))
		field_canvas.draw_polyline(PackedVector2Array([sq[0], sq[1], sq[2], sq[3], sq[0]]), Color(0.1, 0.1, 0.1), 2.0)
		if has_runner:
			field_canvas.draw_circle(bp + Vector2(0, -18), 8.0, Color("#ff6b4a"))
			field_canvas.draw_string(font, bp + Vector2(-14, 24), "주자", HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color("#ffd35a"))
		else:
			field_canvas.draw_string(font, bp + Vector2(-12, 24), base_names[i], HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(0.9, 0.95, 0.9))

	# 홈 플레이트
	field_canvas.draw_circle(p_home, 8.0, Color.WHITE)
	field_canvas.draw_string(font, p_home + Vector2(-14, 20), "홈", HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color.WHITE)

	# 수비 포지션 라벨
	var def_labels := [
		["CF", Vector2(cx, cy - d_size * 2.2)],
		["LF", Vector2(cx - d_size * 1.45, cy - d_size * 1.8)],
		["RF", Vector2(cx + d_size * 1.45, cy - d_size * 1.8)],
		["SS", Vector2(cx - d_size * 0.65, cy - d_size * 1.3)],
		["2B", Vector2(cx + d_size * 0.65, cy - d_size * 1.3)],
		["P", p_mound + Vector2(-4, 4)],
	]
	for item in def_labels:
		field_canvas.draw_string(font, item[1], item[0], HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(0.92, 0.96, 1.0, 0.9))

	# 우측 대형 B / S / O LED 전광판 (백년야구 스타일)
	var led_x: float = w * 0.72
	var led_y: float = 16.0
	var led_w: float = w * 0.25
	var led_h: float = h - 32.0
	field_canvas.draw_rect(Rect2(led_x, led_y, led_w, led_h), Color(0.05, 0.07, 0.12, 0.92))
	field_canvas.draw_rect(Rect2(led_x, led_y, led_w, led_h), GOLD, false, 2.0)

	var b_cnt: int = int(match_state.get("balls", 0))
	var s_cnt: int = int(match_state.get("strikes", 0))
	var o_cnt: int = int(match_state.get("outs", 0))

	var rows := [
		["B", b_cnt, 3, Color("#3ad66e")],
		["S", s_cnt, 2, Color("#ffd35a")],
		["O", o_cnt, 2, Color("#ff4c4c")],
	]
	for r_idx in 3:
		var ry: float = led_y + 42.0 + r_idx * (led_h * 0.27)
		var lbl: String = rows[r_idx][0]
		var val: int = int(rows[r_idx][1])
		var max_v: int = int(rows[r_idx][2])
		var on_col: Color = rows[r_idx][3]
		field_canvas.draw_string(font, Vector2(led_x + 12, ry + 7), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		for ci in max_v:
			var dx: float = led_x + 48.0 + ci * 28.0
			var c_draw: Color = on_col if ci < val else Color(0.22, 0.24, 0.28)
			field_canvas.draw_circle(Vector2(dx, ry), 10.0, c_draw)

	var half_txt: String = "초" if bool(match_state.get("is_top", true)) else "말"
	field_canvas.draw_string(font, Vector2(led_x + 12, led_y + led_h - 14), "%d회 %s" % [int(match_state.get("inning", 1)), half_txt], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)


func _on_finish_match() -> void:
	var guard: int = 0
	while not bool(match_state.get("finished", false)) and guard < 1200:
		league.step_pitch(match_state, "normal")
		guard += 1
	refresh_ui()


func refresh_ui() -> void:
	var home_id: int = int(match_state["home"])
	var away_id: int = int(match_state["away"])
	var half_txt: String = "초" if bool(match_state["is_top"]) else "말"
	score_label.text = "%s %d  :  %d %s  (%d회%s)" % [
		league.team_label(away_id), int(match_state["away_runs"]),
		int(match_state["home_runs"]), league.team_label(home_id),
		int(match_state["inning"]), half_txt
	]

	var top_arr: Array = match_state["top_scores"]
	var bot_arr: Array = match_state["bot_scores"]
	var top_line := "초: " + "  ".join(top_arr.map(func(x): return str(int(x)))) + "  | H:%d" % int(match_state["away_hits"])
	var bot_line := "말: " + "  ".join(bot_arr.map(func(x): return str(int(x)))) + "  | H:%d" % int(match_state["home_hits"])
	linescore_label.text = top_line + "
" + bot_line

	var mu: Dictionary = league.current_matchup(match_state)
	var p_name: String = str(mu["pitcher"].get("name", "투수"))
	var p_age: int = int(mu["pitcher"].get("age", 25))
	var b_name: String = str(mu["batter"].get("name", "타자"))
	var b_pos: String = str(mu["batter"].get("position", "타자"))
	var b_age: int = int(mu["batter"].get("age", 24))
	matchup_label.text = "투수: %s(%d세)  vs  타자: %s(%s, %d세)" % [p_name, p_age, b_name, b_pos, b_age]
	banner_label.text = str(match_state.get("last_event", "대기 중"))

	pitcher_card.texture = league.portrait_for_team(home_id if bool(match_state["is_top"]) else away_id)
	batter_card.texture = league.portrait_for_team(away_id if bool(match_state["is_top"]) else home_id)

	var lines: Array = match_state["logs"]
	var start_idx: int = max(0, lines.size() - 25)
	log_box.text = "
".join(lines.slice(start_idx))

	var done: bool = bool(match_state.get("finished", false))
	pitch_btn.disabled = done
	swing_btn.disabled = done
	take_btn.disabled = done
	half_btn.disabled = done
	sim_rest_btn.disabled = done

	field_canvas.queue_redraw()
