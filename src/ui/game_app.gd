extends Control

const CARD_VIEW_SCENE = preload("res://src/ui/components/CardView.tscn")
const REWARD_FLOW_SCENE = preload("res://src/ui/components/RewardFlowPanel.tscn")
const BATTLE_ORCHESTRATOR_SCRIPT = preload("res://src/store/battle_orchestrator.gd")

var store
var orchestrator
var hand_sort_mode := "rank_desc"
var last_log_length := 0
var last_banner := ""
var battle_start_key := ""
var focused_hand_type := ""

@onready var bg_base: ColorRect = $Root/BgBase
@onready var bg_overlay: ColorRect = $Root/BgOverlay
@onready var header_panel: PanelContainer = $Root/Main/Header
@onready var banner_panel: VBoxContainer = $Root/Main/Banner
@onready var left_overlay_panel: PanelContainer = $Root/LeftOverlay
@onready var footer_top: HBoxContainer = $Root/Main/Footer/Top

@onready var enemy_name: Label = $Root/Main/Header/HBox/EnemyInfo/EnemyName
@onready var enemy_hp: Label = $Root/Main/Header/HBox/EnemyInfo/EnemyHp
@onready var node_label: Label = $Root/Main/Header/HBox/EnemyInfo/Node
@onready var level_xp: Label = $Root/Main/Header/HBox/EnemyInfo/LevelXp
@onready var banner_label: Label = $Root/Main/Banner/BannerText
@onready var relic_strip: HBoxContainer = $Root/Main/Banner/RelicStrip
@onready var hand_level_list: VBoxContainer = $Root/LeftOverlay/Scroll/HandLevels
@onready var table_info: Label = $Root/Main/Body/Center/TableInfo
@onready var trick_list: VBoxContainer = $Root/Main/Body/Center/TrickScroll/TrickList
@onready var player_hp: Label = $Root/Main/Footer/Top/PlayerInfo/PlayerHp
@onready var selected_info: Label = $Root/Main/Footer/Top/SelectedInfo
@onready var sort_button: Button = $Root/Main/Footer/Top/Actions/SortBtn
@onready var pass_button: Button = $Root/Main/Footer/Top/Actions/PassBtn
@onready var play_button: Button = $Root/Main/Footer/Top/Actions/PlayBtn
@onready var hand_row: HBoxContainer = $Root/Main/Footer/HandScroll/HandRow
@onready var announcement_label: Label = $Root/AnnouncementLayer/Announcement
@onready var reward_layer: CenterContainer = $Root/RewardLayer
@onready var reward_mount: Control = $Root/RewardLayer/RewardMount
@onready var log_layer: PanelContainer = $Root/LogLayer
@onready var log_list: VBoxContainer = $Root/LogLayer/Margin/LogVBox/LogScroll/LogList
@onready var settings_layer: PanelContainer = $Root/SettingsLayer
@onready var end_layer: PanelContainer = $Root/EndLayer
@onready var end_title: Label = $Root/EndLayer/Margin/VBox/Title
@onready var end_desc: Label = $Root/EndLayer/Margin/VBox/Desc

@onready var log_btn: Button = $Root/Main/Header/HBox/Actions/LogBtn
@onready var new_run_btn: Button = $Root/Main/Header/HBox/Actions/NewRunBtn
@onready var settings_btn: Button = $Root/Main/Header/HBox/Actions/SettingsBtn
@onready var log_close_btn: Button = $Root/LogLayer/Margin/LogVBox/CloseBtn
@onready var settings_close_btn: Button = $Root/SettingsLayer/Margin/VBox/CloseBtn
@onready var clear_btn: Button = $Root/SettingsLayer/Margin/VBox/ClearBtn
@onready var restart_btn: Button = $Root/EndLayer/Margin/VBox/RestartBtn

var reward_panel

