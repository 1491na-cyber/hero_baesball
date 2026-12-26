extends Control

const League := preload("res://scripts/league.gd")
const DATA_PATH := "res://data/teams.json"

var teams: Array = []
var current_team: Dictionary = {}
var show_pitchers := true
var title_label: Label
var player_list: GridContainer
var scroll: ScrollContainer


func _ready() -> void:
	load_teams()
	build_ui()
	if not teams.is_empty():
		show_team(teams[0])


# JSON 파일에서 팀 정보 읽기
func load_teams() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if data == null:
		push_error("teams.json을 읽지 못했습니다. 쉼표나 따옴표를 확인하세요.")
		return
	teams = data["teams"]


# 세로 화면: 위에서부터 팀 버튼, 팀 이름, 투수/타자 선택, 선수 명단
func build_ui() -> void:
	var background := TextureRect.new()
	background.texture = load("res://assets/title_bg.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.modulate = Color(0.45, 0.45, 0.55)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var team_grid := GridContainer.new()
	team_grid.columns = 2
	root.add_child(team_grid)
	for team in teams:
		var button := make_button("%s %s" % [team["city"], team["nickname"]], show_team.bind(team))
		paint(button, Color(team["color"]))
		team_grid.add_child(button)

	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 34)
	root.add_child(title_label)

	var tabs := HBoxContainer.new()
	root.add_child(tabs)
	tabs.add_child(make_button("투수", show_group.bind(true)))
	tabs.add_child(make_button("타자", show_group.bind(false)))

	var panel := PanelContainer.new()
	var panel_box := StyleBoxFlat.new()
	panel_box.bg_color = Color(0.03, 0.05, 0.11, 0.9)
	panel_box.border_color = Color("#c9a24a")
	panel_box.set_border_width_all(2)
	panel_box.set_corner_radius_all(14)
	panel_box.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", panel_box)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(panel)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	player_list = GridContainer.new()
	player_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_list.add_theme_constant_override("v_separation", 14)
	scroll.add_child(player_list)

	var start := make_button("이 팀으로 시즌 시작 (144경기)", start_season)
	paint(start, Color("#d63a2f"))
	root.add_child(start)
	if League.has_save():
		var resume := make_button("저장된 시즌 이어하기", resume_season)
		paint(resume, Color("#2f8f5b"))
		root.add_child(resume)
	root.add_child(make_button("처음 화면", go_title))


func make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 56
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	paint(button, Color("#2b3658"))
	return button


# 팀 색상을 입힌 버튼 모양
func paint(button: Button, color: Color) -> void:
	for state in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.darkened(0.35)
		if state == "hover":
			box.bg_color = color.darkened(0.15)
		elif state == "pressed":
			box.bg_color = color.darkened(0.55)
		box.border_color = color.lightened(0.45)
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func show_team(team: Dictionary) -> void:
	current_team = team
	title_label.text = "%s %s (%s)" % [team["city"], team["nickname"], team["concept"]]
	title_label.add_theme_color_override("font_color", Color(team["color"]).lightened(0.4))
	title_label.text += "\n투수력 %.1f   타격력 %.1f" % [team_power(team, true), team_power(team, false)]
	refresh_list()


func show_group(pitchers: bool) -> void:
	show_pitchers = pitchers
	refresh_list()


# 선택한 팀의 투수 또는 타자 명단 표시
func refresh_list() -> void:
	for child in player_list.get_children():
		player_list.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0

	var headers: Array = ["보직", "이름", "구속", "제구", "체력"]
	var keys: Array = ["velocity", "control", "stamina"]
	if not show_pitchers:
		headers = ["수비", "이름", "타격", "파워", "주력", "수비력"]
		keys = ["contact", "power", "speed", "defense"]
	player_list.columns = headers.size()
	for header in headers:
		add_cell(header, Color("#ffd35a"))

	for p in current_team["players"]:
		if (p["position"] == "투수") != show_pitchers:
			continue
		var color := Color.WHITE
		if p["role"] == "후보":
			color = Color("#a8a8a8")
		add_cell(p["role"] if show_pitchers else p["position"], color)
		add_cell(p["name"], color)
		for key in keys:
			add_cell("%d" % p[key], color)


func add_cell(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", color)
	player_list.add_child(label)


func go_title() -> void:
	get_tree().change_scene_to_file("res://scenes/title.tscn")


# 투수 또는 타자 전체의 평균 능력치
func team_power(team: Dictionary, pitchers: bool) -> float:
	var total := 0.0
	var count := 0
	var keys := ["velocity", "control", "stamina"] if pitchers else ["contact", "power", "speed", "defense"]
	for p in team["players"]:
		if (p["position"] == "투수") == pitchers:
			for key in keys:
				total += p[key]
				count += 1
	return total / count


# 저장된 시즌이 있으면 지우기 전에 한 번 더 확인
func start_season() -> void:
	if not League.has_save():
		begin()
		return
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "저장된 시즌이 지워집니다. 새로 시작할까요?"
	confirm.ok_button_text = "새로 시작"
	confirm.cancel_button_text = "취소"
	confirm.confirmed.connect(begin)
	add_child(confirm)
	confirm.popup_centered()


func begin() -> void:
	League.selected_team = int(current_team["id"])
	get_tree().change_scene_to_file("res://scenes/season.tscn")


func resume_season() -> void:
	League.selected_team = -1
	get_tree().change_scene_to_file("res://scenes/season.tscn")
