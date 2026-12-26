extends Control

const GOLD := Color("#ffd35a")
const HEROES := [
	["yeopo", "여포", "서울 · 삼국지"],
	["zeus", "제우스", "인천 · 올림푸스"],
	["ra", "라", "강릉 · 이집트"],
	["nobunaga", "오다 노부나가", "분당 · 전국시대"],
	["einstein", "아인슈타인", "대전 · 세계대전·과학"],
	["gwanggaeto", "광개토대왕", "대구 · 삼국시대"],
	["wanggeon", "왕건", "부산 · 고려·발해"],
	["isunsin", "이순신", "광주 · 조선시대"],
	["hangu", "항우", "목포 · 초한지"],
	["genghis", "칭기스칸", "청주 · 몽골제국"],
	["jojo", "조조", "서울 · 삼국지"],
	["iseonggye", "이성계", "광주 · 조선시대"],
]


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/title_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = 140
	root.add_child(logo)

	var sub := Label.new()
	sub.text = "10개 시대 구단  ·  1~9회 라이브 매치  ·  감독 전향 시스템"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color("#d8e0ef"))
	root.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	root.add_child(grid)
	for hero in HEROES:
		grid.add_child(make_card(hero[0], hero[1], hero[2]))

	var btn := Button.new()
	btn.text = "게임 시작"
	btn.custom_minimum_size = Vector2(320, 72)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 32)
	btn.add_theme_stylebox_override("normal", make_box(Color("#1e2942"), GOLD, 3))
	btn.add_theme_stylebox_override("hover", make_box(Color("#2d3f66"), Color("#fff0b0"), 3))
	btn.add_theme_stylebox_override("pressed", make_box(Color("#131a2b"), GOLD, 3))
	btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/team_select.tscn"))
	root.add_child(btn)
	btn.grab_focus()


func make_card(id: String, hero_name: String, team: String) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", make_box(Color(0.05, 0.07, 0.14, 0.88), Color("#b89548"), 2))
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 2)
	frame.add_child(card)

	var pic := TextureRect.new()
	var p := "res://assets/heroes/%s.png" % id
	if ResourceLoader.exists(p):
		pic.texture = load(p)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(pic)

	var n := Label.new()
	n.text = hero_name
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_theme_font_size_override("font_size", 20)
	n.add_theme_color_override("font_color", GOLD)
	card.add_child(n)

	var t := Label.new()
	t.text = team
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 13)
	t.add_theme_color_override("font_color", Color("#c8d2e6"))
	card.add_child(t)
	return frame


func make_box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(6)
	return box