func _ready() -> void:
	_apply_default_font()
	_apply_static_texts()
	_apply_visual_style()

	store = get_node("/root/RunStore")
	orchestrator = BATTLE_ORCHESTRATOR_SCRIPT.new()
	add_child(orchestrator)
	orchestrator.announcement_changed.connect(_on_announcement_changed)

	reward_panel = REWARD_FLOW_SCENE.instantiate()
	reward_mount.add_child(reward_panel)
	reward_panel.reward_chosen.connect(_on_reward_chosen)

	store.state_changed.connect(_on_state_changed)
	store.banner_changed.connect(_on_banner_changed)
	store.settings_open_changed.connect(_on_settings_open_changed)

	log_btn.pressed.connect(func(): log_layer.visible = true)
	new_run_btn.pressed.connect(func(): store.start_new_run())
	settings_btn.pressed.connect(func(): store.toggle_settings())
	log_close_btn.pressed.connect(func(): log_layer.visible = false)
	settings_close_btn.pressed.connect(func(): store.toggle_settings(false))
	clear_btn.pressed.connect(func(): store.clear_progress())
	restart_btn.pressed.connect(func(): store.start_new_run())

	sort_button.pressed.connect(_on_sort_pressed)
	pass_button.pressed.connect(func(): store.pass_turn())
	play_button.pressed.connect(func(): store.play_selected())

	_on_banner_changed(store.banner)
	_on_state_changed(store.run_state)

func _apply_default_font() -> void:
	var font_paths := [
		"res://assets/fonts/msyh.ttc",
		"res://assets/fonts/segoeui.ttf",
	]
	for path in font_paths:
		if not ResourceLoader.exists(path):
			continue
		var font = load(path)
		if font == null:
			continue
		var ui_theme := Theme.new()
		ui_theme.default_font = font
		ui_theme.default_font_size = 18
		theme = ui_theme
		return

func _apply_static_texts() -> void:
	log_btn.text = "日志"
	new_run_btn.text = "新 Run"
	settings_btn.text = "设置"
	log_close_btn.text = "关闭"
	settings_close_btn.text = "关闭"
	clear_btn.text = "清档并重开"
	restart_btn.text = "再来一局"
	sort_button.text = "切换（大小）"
	pass_button.text = "要不起"
	play_button.text = "发起攻击"
	announcement_label.text = ""

func _apply_visual_style() -> void:
	bg_base.color = Color("#022c22")
	bg_overlay.color = Color(0.03, 0.34, 0.27, 0.25)

	_style_panel(header_panel, Color("#022c22"), Color("#065f46"), 10)
	_style_panel(left_overlay_panel, Color(0.02, 0.14, 0.12, 0.86), Color("#065f46"), 10)
	_style_panel(log_layer, Color(0.02, 0.12, 0.10, 0.95), Color("#065f46"), 8)
	_style_panel(settings_layer, Color(0.02, 0.12, 0.10, 0.95), Color("#065f46"), 8)
	_style_panel(end_layer, Color(0.00, 0.00, 0.00, 0.82), Color("#065f46"), 12)

	for btn in [log_btn, new_run_btn, settings_btn, log_close_btn, settings_close_btn, sort_button]:
		_style_button(btn, Color("#064e3b"), Color("#0f766e"), Color("#f59e0b"), Color("#ecfdf5"))
	_style_button(pass_button, Color("#334155"), Color("#64748b"), Color("#94a3b8"), Color("#ffffff"))
	_style_button(play_button, Color("#0284c7"), Color("#38bdf8"), Color("#f59e0b"), Color("#ffffff"))
	_style_button(clear_btn, Color(0.45, 0.08, 0.12, 0.45), Color("#ef4444"), Color("#f87171"), Color("#fecdd3"))
	_style_button(restart_btn, Color("#f59e0b"), Color("#fbbf24"), Color("#fde68a"), Color("#052e2b"))

	banner_label.add_theme_color_override("font_color", Color("#ecfdf5"))
	table_info.add_theme_color_override("font_color", Color("#d1fae5"))
	selected_info.add_theme_color_override("font_color", Color("#d1fae5"))
	enemy_name.add_theme_color_override("font_color", Color("#fecaca"))
	enemy_hp.add_theme_color_override("font_color", Color("#fecaca"))
	player_hp.add_theme_color_override("font_color", Color("#bfdbfe"))

