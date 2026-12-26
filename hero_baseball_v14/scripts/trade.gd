extends Control

const League := preload("res://scripts/league.gd")
const GOLD := Color("#ffd35a")

var league := League.new()
var status_label: Label
var chance_label: Label
var my_opt: OptionButton
var team_opt: OptionButton
var other_opt: OptionButton
var trade_btn: Button


func _ready() -> void:
	if not league.load_game():
		league.new_season(0)
	league._ensure_ages_and_stats()
	build_ui()
	populate()


func build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0c111d")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var title := Label.new()
	title.text = "선수 트레이드 (시즌 중반 데드라인)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", GOLD)
	root.add_child(title)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 18)
	root.add_child(status_label)

	var l1 := Label.new()
	l1.text = "내 팀 보낼 선수:"
	root.add_child(l1)
	my_opt = OptionButton.new()
	my_opt.custom_minimum_size.y = 48
	my_opt.item_selected.connect(func(_i): update_chance())
	root.add_child(my_opt)

	var l2 := Label.new()
	l2.text = "상대 구단:"
	root.add_child(l2)
	team_opt = OptionButton.new()
	team_opt.custom_minimum_size.y = 48
	team_opt.item_selected.connect(func(_i): populate_other_players(); update_chance())
	root.add_child(team_opt)

	var l3 := Label.new()
	l3.text = "상대 팀 받을 선수:"
	root.add_child(l3)
	other_opt = OptionButton.new()
	other_opt.custom_minimum_size.y = 48
	other_opt.item_selected.connect(func(_i): update_chance())
	root.add_child(other_opt)

	chance_label = Label.new()
	chance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chance_label.add_theme_font_size_override("font_size", 28)
	chance_label.add_theme_color_override("font_color", Color("#56d6ff"))
	root.add_child(chance_label)

	trade_btn = Button.new()
	trade_btn.text = "트레이드 제안하기"
	trade_btn.custom_minimum_size.y = 58
	trade_btn.add_theme_font_size_override("font_size", 20)
	trade_btn.pressed.connect(_on_trade)
	root.add_child(trade_btn)

	var back_btn := Button.new()
	back_btn.text = "시즌 화면으로 돌아가기"
	back_btn.custom_minimum_size.y = 52
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/season.tscn"))
	root.add_child(back_btn)


func populate() -> void:
	my_opt.clear()
	for p in league.teams[league.my_team]["players"]:
		my_opt.add_item("%s (%s, %d세) OVR:%d" % [str(p["name"]), str(p["position"]), int(p.get("age", 24)), league.player_ovr(p)])
	team_opt.clear()
	for i in league.teams.size():
		if i != league.my_team:
			team_opt.add_item(league.team_label(i), i)
	populate_other_players()
	if league.is_trade_open():
		status_label.text = "데드라인까지 %d경기 남음" % league.trade_days_left()
		trade_btn.disabled = false
	else:
		status_label.text = "트레이드 데드라인 마감!"
		trade_btn.disabled = true
	update_chance()


func populate_other_players() -> void:
	other_opt.clear()
	var t_id: int = team_opt.get_selected_id()
	if t_id < 0:
		return
	for p in league.teams[t_id]["players"]:
		other_opt.add_item("%s (%s, %d세) OVR:%d" % [str(p["name"]), str(p["position"]), int(p.get("age", 24)), league.player_ovr(p)])


func update_chance() -> void:
	var t_id: int = team_opt.get_selected_id()
	if t_id < 0 or my_opt.selected < 0 or other_opt.selected < 0:
		chance_label.text = "성사 확률: -"
		return
	var mp: Dictionary = league.teams[league.my_team]["players"][my_opt.selected]
	var op: Dictionary = league.teams[t_id]["players"][other_opt.selected]
	chance_label.text = "트레이드 성사 확률: %d%%" % league.calc_trade_chance(mp, op)


func _on_trade() -> void:
	var t_id: int = team_opt.get_selected_id()
	var res: Dictionary = league.attempt_trade(my_opt.selected, t_id, other_opt.selected)
	status_label.text = str(res.get("msg", ""))
	populate()
