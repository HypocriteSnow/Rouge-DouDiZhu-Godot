class_name GameEngine
extends RefCounted

var state: Dictionary = {}

func _init(seed: String = ""):
	state = _make_initial_run(seed)

func _now_iso() -> String:
	return Time.get_datetime_string_from_system(true, true)

func _create_combat_state(owner: String = "player") -> Dictionary:
	return {
		"round_owner": owner,
		"action_turn": owner,
		"current_play": null,
		"trick_history": [],
		"log": ["战斗开始。由你先手发起攻势。"],
		"battle_damage_dealt": 0,
		"battle_turns": 0,
	}

func _push_log(logs: Array, message: String) -> Array:
	var next_logs: Array = logs.duplicate()
	next_logs.append(message)
	if next_logs.size() > 40:
		return next_logs.slice(next_logs.size() - 40, next_logs.size())
	return next_logs

func _deal_character(base: Dictionary, deck: Array, rng_state: int) -> Dictionary:
	var drawn := Cards.draw_to_limit({
		"hp": int(base["hp"]),
		"max_hp": int(base["max_hp"]),
		"hand": [],
		"deck": deck,
		"discard": [],
	}, Constants.get_hand_limit(), rng_state)
	return {"character": drawn["character"], "rng_state": int(drawn["rng_state"])}

func _round_to_nearest_ten(value: float) -> int:
	return int(round(value / 10.0) * 10.0)

func _clamp_int(value: int, min_value: int, max_value: int) -> int:
	return maxi(min_value, mini(max_value, value))

func _roll_enemy_hp(base_hp: int, rng_state: int) -> Dictionary:
	var cfg: Dictionary = Constants.get_config()["balance"]
	var variance := float(cfg["enemy_hp_variance"])
	var roll := RNG.random_int(rng_state, 1001)
	var ratio := 1.0 - variance + (float(roll["value"]) / 1000.0) * variance * 2.0
	var hp := maxi(10, _round_to_nearest_ten(float(base_hp) * ratio))
	return {"hp": hp, "rng_state": int(roll["rng_state"])}

func _build_enemy_for_battle(battle_index: int, total_battles: int) -> Dictionary:
	var node_type := Constants.get_node_type_for_battle_index(battle_index, total_battles)
	var table: Array = Constants.get_enemy_table()
	var template: Dictionary = table[0]
	for enemy in table:
		if String(enemy.get("node_type", "normal")) == node_type:
			template = enemy
			break
	var hp_base: Dictionary = Constants.get_config()["balance"]["enemy_hp_base"]
	return {
		"name": String(template.get("name", "未知敌人")),
		"max_hp": int(hp_base.get(node_type, 500)),
	}

func _create_battle_state(player_core: Dictionary, battle_index: int, total_battles: int, rng_state: int) -> Dictionary:
	var shuffled := Cards.shuffle_cards(Cards.create_full_deck(), rng_state)
	var split := Cards.split_deck(shuffled["cards"])

	var player_deal := _deal_character(player_core, split["player_deck"], int(shuffled["rng_state"]))
	var enemy_template := _build_enemy_for_battle(battle_index, total_battles)
	var enemy_hp_roll := _roll_enemy_hp(int(enemy_template["max_hp"]), int(player_deal["rng_state"]))
	var enemy_deal := _deal_character({"hp": enemy_hp_roll["hp"], "max_hp": enemy_hp_roll["hp"]}, split["enemy_deck"], int(enemy_hp_roll["rng_state"]))

	return {
		"player": player_deal["character"],
		"enemy": {
			"hp": int(enemy_deal["character"]["hp"]),
			"max_hp": int(enemy_deal["character"]["max_hp"]),
			"hand": enemy_deal["character"]["hand"],
			"deck": enemy_deal["character"]["deck"],
			"discard": enemy_deal["character"]["discard"],
			"name": String(enemy_template["name"]),
		},
		"combat": _create_combat_state("player"),
		"rng_state": int(enemy_deal["rng_state"]),
	}

func _clone_state(value: Dictionary) -> Dictionary:
	return value.duplicate(true)

func _normalize_hand_order(value: Dictionary) -> Dictionary:
	var next := _clone_state(value)
	next["player"]["hand"] = Cards.sort_cards_for_display(next["player"]["hand"], "rank_desc")
	next["enemy"]["hand"] = Cards.sort_cards_for_display(next["enemy"]["hand"], "rank_desc")
	return next

