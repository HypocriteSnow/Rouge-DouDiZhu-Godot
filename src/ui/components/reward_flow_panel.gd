class_name RewardFlowPanel
extends PanelContainer

signal reward_chosen(choice_id)

@onready var _title_label: Label = $Margin/VBox/Title
@onready var _subtitle_label: Label = $Margin/VBox/Subtitle
@onready var _step_label: Label = $Margin/VBox/Steps
@onready var _choices: GridContainer = $Margin/VBox/Choices

func _ready() -> void:
	_apply_style()

func set_offer(offer: Dictionary, run_state: Dictionary) -> void:
	if offer.is_empty():
		_title_label.text = "奖励队列为空"
		_subtitle_label.text = "正在进入下一阶段。"
		_step_label.text = ""
		_clear_choices()
		return

	_title_label.text = String(offer.get("title", "奖励"))
	_subtitle_label.text = String(offer.get("subtitle", ""))
	var total_steps := int((run_state.get("reward_queue", []) as Array).size()) + 1
	_step_label.text = "待结算步骤：当前 1 / 共 %d 步" % total_steps

	_clear_choices()
	for choice in offer.get("choices", []):
		var btn := Button.new()
		btn.text = _build_choice_text(choice, run_state)
		btn.custom_minimum_size = Vector2(0, 130)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.pressed.connect(func(): emit_signal("reward_chosen", String(choice["id"])))
		_apply_choice_style(btn, choice)
		_choices.add_child(btn)

func _build_choice_text(choice: Dictionary, run_state: Dictionary) -> String:
	var header := String(choice.get("title", "奖励"))
	var desc := String(choice.get("description", ""))
	var choice_type := String(choice.get("type", ""))
	if choice_type == "hand_upgrade":
		var hand_type := String(choice.get("hand_type", "single"))
		var current_level := int(run_state["hand_levels"].get(hand_type, 1))
		var target_level := mini(Constants.get_hand_level_max(), current_level + int(choice.get("delta_level", 1)))
		var before := Constants.get_leveled_hand_stats(hand_type, current_level)
		var after := Constants.get_leveled_hand_stats(hand_type, target_level)
		return "%s\n%s\n牌型成长：Lv %d -> Lv %d\n底注 %d -> %d | 倍率 x%.2f -> x%.2f" % [
			header,
			desc,
			current_level,
			target_level,
			int(before["base_chips"]),
			int(after["base_chips"]),
			float(before["mult"]),
			float(after["mult"]),
		]
	if choice_type == "xp_bonus":
		return "%s\n%s\n立即获得 +%d 经验" % [header, desc, int(choice.get("xp_gain", 0))]
	if choice_type == "hand_wildcard":
		return "%s\n%s\n随机未满级牌型 +%d" % [header, desc, int(choice.get("delta_level", 1))]
	if choice_type == "relic_pick":
		return "%s\n%s\n开发中占位藏品" % [header, desc]
	return "%s\n%s" % [header, desc]

func _apply_style() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#042f2e")
	panel.border_color = Color("#065f46")
	panel.border_width_left = 2
	panel.border_width_top = 2
	panel.border_width_right = 2
	panel.border_width_bottom = 2
	panel.corner_radius_top_left = 14
	panel.corner_radius_top_right = 14
	panel.corner_radius_bottom_left = 14
	panel.corner_radius_bottom_right = 14
	add_theme_stylebox_override("panel", panel)
	_title_label.add_theme_font_size_override("font_size", 28)
	_step_label.modulate = Color("#6ee7b7")

func _apply_choice_style(btn: Button, choice: Dictionary) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#064e3b")
	normal.border_color = Color("#0f766e")
	normal.border_width_left = 1
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.corner_radius_top_left = 10
	normal.corner_radius_top_right = 10
	normal.corner_radius_bottom_left = 10
	normal.corner_radius_bottom_right = 10

	var hover := normal.duplicate()
	hover.border_color = Color("#f59e0b")

	if String(choice.get("type", "")) == "relic_pick":
		normal.border_color = Color("#7dd3fc")
	if String(choice.get("type", "")) == "hand_upgrade":
		normal.border_color = Color("#86efac")

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Color("#ecfdf5"))
	btn.add_theme_font_size_override("font_size", 14)

func _clear_choices() -> void:
	for child in _choices.get_children():
		child.queue_free()
