class_name Rules
extends RefCounted

static func evaluate_hand(cards: Array) -> Variant:
	if cards.is_empty():
		return null

	var sorted: Array = cards.duplicate(true)
	sorted.sort_custom(func(a, b): return int(a["weight"]) < int(b["weight"]))
	var len := sorted.size()
	var groups := _build_groups(sorted)

	if len == 2 and int(sorted[0]["weight"]) == 16 and int(sorted[1]["weight"]) == 17:
		return _build_eval("rocket", cards, 17, "rocket")

	if len == 4 and int(groups[0]["count"]) == 4:
		return _build_eval("bomb", cards, int(groups[0]["weight"]), "bomb")

	if len == 1:
		return _build_eval("single", cards, int(groups[0]["weight"]), "single")
	if len == 2 and int(groups[0]["count"]) == 2:
		return _build_eval("pair", cards, int(groups[0]["weight"]), "pair")
	if len == 3 and int(groups[0]["count"]) == 3:
		return _build_eval("triple", cards, int(groups[0]["weight"]), "triple")
	if len == 4 and int(groups[0]["count"]) == 3:
		return _build_eval("three_one", cards, int(groups[0]["weight"]), "three_one")
	if len == 5 and int(groups[0]["count"]) == 3 and int(groups[1]["count"]) == 2:
		return _build_eval("three_pair", cards, int(groups[0]["weight"]), "three_pair")

	if len >= 5 and groups.size() == len and int(groups[0]["count"]) == 1 and int(sorted[len - 1]["weight"]) <= 14:
		var weights: Array = []
		for card in sorted:
			weights.append(int(card["weight"]))
		if _is_consecutive(weights):
			return _build_eval("straight", cards, int(weights[weights.size() - 1]), "straight:%d" % len)

	if len >= 6 and len % 2 == 0 and groups.size() == len / 2:
		var is_pairs := true
		for group in groups:
			if int(group["count"]) != 2:
				is_pairs = false
				break
		if is_pairs:
			var pair_weights: Array = []
			for group in groups:
				pair_weights.append(int(group["weight"]))
			pair_weights.sort()
			if int(pair_weights[pair_weights.size() - 1]) <= 14 and _is_consecutive(pair_weights):
				return _build_eval("consecutive_pairs", cards, int(pair_weights[pair_weights.size() - 1]), "consecutive_pairs:%d" % len)

	if len == 6 and int(groups[0]["count"]) == 4:
		return _build_eval("four_two", cards, int(groups[0]["weight"]), "four_two:6")

	if len == 8 and int(groups[0]["count"]) == 4 and groups.size() == 3 and int(groups[1]["count"]) == 2 and int(groups[2]["count"]) == 2:
		return _build_eval("four_two", cards, int(groups[0]["weight"]), "four_two:8")

	return _detect_airplane(cards, groups)

static func apply_hand_level_to_eval(eval_result: Dictionary, level: int) -> Dictionary:
	var stats := Constants.get_leveled_hand_stats(String(eval_result["type"]), level)
	var result := eval_result.duplicate(true)
	result["name"] = stats["name"]
	result["base_chips"] = int(stats["base_chips"])
	result["mult"] = float(stats["mult"])
	result["total_score"] = int(floor((float(result["base_chips"]) + float(result["card_chips"])) * float(result["mult"])))
	return result

static func apply_hand_levels_to_eval(eval_result: Dictionary, levels: Dictionary) -> Dictionary:
	var hand_type := String(eval_result["type"])
	var level := int(levels.get(hand_type, 1))
	return apply_hand_level_to_eval(eval_result, level)

static func can_beat(play_eval: Dictionary, target_eval: Dictionary) -> bool:
	if String(play_eval["type"]) == "rocket":
		return true
	if String(target_eval["type"]) == "rocket":
		return false

	if String(play_eval["type"]) == "bomb":
		if String(target_eval["type"]) == "bomb":
			return int(play_eval["value"]) > int(target_eval["value"])
		return true

	if String(target_eval["type"]) == "bomb":
		return false

	if String(play_eval["type"]) != String(target_eval["type"]):
		return false
	if String(play_eval["signature"]) != String(target_eval["signature"]):
		return false

	return int(play_eval["value"]) > int(target_eval["value"])