func _pick_random_unique(items: Array, count: int, rng_state: int) -> Dictionary:
	var pool: Array = items.duplicate()
	var picked: Array = []
	var state := int(rng_state)

	while not pool.is_empty() and picked.size() < count:
		var roll := RNG.random_int(state, pool.size())
		state = int(roll["rng_state"])
		picked.append(pool[int(roll["value"])])
		pool.remove_at(int(roll["value"]))

	return {"picked": picked, "rng_state": state}

func _make_initial_run(seed: String = "") -> Dictionary:
	var normalized_seed := seed.strip_edges()
	if normalized_seed.is_empty():
		normalized_seed = str(Time.get_unix_time_from_system())
	var start_rng := RNG.hash_seed(normalized_seed)
	var total_battles := Constants.get_run_node_sequence().size()
	var cfg: Dictionary = Constants.get_config()["balance"]

	var battle := _create_battle_state(
		{"hp": int(cfg["player_start_hp"]), "max_hp": int(cfg["player_start_hp"])} ,
		1,
		total_battles,
		start_rng,
	)

	return {
		"run_id": "run_%s_%d" % [normalized_seed, randi() % 10000],
		"seed": normalized_seed,
		"rng_state": int(battle["rng_state"]),
		"battle_index": 1,
		"total_battles": total_battles,
		"current_node_type": Constants.get_node_type_for_battle_index(1, total_battles),
		"status": "in_battle",
		"player": battle["player"],
		"enemy": battle["enemy"],
		"combat": battle["combat"],
		"progress": {
			"level": 1,
			"xp": 0,
			"xp_to_next": Constants.get_xp_to_next_level(1),
		},
		"hand_levels": Constants.get_default_hand_levels(),
		"owned_relics": [],
		"reward_queue": [],
		"active_reward_offer": null,
		"buffs": {
			"player_damage_mult": 1.0,
			"player_damage_flat": 0,
		},
		"settings": Constants.get_base_settings(),
		"stats": {
			"battles_won": 0,
			"total_damage_dealt": 0,
			"total_damage_taken": 0,
			"turns_played": 0,
		},
	}

func _result(ok: bool, events: Array) -> Dictionary:
	return {"ok": ok, "events": events, "state": _clone_state(state)}

func _fail(message: String) -> Dictionary:
	return _result(false, [{"type": "error", "message": message}])

func _make_offer_id(prefix: String, next_state: Dictionary) -> String:
	return "%s_%d_%d_%d" % [prefix, int(next_state["battle_index"]), int(next_state["progress"]["level"]), abs(int(next_state["rng_state"]) % 100000)]

func _roll_rarity(node_type: String, rng_state: int) -> Dictionary:
	var weights_cfg := Constants.get_drop_weights()
	var key := "normal" if node_type == "merchant_campfire" else node_type
	var weights: Dictionary = weights_cfg.get(key, weights_cfg["normal"])
	var total := int(weights["blue"]) + int(weights["purple"]) + int(weights["orange"])
	var roll := RNG.random_int(rng_state, total)
	var value := int(roll["value"])
	if value < int(weights["blue"]):
		return {"rarity": "blue", "rng_state": int(roll["rng_state"])}
	if value < int(weights["blue"]) + int(weights["purple"]):
		return {"rarity": "purple", "rng_state": int(roll["rng_state"])}
	return {"rarity": "orange", "rng_state": int(roll["rng_state"])}

func _pick_relic_by_rarity(rarity: String, selected_ids: Dictionary, rng_state: int) -> Dictionary:
	var pool: Array = []
	for relic in Constants.get_relic_pool():
		if String(relic["rarity"]) == rarity and not selected_ids.has(String(relic["id"])):
			pool.append(relic)
	if pool.is_empty():
		return {"relic": null, "rng_state": rng_state}
	var roll := RNG.random_int(rng_state, pool.size())
	return {"relic": pool[int(roll["value"])], "rng_state": int(roll["rng_state"])}

