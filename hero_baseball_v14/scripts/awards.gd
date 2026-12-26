extends Control

const League := preload("res://scripts/league.gd")
const GOLD := Color("#ffd35a")

var league := League.new()
var body_label: RichTextLabel


func _ready() -> void:
	if not league.load_game():
		league.new_season(0)
	if league.last_awards.is_empty():
		league.compute_season_awards()
	build_ui()
	render_awards()


func build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0c111d")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 16)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var title := Label.new()
	title.text = "시즌 시상식 & 명예의 전당"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", GOLD)
	root.add_child(title)

	body_label = RichTextLabel.new()
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.bbcode_enabled = true
	body_label.add_theme_font_size_override("normal_font_size", 18)
	root.add_child(body_label)

	var next_btn := Button.new()
	next_btn.text = "다음 시즌으로 이동 (+1세 성장 / 드래프트)"
	next_btn.custom_minimum_size.y = 54
	next_btn.pressed.connect(func():
		league.advance_to_next_year()
		get_tree().change_scene_to_file("res://scenes/draft.tscn")
	)
	root.add_child(next_btn)

	var back_btn := Button.new()
	back_btn.text = "시즌 화면"
	back_btn.custom_minimum_size.y = 48
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/season.tscn"))
	root.add_child(back_btn)


func render_awards() -> void:
	var rec: Dictionary = league.last_awards
	var txt := "[color=#ffd35a][b]%d 시즌 시상 결과[/b][/color]

" % int(rec.get("year", league.year))
	txt += "우승팀: %s (%d승 %d패)
" % [str(rec.get("champ", "-")), int(rec.get("champ_w", 0)), int(rec.get("champ_l", 0))]
	txt += "정규시즌 MVP: %s
" % str(rec.get("mvp", "-"))
	txt += "신인왕: %s

" % str(rec.get("rookie", "-"))
	txt += "[color=#ffd35a][b]골든글러브 수상자[/b][/color]
"
	var gg: Dictionary = rec.get("golden_gloves", {})
	for pos in gg.keys():
		var info: Dictionary = gg[pos]
		txt += "• %s: %s (%s, %d세, OVR %d)
" % [pos, str(info["name"]), str(info["team"]), int(info["age"]), int(info["ovr"])]
	body_label.text = txt