func _style_panel(panel: PanelContainer, bg: Color, border: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	panel.add_theme_stylebox_override("panel", style)

func _style_button(btn: Button, bg: Color, border: Color, hover_border: Color, font_color: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.border_width_left = 1
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.corner_radius_top_left = 10
	normal.corner_radius_top_right = 10
	normal.corner_radius_bottom_left = 10
	normal.corner_radius_bottom_right = 10

	var hover := normal.duplicate()
	hover.border_color = hover_border

	var disabled := normal.duplicate()
	disabled.bg_color = Color(bg.r, bg.g, bg.b, 0.45)
	disabled.border_color = Color(border.r, border.g, border.b, 0.45)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", font_color)
	btn.add_theme_color_override("font_disabled_color", Color(font_color.r, font_color.g, font_color.b, 0.45))

func _on_announcement_changed(text: String) -> void:
	announcement_label.text = text
	announcement_label.visible = not text.is_empty()

func _on_settings_open_changed(open: bool) -> void:
	settings_layer.visible = open

func _on_banner_changed(message: String) -> void:
	var state: Dictionary = store.run_state
	banner_label.text = "%s · %s" % [message, _status_label(String(state.get("status", "in_battle")))]
	if message != last_banner:
		var tempo := _build_tempo_announcement(message)
		if not tempo.is_empty():
			orchestrator.enqueue_announcement(tempo, _announcement_duration())
		last_banner = message

func _on_state_changed(run_state: Dictionary) -> void:
	_update_header(run_state)
	_update_banner_relics(run_state)
	_update_table(run_state)
	_update_tricks(run_state)
	_update_player(run_state)
	_update_hand_levels(run_state)
	_update_hand(run_state)
	_update_log(run_state)
	_update_reward(run_state)
	_update_end_overlay(run_state)
	_process_announcements(run_state)
	_process_enemy_turn(run_state)

func _update_header(run_state: Dictionary) -> void:
	enemy_name.text = String(run_state["enemy"]["name"])
	enemy_hp.text = "HP %d / %d" % [int(run_state["enemy"]["hp"]), int(run_state["enemy"]["max_hp"])]
	node_label.text = _node_label(String(run_state["current_node_type"]))
	level_xp.text = "Lv %d · XP %d/%d · Run %d/%d" % [
		int(run_state["progress"]["level"]),
		int(run_state["progress"]["xp"]),
		int(run_state["progress"]["xp_to_next"]),
		int(run_state["battle_index"]),
		int(run_state["total_battles"]),
	]

func _update_banner_relics(run_state: Dictionary) -> void:
	for child in relic_strip.get_children():
		child.queue_free()
	var relics: Array = run_state["owned_relics"]
	if relics.is_empty():
		var none := Label.new()
		none.text = "本局藏品背包：暂无（开发中）"
		none.add_theme_color_override("font_color", Color("#a7f3d0"))
		relic_strip.add_child(none)
		return
	for relic in relics:
		var tag := Label.new()
		tag.text = "%s（开发中）" % String(relic["name"])
		tag.add_theme_color_override("font_color", Color("#fde68a"))
		relic_strip.add_child(tag)

func _update_hand_levels(run_state: Dictionary) -> void:
	for child in hand_level_list.get_children():
		child.queue_free()
	for hand_type in Constants.get_hand_type_order():
		var level := int(run_state["hand_levels"].get(hand_type, 1))
		var stats := Constants.get_leveled_hand_stats(hand_type, level)
		var line := Label.new()
		line.text = "%s | Lv %d | 底注 %d | 倍率 x%.2f" % [String(stats["name"]), level, int(stats["base_chips"]), float(stats["mult"])]
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 13)
		line.add_theme_color_override("font_color", Color("#d1fae5"))
		if focused_hand_type == hand_type:
			line.add_theme_color_override("font_color", Color("#fde68a"))
		hand_level_list.add_child(line)

func _update_table(run_state: Dictionary) -> void:
	if run_state["combat"]["current_play"] == null:
		table_info.text = "当前牌桌为空，%s" % ("由你先手发起。" if String(run_state["combat"]["round_owner"]) == "player" else "敌方先手发起。")
		return
	var play: Dictionary = run_state["combat"]["current_play"]
	table_info.text = "最近出牌：%s · %s · 潜在伤害 %d" % [
		"你" if String(play["by"]) == "player" else String(run_state["enemy"]["name"]),
		String(play["eval"]["name"]),
		int(play["eval"]["total_score"]),
	]

func _update_tricks(run_state: Dictionary) -> void:
	for child in trick_list.get_children():
		child.queue_free()
	var history: Array = run_state["combat"]["trick_history"]
	if history.is_empty():
		var empty := Label.new()
		empty.text = "你的攻击回合，请出牌。" if String(run_state["combat"]["round_owner"]) == "player" else "敌人的攻击回合，准备防守。"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 24)
		empty.custom_minimum_size = Vector2(0, 220)
		empty.add_theme_color_override("font_color", Color("#bbf7d0"))
		trick_list.add_child(empty)
	else:
		for idx in range(history.size()):
			var play: Dictionary = history[idx]
			var panel := PanelContainer.new()
			panel.custom_minimum_size = Vector2(0, 108)
			_style_panel(panel, Color(0.03, 0.20, 0.16, 0.75), Color("#0f766e") if String(play["by"]) == "player" else Color("#ef4444"), 10)

			var padding := MarginContainer.new()
			padding.add_theme_constant_override("margin_left", 10)
			padding.add_theme_constant_override("margin_top", 8)
			padding.add_theme_constant_override("margin_right", 10)
			padding.add_theme_constant_override("margin_bottom", 8)
			panel.add_child(padding)

			var vbox := VBoxContainer.new()
			vbox.add_theme_constant_override("separation", 6)
			padding.add_child(vbox)

			var line := Label.new()
			line.text = "%s %s · %s · %d 潜在伤害" % [
				"你" if String(play["by"]) == "player" else String(run_state["enemy"]["name"]),
				"(发起)" if idx == 0 else "(压制)",
				String(play["eval"]["name"]),
				int(play["eval"]["total_score"]),
			]
			line.add_theme_color_override("font_color", Color("#fef3c7"))
			vbox.add_child(line)

			var cards_row := HBoxContainer.new()
			cards_row.add_theme_constant_override("separation", 4)
			vbox.add_child(cards_row)
			for card in play["cards"]:
				var card_view = CARD_VIEW_SCENE.instantiate()
				card_view.small = true
				card_view.set_card(card)
				card_view.disabled = true
				cards_row.add_child(card_view)

			trick_list.add_child(panel)
	call_deferred("_scroll_trick_to_bottom")

