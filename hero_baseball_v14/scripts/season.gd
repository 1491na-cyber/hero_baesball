extends Control

const League := preload("res://scripts/league.gd")
const GOLD := Color("#ffd35a")

var league := League.new()
var header: Label
var content: VBoxContainer
var scroll: ScrollContainer
var tab := "순위"
var play_buttons: Array[Button] = []
var next_season_btn: Button


func _ready() -> void:
	if League.selected_team >= 0:
		league.new_season(League.selected_team)
		league.save_game()
		League.selected_team = -1
	elif not league.load_game():
		league.new_season(0)
	build_ui()
	refresh()


func build_ui() -> void:
	var bg := TextureRect.new()
	var sp := "res://assets/stadiums/city_%d.png" % league.my_team
	bg.texture = load(sp if ResourceLoader.exists(sp) else "res://assets/title_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.42, 0.42, 0.5)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 16)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	header = Label.new()
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 26)
	header.add_theme_color_override("font_color", GOLD)
	root.add_child(header)

	var plays := HBoxContainer.new()
	plays.add_theme_constant_override("separation", 6)
	root.add_child(plays)

	var live_btn := make_button("1~9회 경기", func(): get_tree().change_scene_to_file("res://scenes/game_match.tscn"), Color("#1f7a4d"))
	plays.add_child(live_btn)
	play_buttons.append(live_btn)

	for item in [["1경기", 1], ["6경기", 6], ["끝까지", 144]]:
		var b := make_button(item[0], func(): play(item[1]), Color("#a8231c"))
		plays.add_child(b)
		play_buttons.append(b)

	next_season_btn = make_button("다음 시즌 진행 (은퇴·감독 전향)", _on_next_season, Color("#6b3fa0"))
	root.add_child(next_season_btn)

	var extra_row := HBoxContainer.new()
	extra_row.add_theme_constant_override("separation", 8)
	root.add_child(extra_row)

	var draft_btn := Button.new()
	draft_btn.text = "신인 드래프트"
	draft_btn.custom_minimum_size.y = 48
	draft_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	draft_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/draft.tscn"))
	extra_row.add_child(draft_btn)

	var trade_btn := Button.new()
	trade_btn.text = "트레이드"
	trade_btn.custom_minimum_size.y = 48
	trade_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/trade.tscn"))
	extra_row.add_child(trade_btn)

	var awards_btn := Button.new()
	awards_btn.text = "시상식/명예의전당"
	awards_btn.custom_minimum_size.y = 48
	awards_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	awards_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/awards.tscn"))
	extra_row.add_child(awards_btn)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	root.add_child(tabs)
	for tname in ["순위", "내 팀", "감독진"]:
		tabs.add_child(make_button(tname, func(): tab = tname; refresh(), Color("#2b3658")))

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)

	var bottom := HBoxContainer.new()
	root.add_child(bottom)
	bottom.add_child(make_button("팀 변경", func(): get_tree().change_scene_to_file("res://scenes/team_select.tscn"), Color("#2b3658")))
	bottom.add_child(make_button("처음 화면", func(): get_tree().change_scene_to_file("res://scenes/title.tscn"), Color("#2b3658")))


func make_button(text: String, action: Callable, color: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size.y = 52
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 20)
	btn.pressed.connect(action)
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = color.lightened(0.35)
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	btn.add_theme_stylebox_override("normal", box)
	return btn


func play(cnt: int) -> void:
	league.play_days(cnt)
	refresh()


func _on_next_season() -> void:
	var news := league.advance_season()
	tab = "감독진"
	refresh()
	if not news.is_empty():
		var l := Label.new()
		l.text = "--- 새 시즌 소식 ---\n" + "\n".join(news)
		l.add_theme_color_override("font_color", GOLD)
		l.add_theme_font_size_override("font_size", 18)
		content.add_child(l)
		content.move_child(l, 0)


func refresh() -> void:
	var mine: Dictionary = league.records[league.my_team]
	var order: Array = league.standings()
	header.text = "시즌 %d  |  %d / 144경기\n%s  %d승 %d패 %d무 (%d위)" % [
		league.season_no, league.day, league.team_label(league.my_team),
		int(mine["w"]), int(mine["l"]), int(mine["t"]), order.find(league.my_team) + 1
	]
	for b in play_buttons:
		b.disabled = league.day >= 144
	next_season_btn.visible = league.day >= 144

	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()

	if tab == "순위":
		for rank in order.size():
			var idx: int = order[rank]
			var r: Dictionary = league.records[idx]
			var row := Label.new()
			row.text = "%2d위  %-12s  %3d승 %3d패 %2d무" % [rank + 1, league.team_label(idx), int(r["w"]), int(r["l"]), int(r["t"])]
			row.add_theme_font_size_override("font_size", 21)
			if idx == league.my_team:
				row.add_theme_color_override("font_color", GOLD)
			content.add_child(row)
	elif tab == "내 팀":
		for p in league.teams[league.my_team]["players"]:
			var row := Label.new()
			var age := int(league.ages.get(p["name"], 28))
			row.text = "%-10s  (%s / %s, 만 %d세)" % [p["name"], p["position"], p["role"], age]
			row.add_theme_font_size_override("font_size", 19)
			content.add_child(row)
	elif tab == "감독진":
		for i in league.managers.size():
			var m: Dictionary = league.managers[i]
			var tag := " [은퇴→전향]" if m.get("from_player", false) else ""
			var row := Label.new()
			row.text = "%s: %s%s  (%s | 타+%d 투+%d)" % [
				league.team_label(i), m["name"], tag, m["trait"],
				int(m["bonus_bat"]), int(m["bonus_pit"])
			]
			row.add_theme_font_size_override("font_size", 18)
			if i == league.my_team:
				row.add_theme_color_override("font_color", GOLD)
			content.add_child(row)
		if not league.retired_log.is_empty():
			var sep := Label.new()
			sep.text = "\n[감독 전향 이력]"
			sep.add_theme_color_override("font_color", GOLD)
			content.add_child(sep)
			for msg in league.retired_log:
				var rl := Label.new()
				rl.text = msg
				rl.add_theme_font_size_override("font_size", 16)
				content.add_child(rl)
