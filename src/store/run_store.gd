extends Node

signal state_changed(run_state)
signal banner_changed(message)
signal enemy_thinking_changed(thinking)
signal settings_open_changed(open)

var engine: GameEngine
var run_state: Dictionary = {}
var selected_ids: Array = []
var is_enemy_thinking := false
var banner := "准备开局。"
var settings_open := false

func _ready() -> void:
	_init_engine()

func _init_engine() -> void:
	engine = GameEngine.new()
	var snapshot = Persistence.load_snapshot()
	if snapshot != null:
		run_state = engine.restore(snapshot)
	else:
		run_state = engine.get_state()
	emit_signal("state_changed", run_state)
	emit_signal("banner_changed", banner)

func _event_to_banner(result: Dictionary) -> String:
	var events: Array = result.get("events", [])
	if events.is_empty():
		return ""
	return String(events[events.size() - 1].get("message", ""))

func _persist() -> void:
	Persistence.save_snapshot(engine.serialize())

func _set_state(result: Dictionary, keep_selection: bool = false) -> void:
	run_state = result.get("state", run_state)
	if not keep_selection:
		selected_ids = []
	banner = _event_to_banner(result)
	emit_signal("state_changed", run_state)
	emit_signal("banner_changed", banner)

func toggle_card(card_id: String) -> void:
	if String(run_state.get("status", "")) != "in_battle":
		return
	if String(run_state["combat"]["action_turn"]) != "player":
		return
	if selected_ids.has(card_id):
		selected_ids.erase(card_id)
	else:
		selected_ids.append(card_id)
	emit_signal("state_changed", run_state)

func clear_selection() -> void:
	selected_ids = []
	emit_signal("state_changed", run_state)

func start_new_run(seed: String = "") -> void:
	run_state = engine.start_run(seed)
	_persist()
	selected_ids = []
	banner = "新 Run 已开始。"
	is_enemy_thinking = false
	emit_signal("state_changed", run_state)
	emit_signal("banner_changed", banner)
	emit_signal("enemy_thinking_changed", is_enemy_thinking)

func play_selected() -> void:
	if selected_ids.is_empty():
		return
	var result := engine.play_cards("player", selected_ids)
	_persist()
	_set_state(result, not bool(result.get("ok", false)))

func pass_turn() -> void:
	var result := engine.pass_action("player")
	_persist()
	_set_state(result)

func _fallback_enemy_act(current_state: Dictionary) -> Dictionary:
	var target_eval = current_state["combat"]["current_play"]["eval"] if current_state["combat"]["current_play"] != null else null
	var valid_plays: Array = Rules.get_valid_plays(current_state["enemy"]["hand"], target_eval)
	if not valid_plays.is_empty():
		valid_plays.sort_custom(func(a, b): return int(a["eval"]["total_score"]) < int(b["eval"]["total_score"]))
		return engine.play_cards("enemy", _cards_to_ids(valid_plays[0]["cards"]))
	if current_state["combat"]["current_play"] != null:
		return engine.pass_action("enemy")
	if not (current_state["enemy"]["hand"] as Array).is_empty():
		return engine.play_cards("enemy", [String(current_state["enemy"]["hand"][0]["id"])])
	return engine.pass_action("enemy")

func enemy_act() -> void:
	if String(run_state.get("status", "")) != "in_battle":
		return
	if String(run_state["combat"]["action_turn"]) != "enemy":
		return

	var decision := AI.decide_enemy_action({
		"enemy_hand": run_state["enemy"]["hand"],
		"current_play": run_state["combat"]["current_play"],
		"round_owner": run_state["combat"]["round_owner"],
		"hp": {"enemy": run_state["enemy"]["hp"], "player": run_state["player"]["hp"]},
		"deck_info": {"hand_limit": Constants.get_hand_limit(), "enemy_deck_left": run_state["enemy"]["deck"].size()},
		"random_value": engine.consume_random(),
	})

	var result := engine.play_cards("enemy", decision.get("card_ids", [])) if String(decision.get("action", "pass")) == "play" else engine.pass_action("enemy")
	if not bool(result.get("ok", false)):
		result = _fallback_enemy_act(run_state)

	_persist()
	_set_state(result)

func choose_reward(reward_id: String) -> void:
	var result := engine.choose_reward(reward_id)
	_persist()
	_set_state(result)

func set_enemy_thinking(thinking: bool) -> void:
	is_enemy_thinking = thinking
	emit_signal("enemy_thinking_changed", is_enemy_thinking)

func set_volume(volume: float) -> void:
	run_state = engine.update_settings({"sfx_volume": volume})
	_persist()
	emit_signal("state_changed", run_state)

func set_animation_speed(speed: String) -> void:
	run_state = engine.update_settings({"animation_speed": speed})
	_persist()
	emit_signal("state_changed", run_state)

func toggle_settings(open: Variant = null) -> void:
	if open == null:
		settings_open = not settings_open
	else:
		settings_open = bool(open)
	emit_signal("settings_open_changed", settings_open)

func clear_progress() -> void:
	Persistence.clear_snapshot()
	engine = GameEngine.new()
	run_state = engine.get_state()
	_persist()
	selected_ids = []
	banner = "已清档并重新开始。"
	is_enemy_thinking = false
	emit_signal("state_changed", run_state)
	emit_signal("banner_changed", banner)
	emit_signal("enemy_thinking_changed", is_enemy_thinking)

func get_selected_hand_eval() -> Variant:
	var selected_cards: Array = []
	for card in run_state["player"]["hand"]:
		if selected_ids.has(String(card["id"])):
			selected_cards.append(card)
	var eval_result = Rules.evaluate_hand(selected_cards)
	if eval_result == null:
		return null
	return Rules.apply_hand_levels_to_eval(eval_result, run_state["hand_levels"])

func _cards_to_ids(cards: Array) -> Array:
	var ids: Array = []
	for card in cards:
		ids.append(String(card["id"]))
	return ids