func _scroll_trick_to_bottom() -> void:
	var scroll: ScrollContainer = $Root/Main/Body/Center/TrickScroll
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

func _update_player(run_state: Dictionary) -> void:
	player_hp.text = "HP %d / %d" % [int(run_state["player"]["hp"]), int(run_state["player"]["max_hp"])]
	var selected_eval = store.get_selected_hand_eval()
	var current_eval = run_state["combat"]["current_play"]["eval"] if run_state["combat"]["current_play"] != null else null
	focused_hand_type = String(selected_eval["type"]) if selected_eval != null else (String(current_eval["type"]) if current_eval != null else "")

	if selected_eval != null:
		var projected := int(floor(float(selected_eval["total_score"]) * float(run_state["buffs"]["player_damage_mult"]) + float(run_state["buffs"]["player_damage_flat"])))
		selected_info.text = "%s · 出牌分 %d · 进攻成功时伤害 %d" % [String(selected_eval["name"]), int(selected_eval["total_score"]), projected]
	elif not store.selected_ids.is_empty():
		selected_info.text = "无效牌型"
	else:
		selected_info.text = "请选择手牌"

	var can_pass := String(run_state["status"]) == "in_battle" and String(run_state["combat"]["action_turn"]) == "player" and run_state["combat"]["current_play"] != null and announcement_label.text.is_empty()
	pass_button.disabled = not can_pass

	var can_play := _can_player_play(run_state, selected_eval)
	play_button.disabled = not can_play
	play_button.text = "压制出牌" if run_state["combat"]["current_play"] != null else "发起攻击"

func _can_player_play(run_state: Dictionary, selected_eval: Variant) -> bool:
	if not announcement_label.text.is_empty():
		return false
	if String(run_state["status"]) != "in_battle":
		return false
	if String(run_state["combat"]["action_turn"]) != "player":
		return false
	if selected_eval == null:
		return false
	if run_state["combat"]["current_play"] == null:
		return true
	return Rules.can_beat(selected_eval, run_state["combat"]["current_play"]["eval"])

func _update_hand(run_state: Dictionary) -> void:
	for child in hand_row.get_children():
		child.queue_free()
	var cards := Cards.sort_cards_for_display(run_state["player"]["hand"], hand_sort_mode)
	var scroll_width := ($Root/Main/Footer/HandScroll as ScrollContainer).size.x
	var estimated_total_width := cards.size() * 98.0
	var should_center := estimated_total_width <= maxf(1.0, scroll_width)
	if should_center:
		var left_spacer := Control.new()
		left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hand_row.add_child(left_spacer)

	for card in cards:
		var card_view = CARD_VIEW_SCENE.instantiate()
		card_view.set_card(card)
		card_view.selected = store.selected_ids.has(String(card["id"]))
		card_view.disabled = not (String(run_state["status"]) == "in_battle" and String(run_state["combat"]["action_turn"]) == "player" and announcement_label.text.is_empty())
		card_view.card_pressed.connect(_on_card_pressed)
		hand_row.add_child(card_view)

	if should_center:
		var right_spacer := Control.new()
		right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hand_row.add_child(right_spacer)