func _pick_any_relic(selected_ids: Dictionary, rng_state: int) -> Dictionary:
	var pool: Array = []
	for relic in Constants.get_relic_pool():
		if not selected_ids.has(String(relic["id"])):
			pool.append(relic)
	if pool.is_empty():
		return {"relic": null, "rng_state": rng_state}
	var roll := RNG.random_int(rng_state, pool.size())
	return {"relic": pool[int(roll["value"])], "rng_state": int(roll["rng_state"])}

func _build_relic_offer(next_state: Dictionary) -> Dictionary:
	var selected_ids := {}
	var picks: Array = []
	var rng := int(next_state["rng_state"])

	for _i in range(3):
		var rarity_roll := _roll_rarity(String(next_state["current_node_type"]), rng)
		rng = int(rarity_roll["rng_state"])
		var pick := _pick_relic_by_rarity(String(rarity_roll["rarity"]), selected_ids, rng)
		rng = int(pick["rng_state"])
		if pick["relic"] == null:
			pick = _pick_any_relic(selected_ids, rng)
			rng = int(pick["rng_state"])
		if pick["relic"] != null:
			picks.append(pick["relic"])
			selected_ids[String(pick["relic"]["id"])] = true

	if String(next_state["current_node_type"]) == "elite":
		var has_purple_or_better := false
		for relic in picks:
			var rarity := String(relic["rarity"])
			if rarity == "purple" or rarity == "orange":
				has_purple_or_better = true
				break
		if not has_purple_or_better and not picks.is_empty():
			var candidate: Array = []
			for relic in Constants.get_relic_pool():
				if (String(relic["rarity"]) == "purple" or String(relic["rarity"]) == "orange") and not selected_ids.has(String(relic["id"])):
					candidate.append(relic)
			if not candidate.is_empty():
				var slot_roll := RNG.random_int(rng, picks.size())
				rng = int(slot_roll["rng_state"])
				var cand_roll := RNG.random_int(rng, candidate.size())
				rng = int(cand_roll["rng_state"])
				picks[int(slot_roll["value"])] = candidate[int(cand_roll["value"])]

	if String(next_state["current_node_type"]) == "boss":
		var has_orange := false
		for relic in picks:
			if String(relic["rarity"]) == "orange":
				has_orange = true
				break
		if not has_orange and not picks.is_empty():
			var orange_candidates: Array = []
			for relic in Constants.get_relic_pool():
				if String(relic["rarity"]) == "orange" and not selected_ids.has(String(relic["id"])):
					orange_candidates.append(relic)
			if not orange_candidates.is_empty():
				var slot_roll2 := RNG.random_int(rng, picks.size())
				rng = int(slot_roll2["rng_state"])
				var cand_roll2 := RNG.random_int(rng, orange_candidates.size())
				rng = int(cand_roll2["rng_state"])
				picks[int(slot_roll2["value"])] = orange_candidates[int(cand_roll2["value"])]

	next_state["rng_state"] = rng

	var choices: Array = []
	for relic in picks:
		choices.append({
			"id": "%s_%d" % [String(relic["id"]), abs(int(next_state["rng_state"]) % 10000)],
			"type": "relic_pick",
			"title": String(relic["name"]),
			"description": String(relic["description"]),
			"relic_id": String(relic["id"]),
		})

	return {
		"id": _make_offer_id("relic", next_state),
		"offer_type": "relic_pick",
		"title": "随机藏品",
		"subtitle": "从三件藏品中选择一件加入本局背包。",
		"choices": choices,
	}

