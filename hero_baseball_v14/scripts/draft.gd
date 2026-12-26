extends Control

const League := preload("res://scripts/league.gd")
const GOLD := Color("#ffd35a")

var league := League.new()
var info_label: Label
var list_box: VBoxContainer


func _ready() -> void:
	if not league.load_game():
		league.new_season(0)
	if league.draft_pool.is_empty():
		league.generate_draft_pool()
	build_ui()
	refresh()


func build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0c111d")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 14)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var title := Label.new()
	title.text = "신인 드래프트 (고졸 18~19세 / 대졸 22세)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", GOLD)
	root.add_child(title)

	info_label = Label.new()
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.add_theme_font_size_override("font_size", 18)
	root.add_child(info_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(list_box)

	var back_btn := Button.new()
	back_btn.text = "시즌 화면으로 돌아가기"
	back_btn.custom_minimum_size.y = 52
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/season.tscn"))
	root.add_child(back_btn)


func refresh() -> void:
	for c in list_box.get_children():
		c.queue_free()
	if league.draft_done_this_year or league.draft_pool.is_empty():
		info_label.text = "%d년 신인 드래프트 종료! (최대 3라운드)" % league.year
		return
	info_label.text = "%d년 드래프트 %d라운드 - 지명할 신인을 선택하세요" % [league.year, league.draft_round]
	for i in league.draft_pool.size():
		var p: Dictionary = league.draft_pool[i]
		var btn := Button.new()
		btn.custom_minimum_size.y = 54
		btn.text = "[%s] %s (%s, %d세)  OVR:%d  잠재력:%d  → PICK" % [
			str(p.get("edu", "고졸")), str(p["name"]), str(p["position"]),
			int(p.get("age", 18)), league.player_ovr(p), int(p.get("potential", 80))
		]
		var idx: int = i
		btn.pressed.connect(func():
			var got: Dictionary = league.pick_draft_player(idx)
			if not got.is_empty():
				info_label.text = "%s (%s) 지명 완료!" % [str(got["name"]), str(got["position"])]
			refresh()
		)
		list_box.add_child(btn)