static func get_valid_plays(hand_cards: Array, target_eval: Variant = null) -> Array:
	var valid_plays: Array = []
	var n := hand_cards.size()
	var cap := 1 << n

	for mask in range(1, cap):
		var combo: Array = []
		for i in range(n):
			if mask & (1 << i):
				combo.append(hand_cards[i])
		var evaluation = evaluate_hand(combo)
		if evaluation == null:
			continue
		if target_eval != null and not can_beat(evaluation, target_eval):
			continue
		valid_plays.append({"cards": combo, "eval": evaluation})

	return valid_plays

static func _build_eval(hand_type: String, cards: Array, value: int, signature: String, extra: Dictionary = {}) -> Dictionary:
	var hand_stats := Constants.get_hand_stats()
	var stats: Dictionary = hand_stats.get(hand_type, hand_stats["single"])
	var card_chips := 0
	for card in cards:
		card_chips += int(card["chips"])
	var base_chips := int(stats.get("base_chips", 0))
	var mult := float(stats.get("mult", 1.0))

	var result := {
		"type": hand_type,
		"name": String(stats.get("name", hand_type)),
		"value": value,
		"length": cards.size(),
		"base_chips": base_chips,
		"card_chips": card_chips,
		"mult": mult,
		"total_score": int(floor((float(base_chips) + float(card_chips)) * mult)),
		"signature": signature,
	}
	for key in extra.keys():
		result[key] = extra[key]
	return result

static func _build_groups(cards: Array) -> Array:
	var counts := {}
	for card in cards:
		var rank := String(card["rank"])
		if not counts.has(rank):
			counts[rank] = {"count": 1, "weight": int(card["weight"])}
		else:
			counts[rank]["count"] = int(counts[rank]["count"]) + 1

	var groups: Array = []
	for rank in counts.keys():
		groups.append({
			"rank": rank,
			"count": int(counts[rank]["count"]),
			"weight": int(counts[rank]["weight"]),
		})

	groups.sort_custom(func(a, b):
		if int(a["count"]) != int(b["count"]):
			return int(a["count"]) > int(b["count"])
		return int(a["weight"]) > int(b["weight"])
	)
	return groups

static func _is_consecutive(weights: Array) -> bool:
	if weights.size() <= 1:
		return true
	for i in range(1, weights.size()):
		if int(weights[i]) - int(weights[i - 1]) != 1:
			return false
	return true

static func _detect_airplane(cards: Array, groups: Array) -> Variant:
	var triple_candidates: Array = []
	for group in groups:
		if int(group["count"]) >= 3 and int(group["weight"]) <= 14:
			triple_candidates.append(int(group["weight"]))
	triple_candidates.sort()
	if triple_candidates.size() < 2:
		return null

	var counts_by_weight := {}
	for group in groups:
		counts_by_weight[int(group["weight"])] = int(group["count"])

	for start in range(0, triple_candidates.size() - 1):
		for finish in range(start + 1, triple_candidates.size()):
			var chain: Array = triple_candidates.slice(start, finish + 1)
			if not _is_consecutive(chain):
				break

			var working := counts_by_weight.duplicate(true)
			var valid_chain := true
			for weight in chain:
				var current := int(working.get(weight, 0))
				if current < 3:
					valid_chain = false
					break
				working[weight] = current - 3
			if not valid_chain:
				continue

			var remaining: Array = []
			var remaining_total := 0
			for count in working.values():
				if int(count) > 0:
					remaining.append(int(count))
					remaining_total += int(count)

			var chain_length := chain.size()
			var highest := int(chain[chain.size() - 1])

			if remaining_total == 0 and cards.size() == chain_length * 3:
				return _build_eval("airplane", cards, highest, "airplane:%d:none" % chain_length, {"chain_length": chain_length, "wing": "none"})

			if remaining_total == chain_length and cards.size() == chain_length * 4:
				var all_singles := true
				for count in remaining:
					if int(count) != 1:
						all_singles = false
						break
				if all_singles:
					return _build_eval("airplane", cards, highest, "airplane:%d:single" % chain_length, {"chain_length": chain_length, "wing": "single"})

			if remaining_total == chain_length * 2 and cards.size() == chain_length * 5:
				var all_pairs := true
				for count in remaining:
					if int(count) != 2:
						all_pairs = false
						break
				if all_pairs:
					return _build_eval("airplane", cards, highest, "airplane:%d:pair" % chain_length, {"chain_length": chain_length, "wing": "pair"})

	return null