func _build_hand_upgrade_offer(next_state: Dictionary) -> Dictionary:
	var upgradable: Array = []
	for hand_type in next_state["hand_levels"].keys():
		if int(next_state["hand_levels"][hand_type]) < Constants.get_hand_level_max():
			upgradable.append(String(hand_type))

	if upgradable.is_empty():
		return {
			"id": _make_offer_id("hand_xp", next_state),
			"offer_type": "hand_upgrade",
			"title": "牌型成长包",
			"subtitle": "全部牌型已满级，改为经验补偿。",
			"choices": [
				{"id": "xp_bonus_80_%d" % abs(int(next_state["rng_state"]) % 10000), "type": "xp_bonus", "title": "经验补偿 +80", "description": "已满级占位奖励。", "xp_gain": 80},
				{"id": "xp_bonus_120_%d" % abs(int(next_state["rng_state"]) % 10000), "type": "xp_bonus", "title": "经验补偿 +120", "description": "已满级占位奖励。", "xp_gain": 120},
				{"id": "xp_bonus_160_%d" % abs(int(next_state["rng_state"]) % 10000), "type": "xp_bonus", "title": "经验补偿 +160", "description": "已满级占位奖励。", "xp_gain": 160},
			],
		}

	var pick_count := mini(3, upgradable.size())
	var picked := _pick_random_unique(upgradable, pick_count, int(next_state["rng_state"]))
	next_state["rng_state"] = int(picked["rng_state"])
	var hand_stats := Constants.get_hand_stats()

	var choices: Array = []
	for hand_type in picked["picked"]:
		choices.append({
			"id": "hand_up_%s_%d" % [String(hand_type), abs(int(next_state["rng_state"]) % 10000)],
			"type": "hand_upgrade",
			"title": "%s +1" % String(hand_stats[String(hand_type)]["name"]),
			"description": "提升该牌型的底注与倍率成长。",
			"hand_type": String(hand_type),
			"delta_level": 1,
		})

	while choices.size() < 3:
		choices.append({
			"id": "hand_wild_%d_%d" % [choices.size(), abs(int(next_state["rng_state"]) % 10000)],
			"type": "hand_wildcard",
			"title": "通配升级 +1",
			"description": "随机一个未满级牌型提升 1 级。",
			"delta_level": 1,
		})

	return {
		"id": _make_offer_id("hand", next_state),
		"offer_type": "hand_upgrade",
		"title": "牌型成长包",
		"subtitle": "从三张成长卡中选择一张。",
		"choices": choices,
	}

func _queue_level_reward_offers(next_state: Dictionary) -> void:
	next_state["reward_queue"].append(_build_hand_upgrade_offer(next_state))
	next_state["reward_queue"].append(_build_relic_offer(next_state))

func _grant_xp(next_state: Dictionary, xp_gain: int) -> int:
	if xp_gain <= 0:
		return 0
	next_state["progress"]["xp"] = int(next_state["progress"]["xp"]) + xp_gain

	var levels_gained := 0
	while int(next_state["progress"]["xp"]) >= int(next_state["progress"]["xp_to_next"]):
		next_state["progress"]["xp"] = int(next_state["progress"]["xp"]) - int(next_state["progress"]["xp_to_next"])
		next_state["progress"]["level"] = int(next_state["progress"]["level"]) + 1
		next_state["progress"]["xp_to_next"] = Constants.get_xp_to_next_level(int(next_state["progress"]["level"]))
		levels_gained += 1
		_queue_level_reward_offers(next_state)

	return levels_gained

func _start_reward_flow_or_advance(next_state: Dictionary) -> void:
	if not (next_state["reward_queue"] as Array).is_empty():
		next_state["active_reward_offer"] = next_state["reward_queue"].pop_front()
		next_state["status"] = "reward"
		return

	next_state["active_reward_offer"] = null

	if int(next_state["battle_index"]) >= int(next_state["total_battles"]):
		next_state["status"] = "won"
		return

	var battle_index := int(next_state["battle_index"]) + 1
	var battle := _create_battle_state(
		{"hp": int(next_state["player"]["hp"]), "max_hp": int(next_state["player"]["max_hp"])},
		battle_index,
		int(next_state["total_battles"]),
		int(next_state["rng_state"]),
	)

	next_state["battle_index"] = battle_index
	next_state["current_node_type"] = Constants.get_node_type_for_battle_index(battle_index, int(next_state["total_battles"]))
	next_state["status"] = "in_battle"
	next_state["player"] = battle["player"]
	next_state["enemy"] = battle["enemy"]
	next_state["combat"] = battle["combat"]
	next_state["rng_state"] = int(battle["rng_state"])

