class_name AI
extends RefCounted

static func decide_enemy_action(input: Dictionary) -> Dictionary:
	var enemy_hand: Array = input.get("enemy_hand", [])
	var current_play: Variant = input.get("current_play", null)
	var hp: Dictionary = input.get("hp", {"enemy": 1, "player": 1})

	var target_eval = null
	if current_play != null:
		target_eval = current_play.get("eval", null)

	var candidates: Array = Rules.get_valid_plays(enemy_hand, target_eval)
	if candidates.is_empty():
		return {"action": "pass"}

	var lethal_candidates: Array = []
	for candidate in candidates:
		if int(candidate["eval"]["total_score"]) >= int(hp.get("player", 0)):
			lethal_candidates.append(candidate)
	if not lethal_candidates.is_empty():
		lethal_candidates.sort_custom(func(a, b):
			if int(a["eval"]["total_score"]) != int(b["eval"]["total_score"]):
				return int(a["eval"]["total_score"]) < int(b["eval"]["total_score"])
			return (a["cards"] as Array).size() < (b["cards"] as Array).size()
		)
		return {"action": "play", "card_ids": _cards_to_ids(lethal_candidates[0]["cards"]) }

	var non_explosive: Array = []
	for candidate in candidates:
		var hand_type := String(candidate["eval"]["type"])
		if hand_type != "bomb" and hand_type != "rocket":
			non_explosive.append(candidate)
	var filtered := non_explosive if not non_explosive.is_empty() else candidates

	var danger := float(hp.get("enemy", 1)) / maxf(1.0, float(hp.get("player", 1)))
	var is_behind := danger < 0.7
	var scored: Array = []
	for candidate in filtered:
		var hand_type := String(candidate["eval"]["type"])
		var bomb_tax := 0
		if hand_type == "bomb":
			bomb_tax = 260
		elif hand_type == "rocket":
			bomb_tax = 700
		var aggression_bonus := 0.0
		if is_behind:
			aggression_bonus = float(candidate["eval"]["total_score"]) * -0.15
		var score := float(candidate["eval"]["total_score"]) + float((candidate["cards"] as Array).size()) * 8.0 + float(bomb_tax) + aggression_bonus
		scored.append({"candidate": candidate, "score": score})

	scored.sort_custom(func(a, b): return float(a["score"]) < float(b["score"]))
	return {"action": "play", "card_ids": _cards_to_ids(scored[0]["candidate"]["cards"]) }

static func _cards_to_ids(cards: Array) -> Array:
	var ids: Array = []
	for card in cards:
		ids.append(String(card["id"]))
	return ids
