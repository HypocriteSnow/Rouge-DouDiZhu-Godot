extends SceneTree

const Constants = preload("res://src/engine/constants.gd")
const Cards = preload("res://src/engine/cards.gd")
const Rules = preload("res://src/engine/rules.gd")
const AI = preload("res://src/engine/ai.gd")
const GameEngineScript = preload("res://src/engine/game_engine.gd")

var failures := 0

func _init() -> void:
	run_all_tests()
	var report := FileAccess.open("user://test_report.txt", FileAccess.WRITE)
	if report != null:
		report.store_string("failures=%d" % failures)
	if failures > 0:
		push_error("Tests failed: %d" % failures)
		quit(1)
	else:
		print("All tests passed")
		quit(0)

func run_all_tests() -> void:
	test_scenes_load()
	test_card_view_pre_ready_set_card()
	test_rules_recognition()
	test_can_beat_bomb_rocket()
	test_hand_level_growth()
	test_fixed_node_sequence()
	test_enemy_hp_variance()
	test_enemy_damage_clamp()
	test_reward_guarantees()
	test_enemy_turn_no_stall()

func assert_true(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func assert_eq(actual, expected, message: String) -> void:
	if actual != expected:
		failures += 1
		push_error("%s (actual=%s expected=%s)" % [message, str(actual), str(expected)])

func test_scenes_load() -> void:
	var scene_paths := [
		"res://src/ui/GameApp.tscn",
		"res://src/ui/components/CardView.tscn",
		"res://src/ui/components/RewardFlowPanel.tscn",
	]
	for scene_path in scene_paths:
		var packed := load(scene_path)
		assert_true(packed != null, "scene should load: %s" % scene_path)

func test_card_view_pre_ready_set_card() -> void:
	var packed = load("res://src/ui/components/CardView.tscn")
	assert_true(packed != null, "card view scene should load")
	if packed == null:
		return

	var card_view = packed.instantiate()
	var host := Control.new()
	get_root().add_child(host)

	card_view.set_card(card("ui_card", "9", "H"))
	host.add_child(card_view)

	assert_true(card_view.is_node_ready(), "card view should be ready after being attached")
	var top_rank: Label = card_view.get_node_or_null("Margin/TopLeft/TopRank")
	assert_true(top_rank != null, "card view top rank node should exist")
	if top_rank != null:
		assert_eq(top_rank.text, "9", "set_card before ready should still update rank label")

	var top_suit: Label = card_view.get_node_or_null("Margin/TopLeft/TopSuit")
	assert_true(top_suit != null, "card view top suit node should exist")
	if top_suit != null:
		assert_eq(top_suit.text, "♥", "set_card should update suit symbol")

	host.queue_free()

func card(id: String, rank: String, suit: String = "S") -> Dictionary:
	return {
		"id": id,
		"rank": rank,
		"suit": suit,
		"weight": Cards.get_rank_weight(rank),
		"chips": Cards.get_chip_value(rank),
	}

func snapshot_from_state(state: Dictionary) -> Dictionary:
	return {
		"version": Constants.get_save_version(),
		"saved_at": Time.get_datetime_string_from_system(true, true),
		"run_state": state,
	}

func test_rules_recognition() -> void:
	var straight = Rules.evaluate_hand([card("1", "6"), card("2", "7"), card("3", "8"), card("4", "9"), card("5", "10")])
	var pairs = Rules.evaluate_hand([card("6", "4", "S"), card("7", "4", "H"), card("8", "5", "S"), card("9", "5", "H"), card("10", "6", "S"), card("11", "6", "H")])
	assert_eq(straight["type"], "straight", "straight should be recognized")
	assert_eq(straight["signature"], "straight:5", "straight signature should match")
	assert_eq(pairs["type"], "consecutive_pairs", "consecutive pairs should be recognized")

func test_can_beat_bomb_rocket() -> void:
	var pair_a = Rules.evaluate_hand([card("1", "A"), card("2", "A", "H")])
	var bomb_4 = Rules.evaluate_hand([card("3", "4"), card("4", "4", "H"), card("5", "4", "C"), card("6", "4", "D")])
	var rocket = Rules.evaluate_hand([card("7", "BJ", "J"), card("8", "RJ", "J")])
	assert_true(Rules.can_beat(bomb_4, pair_a), "bomb should beat non-bomb")
	assert_true(Rules.can_beat(rocket, bomb_4), "rocket should beat bomb")

func test_hand_level_growth() -> void:
	var eval_result = Rules.evaluate_hand([card("h1", "A")])
	var leveled = Rules.apply_hand_level_to_eval(eval_result, 5)
	var base_stats = Constants.get_hand_stats()["single"]
	var growth = Constants.get_hand_growth()["single"]
	var expected_base = int(base_stats["base_chips"]) + 4 * int(growth["chips_inc"])
	assert_eq(leveled["base_chips"], expected_base, "hand level base chips should scale")

func test_fixed_node_sequence() -> void:
	var engine = GameEngineScript.new("sequence_seed")
	var state = engine.get_state()
	assert_eq(state["battle_index"], 1, "battle starts at 1")
	assert_eq(state["current_node_type"], "normal", "battle 1 should be normal")

	state["status"] = "reward"
	state["active_reward_offer"] = null
	state["reward_queue"] = []
	engine.restore(snapshot_from_state(state))
	var moved = engine.next_battle()
	assert_true(moved["ok"], "should move to battle 2")
	assert_eq(moved["state"]["current_node_type"], "elite", "battle 2 should be elite")

func test_enemy_hp_variance() -> void:
	var base = Constants.get_config()["balance"]["enemy_hp_base"]
	var variance = float(Constants.get_config()["balance"]["enemy_hp_variance"])
	for i in range(12):
		var engine = GameEngineScript.new("hp_seed_%d" % i)
		var state = engine.get_state()
		var hp = int(state["enemy"]["max_hp"])
		var min_hp = int(round(float(base["normal"]) * (1.0 - variance) / 10.0) * 10.0)
		var max_hp = int(round(float(base["normal"]) * (1.0 + variance) / 10.0) * 10.0)
		assert_true(hp >= min_hp and hp <= max_hp, "enemy hp should be inside ±5% range")

func test_enemy_damage_clamp() -> void:
	var engine = GameEngineScript.new("enemy_damage_seed")
	var state = engine.get_state()
	var high_cards = [card("bj", "BJ", "J"), card("rj", "RJ", "J")]
	var high_eval = Rules.evaluate_hand(high_cards)
	state["status"] = "in_battle"
	state["current_node_type"] = "boss"
	state["player"]["hp"] = 1000
	state["player"]["max_hp"] = 1000
	state["combat"]["round_owner"] = "enemy"
	state["combat"]["action_turn"] = "player"
	state["combat"]["current_play"] = {"by": "enemy", "cards": high_cards, "eval": high_eval}
	state["combat"]["trick_history"] = []
	state["combat"]["log"] = []
	engine.restore(snapshot_from_state(state))
	var result = engine.pass_action("player")
	var damage = 1000 - int(result["state"]["player"]["hp"])
	assert_eq(damage, int(Constants.get_config()["balance"]["enemy_damage_clamp_max"]["boss"]), "boss damage should clamp to max")

func test_reward_guarantees() -> void:
	var engine = GameEngineScript.new("elite_drop_seed")
	var state = engine.get_state()
	state["status"] = "in_battle"
	state["current_node_type"] = "elite"
	state["player"]["hp"] = 1200
	state["player"]["max_hp"] = 1200
	state["enemy"]["hp"] = 20
	state["combat"]["round_owner"] = "player"
	state["combat"]["action_turn"] = "enemy"
	var attack_cards = [card("atk_1", "A")]
	state["combat"]["current_play"] = {"by": "player", "cards": attack_cards, "eval": Rules.evaluate_hand(attack_cards)}
	state["reward_queue"] = []
	state["active_reward_offer"] = null
	engine.restore(snapshot_from_state(state))
	var result = engine.pass_action("enemy")
	assert_true(result["ok"], "battle resolution should succeed")
	var offers: Array = result["state"]["reward_queue"].duplicate(true)
	if result["state"]["active_reward_offer"] != null:
		offers.push_front(result["state"]["active_reward_offer"])
	var relic_offer = null
	for offer in offers:
		if String(offer["offer_type"]) == "relic_pick":
			relic_offer = offer
			break
	assert_true(relic_offer != null, "elite reward should contain relic offer")
	if relic_offer != null:
		var has_purple_or_better := false
		for choice in relic_offer["choices"]:
			var id := String(choice["relic_id"])
			for relic in Constants.get_relic_pool():
				if String(relic["id"]) == id:
					var rarity := String(relic["rarity"])
					if rarity == "purple" or rarity == "orange":
						has_purple_or_better = true
					break
		assert_true(has_purple_or_better, "elite relic offer should include purple or orange")

func test_enemy_turn_no_stall() -> void:
	for run in range(6):
		var engine = GameEngineScript.new("flow_seed_%d" % run)
		var steps := 0
		while steps < 480:
			var state = engine.get_state()
			if String(state["status"]) == "won" or String(state["status"]) == "lost":
				break

			var result: Dictionary
			if String(state["status"]) == "reward":
				result = engine.choose_reward(String(state["active_reward_offer"]["choices"][0]["id"]))
			elif String(state["combat"]["action_turn"]) == "enemy":
				var decision = AI.decide_enemy_action({
					"enemy_hand": state["enemy"]["hand"],
					"current_play": state["combat"]["current_play"],
					"round_owner": state["combat"]["round_owner"],
					"hp": {"enemy": state["enemy"]["hp"], "player": state["player"]["hp"]},
					"deck_info": {"hand_limit": Constants.get_hand_limit(), "enemy_deck_left": state["enemy"]["deck"].size()},
				})
				result = engine.play_cards("enemy", decision.get("card_ids", [])) if String(decision.get("action", "pass")) == "play" else engine.pass_action("enemy")
				if not bool(result.get("ok", false)):
					result = _play_lowest_valid(engine, state, "enemy")
			else:
				result = _play_lowest_valid(engine, state, "player")

			assert_true(bool(result.get("ok", false)), "auto flow should not stall")
			steps += 1

func _play_lowest_valid(engine, state: Dictionary, actor: String) -> Dictionary:
	var hand: Array = state["player"]["hand"] if actor == "player" else state["enemy"]["hand"]
	var valid = Rules.get_valid_plays(hand, state["combat"]["current_play"]["eval"] if state["combat"]["current_play"] != null else null)
	if not valid.is_empty():
		valid.sort_custom(func(a, b): return int(a["eval"]["total_score"]) < int(b["eval"]["total_score"]))
		var ids: Array = []
		for c in valid[0]["cards"]:
			ids.append(String(c["id"]))
		return engine.play_cards(actor, ids)
	if state["combat"]["current_play"] != null:
		return engine.pass_action(actor)
	if not hand.is_empty():
		return engine.play_cards(actor, [String(hand[0]["id"])])
	return engine.pass_action(actor)