func _update_log(run_state: Dictionary) -> void:
	for child in log_list.get_children():
		child.queue_free()
	for line in run_state["combat"]["log"]:
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = String(line)
		label.add_theme_color_override("font_color", Color("#ecfdf5"))
		log_list.add_child(label)

func _update_reward(run_state: Dictionary) -> void:
	var is_reward := String(run_state["status"]) == "reward"
	reward_layer.visible = is_reward
	if is_reward:
		reward_panel.set_offer(run_state["active_reward_offer"] if run_state["active_reward_offer"] != null else {}, run_state)

func _update_end_overlay(run_state: Dictionary) -> void:
	var status := String(run_state["status"])
	end_layer.visible = status == "won" or status == "lost"
	if not end_layer.visible:
		return
	end_title.text = "你赢了" if status == "won" else "你倒下了"
	end_desc.text = "本次 Run 全部战斗已完成。" if status == "won" else "生命归零，本次 Run 结束。"

func _process_announcements(run_state: Dictionary) -> void:
	if String(run_state["status"]) != "in_battle":
		last_log_length = (run_state["combat"]["log"] as Array).size()
		return

	var logs: Array = run_state["combat"]["log"]
	if logs.size() > last_log_length:
		for idx in range(last_log_length, logs.size()):
			var text := _build_settlement_announcement(String(logs[idx]))
			if not text.is_empty():
				orchestrator.enqueue_announcement(text, _announcement_duration())
	last_log_length = logs.size()

	var key := "%d:%s" % [int(run_state["battle_index"]), String(run_state["status"])]
	if key != battle_start_key:
		battle_start_key = key
		orchestrator.enqueue_announcement("战斗开始！\n由你先手出牌发起攻击", _announcement_duration())

func _process_enemy_turn(run_state: Dictionary) -> void:
	if String(run_state["status"]) != "in_battle" or not announcement_label.text.is_empty() or String(run_state["combat"]["action_turn"]) != "enemy":
		orchestrator.cancel_enemy_timers()
		if store.is_enemy_thinking:
			store.set_enemy_thinking(false)
		return

	if store.is_enemy_thinking:
		return

	store.set_enemy_thinking(true)
	var speed := String(run_state["settings"]["animation_speed"])
	var delay := 0.5 if speed == "fast" else 0.95
	var guard := 1.8 if speed == "fast" else 2.6
	orchestrator.schedule_enemy_action(delay, guard)

func _on_sort_pressed() -> void:
	hand_sort_mode = "suit_group" if hand_sort_mode == "rank_desc" else "rank_desc"
	sort_button.text = "切换（%s）" % ("大小" if hand_sort_mode == "rank_desc" else "花色")
	_update_hand(store.run_state)

func _on_card_pressed(card_id: String) -> void:
	store.toggle_card(card_id)
	_update_hand(store.run_state)
	_update_player(store.run_state)
	_update_hand_levels(store.run_state)

func _on_reward_chosen(choice_id: String) -> void:
	store.choose_reward(choice_id)

func _status_label(status: String) -> String:
	match status:
		"in_battle":
			return "战斗中"
		"reward":
			return "奖励选择"
		"won":
			return "胜利"
		"lost":
			return "失败"
		_:
			return status

func _node_label(node_type: String) -> String:
	match node_type:
		"normal":
			return "普通节点"
		"elite":
			return "精英节点"
		"boss":
			return "Boss 节点"
		"merchant_campfire":
			return "营地节点"
		_:
			return node_type

func _build_settlement_announcement(line: String) -> String:
	if line.contains("防守成功") and line.contains("要不起"):
		var parts := line.split(" 要不起")
		if parts.size() > 0:
			return "%s 要不起！\n防守成功，伤害被完全化解。" % parts[0]
	if line.contains("承受") and line.contains("点伤害"):
		return line
	return ""

func _build_tempo_announcement(message: String) -> String:
	if message.ends_with("夺得牌权。"):
		if message.begins_with("你"):
			return "你夺得牌权！\n由你发起新的攻击。"
		return "敌人夺得牌权！\n敌人即将发起攻击。"
	if message.ends_with("连击成功。"):
		if message.begins_with("你"):
			return "乘胜追击！\n继续由你发起攻击。"
		return "敌人连击！\n敌人继续发起攻击。"
	return ""

func _announcement_duration() -> float:
	var speed := String(store.run_state.get("settings", {}).get("animation_speed", "normal"))
	return 1.0 if speed == "fast" else 1.7