func _evaluate_battle_score(next_state: Dictionary) -> Dictionary:
	var cfg: Dictionary = Constants.get_config()["balance"]
	var score_cfg: Dictionary = cfg["battle_score"]
	var node_bonus: Dictionary = cfg["node_tier_score_bonus"]
	var node_key := "normal" if String(next_state["current_node_type"]) == "merchant_campfire" else String(next_state["current_node_type"])

	var damage_part := minf(float(score_cfg["damage_cap"]), float(next_state["combat"]["battle_damage_dealt"]) * float(score_cfg["damage_scale"]))
	var hp_part: float = round((float(next_state["player"]["hp"]) / maxf(1.0, float(next_state["player"]["max_hp"]))) * float(score_cfg["hp_weight"]))
	var tempo_part := maxf(0.0, float(score_cfg["tempo_base"]) - float(next_state["combat"]["battle_turns"]) * float(score_cfg["tempo_step"]))
	var win_part := float(score_cfg["win_bonus"])
	var tier_part := float(node_bonus.get(node_key, 0))

	var battle_score := int(floor(damage_part + hp_part + tempo_part + win_part + tier_part))
	var xp_gain := maxi(int(score_cfg["xp_min"]), int(floor(float(battle_score) / float(score_cfg["xp_divisor"]))))
	return {"score": battle_score, "xp_gain": xp_gain}

func _apply_reward_choice(next_state: Dictionary, choice: Dictionary) -> void:
	var choice_type := String(choice["type"])
	if choice_type == "hand_upgrade":
		var hand_type := String(choice["hand_type"])
		next_state["hand_levels"][hand_type] = mini(Constants.get_hand_level_max(), int(next_state["hand_levels"][hand_type]) + int(choice["delta_level"]))
		return

	if choice_type == "hand_wildcard":
		var upgradable: Array = []
		for hand_type in next_state["hand_levels"].keys():
			if int(next_state["hand_levels"][hand_type]) < Constants.get_hand_level_max():
				upgradable.append(String(hand_type))
		if not upgradable.is_empty():
			var roll := RNG.random_int(int(next_state["rng_state"]), upgradable.size())
			next_state["rng_state"] = int(roll["rng_state"])
			var selected_type := String(upgradable[int(roll["value"])])
			next_state["hand_levels"][selected_type] = mini(Constants.get_hand_level_max(), int(next_state["hand_levels"][selected_type]) + int(choice["delta_level"]))
		return

	if choice_type == "xp_bonus":
		_grant_xp(next_state, int(choice["xp_gain"]))
		return

	if choice_type == "relic_pick":
		for relic in Constants.get_relic_pool():
			if String(relic["id"]) == String(choice["relic_id"]):
				next_state["owned_relics"].append({
					"id": relic["id"],
					"name": relic["name"],
					"rarity": relic["rarity"],
					"description": relic["description"],
					"effect_type": relic["effect_type"],
				})
				return

func get_state() -> Dictionary:
	return _clone_state(state)

func consume_random() -> float:
	var roll := RNG.next_random(int(state["rng_state"]))
	state["rng_state"] = int(roll["rng_state"])
	return float(roll["value"])

func start_run(seed: String = "") -> Dictionary:
	state = _make_initial_run(seed)
	return get_state()

func play_cards(actor_id: String, card_ids: Array) -> Dictionary:
	if String(state["status"]) != "in_battle":
		return _fail("当前不在战斗阶段。")
	if String(state["combat"]["action_turn"]) != actor_id:
		return _fail("还没轮到该角色行动。")
	if card_ids.is_empty():
		return _fail("请选择要打出的牌。")

	var next_state := _clone_state(state)
	var actor: Dictionary = next_state["player"] if actor_id == "player" else next_state["enemy"]
	var played_cards: Array = Cards.pick_cards_by_ids(actor["hand"], card_ids)
	if played_cards.size() != card_ids.size():
		return _fail("选择的牌不完整或已失效。")

	if next_state["combat"]["current_play"] == null and actor_id != String(next_state["combat"]["round_owner"]):
		return _fail("当前不是你的发起回合。")

	var hand_eval = Rules.evaluate_hand(played_cards)
	if hand_eval == null:
		return _fail("所选牌不是合法牌型。")

	if next_state["combat"]["current_play"] != null and not Rules.can_beat(hand_eval, next_state["combat"]["current_play"]["eval"]):
		return _fail("这手牌无法压制当前牌面。")

	var output_eval: Dictionary = Rules.apply_hand_levels_to_eval(hand_eval, next_state["hand_levels"]) if actor_id == "player" else hand_eval
	var play_record := {"by": actor_id, "cards": played_cards, "eval": output_eval}

	actor["hand"] = Cards.remove_cards_by_ids(actor["hand"], card_ids)
	actor["discard"].append_array(played_cards)

	next_state["combat"]["current_play"] = play_record
	next_state["combat"]["trick_history"].append(play_record)
	next_state["combat"]["action_turn"] = "enemy" if actor_id == "player" else "player"
	next_state["combat"]["battle_turns"] = int(next_state["combat"]["battle_turns"]) + 1
	next_state["combat"]["log"] = _push_log(next_state["combat"]["log"], "%s 打出 %s。" % ["你" if actor_id == "player" else String(next_state["enemy"]["name"]), String(output_eval["name"])] )
	next_state["stats"]["turns_played"] = int(next_state["stats"]["turns_played"]) + 1

	state = next_state
	return _result(true, [{"type": "combat", "message": "%s 已出牌。" % String(output_eval["name"])}])

