class_name Cards
extends RefCounted

const SUIT_PRIORITY := {
	"S": 0,
	"C": 1,
	"H": 2,
	"D": 3,
	"J": 4,
}

static func get_chip_value(rank: String) -> int:
	if rank == "J" or rank == "Q" or rank == "K":
		return 10
	if rank == "A":
		return 15
	if rank == "2":
		return 20
	if rank == "BJ":
		return 30
	if rank == "RJ":
		return 50
	return int(rank)

static func get_rank_weight(rank: String) -> int:
	if rank == "BJ":
		return 16
	if rank == "RJ":
		return 17
	if rank == "2":
		return 15
	if rank == "A":
		return 14
	if rank == "K":
		return 13
	if rank == "Q":
		return 12
	if rank == "J":
		return 11
	return int(rank)

static func create_full_deck() -> Array:
	var cfg := Constants.get_config()
	var suits: Array = cfg["balance"]["suits"]
	var base_ranks: Array = cfg["balance"]["base_ranks"]
	var deck: Array = []
	var id := 0

	for suit in suits:
		for rank in base_ranks:
			deck.append({
				"id": "c_%d" % id,
				"suit": String(suit),
				"rank": String(rank),
				"weight": get_rank_weight(String(rank)),
				"chips": get_chip_value(String(rank)),
			})
			id += 1

	deck.append({"id": "c_%d" % id, "suit": "J", "rank": "BJ", "weight": 16, "chips": 30})
	id += 1
	deck.append({"id": "c_%d" % id, "suit": "J", "rank": "RJ", "weight": 17, "chips": 50})
	return deck

static func shuffle_cards(cards: Array, rng_state: int) -> Dictionary:
	var next_cards: Array = cards.duplicate(true)
	var state := int(rng_state)

	for i in range(next_cards.size() - 1, 0, -1):
		var roll := RNG.random_int(state, i + 1)
		state = int(roll["rng_state"])
		var j := int(roll["value"])
		var tmp = next_cards[i]
		next_cards[i] = next_cards[j]
		next_cards[j] = tmp

	return {"cards": next_cards, "rng_state": state}

static func split_deck(deck: Array) -> Dictionary:
	return {
		"player_deck": deck.slice(0, 27),
		"enemy_deck": deck.slice(27, deck.size()),
	}

static func remove_cards_by_ids(cards: Array, ids: Array) -> Array:
	var id_set := {}
	for id in ids:
		id_set[String(id)] = true
	var result: Array = []
	for card in cards:
		if not id_set.has(String(card["id"])):
			result.append(card)
	return result

static func pick_cards_by_ids(cards: Array, ids: Array) -> Array:
	var map := {}
	for card in cards:
		map[String(card["id"])] = card

	var picked: Array = []
	for id in ids:
		var key := String(id)
		if map.has(key):
			picked.append(map[key])
	return picked

static func sort_cards_for_display(cards: Array, mode: String = "rank_desc") -> Array:
	var sorted: Array = cards.duplicate(true)
	if mode == "suit_group":
		sorted.sort_custom(func(a, b):
			if String(a["suit"]) != String(b["suit"]):
				return int(SUIT_PRIORITY.get(String(a["suit"]), 99)) < int(SUIT_PRIORITY.get(String(b["suit"]), 99))
			if int(a["weight"]) != int(b["weight"]):
				return int(a["weight"]) > int(b["weight"])
			return String(a["id"]) < String(b["id"])
		)
		return sorted

	sorted.sort_custom(func(a, b):
		if int(a["weight"]) != int(b["weight"]):
			return int(a["weight"]) > int(b["weight"])
		if String(a["suit"]) != String(b["suit"]):
			return int(SUIT_PRIORITY.get(String(a["suit"]), 99)) < int(SUIT_PRIORITY.get(String(b["suit"]), 99))
		return String(a["id"]) < String(b["id"])
	)
	return sorted

static func draw_to_limit(character: Dictionary, hand_limit: int, rng_state: int) -> Dictionary:
	var hand: Array = character["hand"].duplicate(true)
	var deck: Array = character["deck"].duplicate(true)
	var discard: Array = character["discard"].duplicate(true)
	var state := int(rng_state)

	while hand.size() < hand_limit:
		if deck.is_empty():
			if discard.is_empty():
				break
			var reshuffle := shuffle_cards(discard, state)
			deck = reshuffle["cards"]
			state = int(reshuffle["rng_state"])
			discard = []

		if deck.is_empty():
			break
		hand.append(deck.pop_back())

	var next_character := character.duplicate(true)
	next_character["hand"] = sort_cards_for_display(hand, "rank_desc")
	next_character["deck"] = deck
	next_character["discard"] = discard
	return {"character": next_character, "rng_state": state}