func pass_action(actor_id: String) -> Dictionary:
	if String(state["status"]) != "in_battle":
		return _fail("当前不在战斗阶段。")
	if String(state["combat"]["action_turn"]) != actor_id:
		return _fail("还没轮到该角色行动。")
	if state["combat"]["current_play"] == null:
		return _fail("当前没有可放弃的对局。")

	var next_state := _clone_state(state)
	var current_play: Dictionary = next_state["combat"]["current_play"]
	var winner := "enemy" if actor_id == "player" else "player"
	var is_defense_success := winner != String(next_state["combat"]["round_owner"])
	var current_eval: Dictionary = current_play["eval"]

	var damage := int(current_eval["total_score"])
	if not is_defense_success and winner == "player":
		damage = int(floor(float(damage) * float(next_state["buffs"]["player_damage_mult"]) + float(next_state["buffs"]["player_damage_flat"])))
	elif not is_defense_success and winner == "enemy":
		var cfg: Dictionary = Constants.get_config()["balance"]
		var node_type := "normal" if String(next_state["current_node_type"]) == "merchant_campfire" else String(next_state["current_node_type"])
		var scaled := int(floor(float(damage) * float(cfg["enemy_damage_scale"].get(node_type, 0.5))))
		damage = _clamp_int(scaled, int(cfg["enemy_damage_clamp_min"].get(node_type, 1)), int(cfg["enemy_damage_clamp_max"].get(node_type, 999999)))

	if is_defense_success:
		next_state["combat"]["log"] = _push_log(next_state["combat"]["log"], "%s 要不起。%s 防守成功。" % ["你" if actor_id == "player" else String(next_state["enemy"]["name"]), "你" if winner == "player" else String(next_state["enemy"]["name"])] )
	else:
		if winner == "player":
			next_state["enemy"]["hp"] = maxi(0, int(next_state["enemy"]["hp"]) - damage)
			next_state["stats"]["total_damage_dealt"] = int(next_state["stats"]["total_damage_dealt"]) + damage
			next_state["combat"]["battle_damage_dealt"] = int(next_state["combat"]["battle_damage_dealt"]) + damage
		else:
			next_state["player"]["hp"] = maxi(0, int(next_state["player"]["hp"]) - damage)
			next_state["stats"]["total_damage_taken"] = int(next_state["stats"]["total_damage_taken"]) + damage
		next_state["combat"]["log"] = _push_log(next_state["combat"]["log"], "%s 要不起，承受 %d 点伤害。" % ["你" if actor_id == "player" else String(next_state["enemy"]["name"]), damage])

	var battle_ended := int(next_state["player"]["hp"]) <= 0 or int(next_state["enemy"]["hp"]) <= 0
	if battle_ended:
		next_state["combat"]["current_play"] = null
		next_state["combat"]["trick_history"] = []
		next_state["reward_queue"] = []
		next_state["active_reward_offer"] = null

		if int(next_state["player"]["hp"]) <= 0:
			next_state["status"] = "lost"
			next_state["combat"]["log"] = _push_log(next_state["combat"]["log"], "你倒下了，本次 Run 结束。")
			state = next_state
			return _result(true, [{"type": "combat", "message": "战斗已结算。"}])

		next_state["stats"]["battles_won"] = int(next_state["stats"]["battles_won"]) + 1
		var score := _evaluate_battle_score(next_state)
		var level_ups := _grant_xp(next_state, int(score["xp_gain"]))
		next_state["combat"]["log"] = _push_log(next_state["combat"]["log"], "战斗评分 %d，获得 %d 经验。" % [int(score["score"]), int(score["xp_gain"])])
		if level_ups > 0:
			next_state["combat"]["log"] = _push_log(next_state["combat"]["log"], "本场共提升 %d 级，解锁成长奖励。" % level_ups)

		_start_reward_flow_or_advance(next_state)

		if String(next_state["status"]) == "won":
			next_state["combat"]["log"] = _push_log(next_state["combat"]["log"], "Boss 已击败，你赢下了本次 Run。")
		elif String(next_state["status"]) == "reward":
			next_state["combat"]["log"] = _push_log(next_state["combat"]["log"], "升级奖励已就绪，请选择。")

		state = next_state
		return _result(true, [{"type": "combat", "message": "战斗已结算。"}])

	var draw_player := Cards.draw_to_limit(next_state["player"], Constants.get_hand_limit(), int(next_state["rng_state"]))
	next_state["player"] = draw_player["character"]
	var draw_enemy := Cards.draw_to_limit(next_state["enemy"], Constants.get_hand_limit(), int(draw_player["rng_state"]))
	next_state["enemy"] = draw_enemy["character"]
	next_state["enemy"]["name"] = state["enemy"]["name"]
	next_state["rng_state"] = int(draw_enemy["rng_state"])

	next_state["combat"]["round_owner"] = winner
	next_state["combat"]["action_turn"] = winner
	next_state["combat"]["current_play"] = null
	next_state["combat"]["trick_history"] = []

	state = next_state
	var winner_name := "你" if winner == "player" else String(next_state["enemy"]["name"])
	var message := "%s 夺得牌权。" % winner_name if is_defense_success else "%s 连击成功。" % winner_name
	return _result(true, [{"type": "combat", "message": message}])

func choose_reward(choice_id: String) -> Dictionary:
	if String(state["status"]) != "reward":
		return _fail("当前没有可选奖励。")
	if state["active_reward_offer"] == null:
		return _fail("当前奖励为空。")

	var next_state := _clone_state(state)
	var active_offer: Dictionary = next_state["active_reward_offer"]
	var selected_choice = null
	for choice in active_offer["choices"]:
		if String(choice["id"]) == choice_id:
			selected_choice = choice
			break
	if selected_choice == null:
		return _fail("奖励不存在。")

	_apply_reward_choice(next_state, selected_choice)

	next_state["active_reward_offer"] = null
	if not (next_state["reward_queue"] as Array).is_empty():
		next_state["active_reward_offer"] = next_state["reward_queue"].pop_front()
		next_state["status"] = "reward"
	else:
		next_state["status"] = "won" if int(next_state["battle_index"]) >= int(next_state["total_battles"]) else "in_battle"
		if String(next_state["status"]) == "in_battle":
			_start_reward_flow_or_advance(next_state)

	state = next_state
	return _result(true, [{"type": "reward", "message": "奖励已选择。"}])

func next_battle() -> Dictionary:
	if String(state["status"]) != "reward":
		return _fail("当前不在下一战准备阶段。")
	if state["active_reward_offer"] != null or not (state["reward_queue"] as Array).is_empty():
		return _fail("仍有奖励待选择。")
	if int(state["battle_index"]) >= int(state["total_battles"]):
		return _fail("当前已是最终战。")

	var next_state := _clone_state(state)
	_start_reward_flow_or_advance(next_state)
	state = next_state
	return _result(true, [{"type": "system", "message": "进入第 %d / %d 战。" % [int(next_state["battle_index"]), int(next_state["total_battles"])]}])

func serialize() -> Dictionary:
	return {
		"version": Constants.get_save_version(),
		"saved_at": _now_iso(),
		"run_state": _clone_state(state),
	}

func restore(snapshot: Dictionary) -> Dictionary:
	if int(snapshot.get("version", -1)) != Constants.get_save_version() or not snapshot.has("run_state"):
		state = _make_initial_run("")
		return get_state()
	state = _normalize_hand_order(_clone_state(snapshot["run_state"]))
	return get_state()

func update_settings(partial: Dictionary) -> Dictionary:
	var next_state := _clone_state(state)
	for key in partial.keys():
		next_state["settings"][key] = partial[key]
	state = next_state
	return get_state()

func get_rewards() -> Array:
	var rewards: Array = []
	if state["active_reward_offer"] != null:
		rewards.append(state["active_reward_offer"])
	rewards.append_array(state["reward_queue"])
	return rewards
