class_name Constants
extends RefCounted

const CONFIG_DIR := "res://src/data/config"

const HAND_TYPES := [
	"single",
	"pair",
	"triple",
	"three_one",
	"three_pair",
	"straight",
	"consecutive_pairs",
	"four_two",
	"airplane",
	"bomb",
	"rocket",
]

const COMBAT_NODE_TYPES := ["normal", "elite", "boss"]

const _FALLBACK_HAND_STATS := {
	"single": {"name": "单张", "base_chips": 8, "mult": 1.0},
	"pair": {"name": "一对", "base_chips": 12, "mult": 1.35},
	"triple": {"name": "三不带", "base_chips": 16, "mult": 1.65},
	"three_one": {"name": "三带一", "base_chips": 20, "mult": 1.9},
	"three_pair": {"name": "三带一对", "base_chips": 24, "mult": 2.15},
	"straight": {"name": "顺子", "base_chips": 28, "mult": 2.35},
	"consecutive_pairs": {"name": "连对", "base_chips": 32, "mult": 2.6},
	"four_two": {"name": "四带二", "base_chips": 36, "mult": 2.85},
	"airplane": {"name": "飞机", "base_chips": 40, "mult": 3.15},
	"bomb": {"name": "炸弹", "base_chips": 48, "mult": 3.7},
	"rocket": {"name": "王炸", "base_chips": 56, "mult": 4.4},
}

const _FALLBACK_HAND_GROWTH := {
	"single": {"chips_inc": 1, "mult_inc": 0.03},
	"pair": {"chips_inc": 1, "mult_inc": 0.04},
	"triple": {"chips_inc": 1, "mult_inc": 0.05},
	"three_one": {"chips_inc": 1, "mult_inc": 0.06},
	"three_pair": {"chips_inc": 1, "mult_inc": 0.07},
	"straight": {"chips_inc": 2, "mult_inc": 0.08},
	"consecutive_pairs": {"chips_inc": 2, "mult_inc": 0.09},
	"four_two": {"chips_inc": 2, "mult_inc": 0.1},
	"airplane": {"chips_inc": 2, "mult_inc": 0.11},
	"bomb": {"chips_inc": 3, "mult_inc": 0.13},
	"rocket": {"chips_inc": 3, "mult_inc": 0.15},
}

const _FALLBACK_BALANCE := {
	"save_version": 3,
	"hand_limit": 10,
	"hand_level_max": 10,
	"base_settings": {"sfx_volume": 0.65, "animation_speed": "normal"},
	"hand_type_order": HAND_TYPES,
	"default_hand_levels": {
		"single": 1,
		"pair": 1,
		"triple": 1,
		"three_one": 1,
		"three_pair": 1,
		"straight": 1,
		"consecutive_pairs": 1,
		"four_two": 1,
		"airplane": 1,
		"bomb": 1,
		"rocket": 1,
	},
	"run_node_sequence": ["normal", "elite", "boss"],
	"node_tier_score_bonus": {"normal": 0, "elite": 120, "boss": 220},
	"player_start_hp": 1800,
	"enemy_hp_base": {"normal": 500, "elite": 1100, "boss": 1950},
	"enemy_hp_variance": 0.05,
	"enemy_damage_scale": {"normal": 0.52, "elite": 0.58, "boss": 0.64},
	"enemy_damage_clamp_min": {"normal": 18, "elite": 24, "boss": 30},
	"enemy_damage_clamp_max": {"normal": 120, "elite": 150, "boss": 190},
	"xp_to_next": {"base": 140, "step": 55},
	"battle_score": {
		"damage_scale": 0.12,
		"damage_cap": 700,
		"hp_weight": 300,
		"tempo_base": 260,
		"tempo_step": 15,
		"win_bonus": 120,
		"xp_divisor": 4,
		"xp_min": 60,
	},
	"enemy_names": ["史莱姆地主", "牌桌猎犬", "黑桃审判官", "扑克恶魔"],
	"suits": ["S", "H", "C", "D"],
	"base_ranks": ["3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A", "2"],
}

const _FALLBACK_DROP_WEIGHTS := {
	"normal": {"blue": 78, "purple": 20, "orange": 2},
	"elite": {"blue": 50, "purple": 40, "orange": 10},
	"boss": {"blue": 25, "purple": 45, "orange": 30},
}

const _FALLBACK_RELIC_POOL := [
	{"id": "blue_ink_compass", "name": "墨迹罗盘", "rarity": "blue", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "blue_glass_die", "name": "玻璃骰", "rarity": "blue", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "blue_worn_badge", "name": "旧徽章", "rarity": "blue", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "blue_tea_token", "name": "茶馆筹码", "rarity": "blue", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "blue_folded_map", "name": "折叠地图", "rarity": "blue", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "blue_metal_clip", "name": "金属夹", "rarity": "blue", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "purple_midnight_clock", "name": "午夜钟芯", "rarity": "purple", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "purple_hollow_seal", "name": "镂空封印", "rarity": "purple", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "purple_orchid_coin", "name": "兰纹币", "rarity": "purple", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "purple_crystal_feather", "name": "晶羽", "rarity": "purple", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "orange_ancient_joker", "name": "远古鬼牌", "rarity": "orange", "description": "开发中：暂无效果。", "effect_type": "none"},
	{"id": "orange_royal_contract", "name": "王室契约", "rarity": "orange", "description": "开发中：暂无效果。", "effect_type": "none"},
]

const _FALLBACK_ENEMIES := [
	{"name": "史莱姆地主", "node_type": "normal"},
	{"name": "黑桃审判官", "node_type": "elite"},
	{"name": "扑克恶魔", "node_type": "boss"},
]

static var _cache: Dictionary = {}

static func clear_cache() -> void:
	_cache = {}

static func get_config() -> Dictionary:
	if _cache.is_empty():
		_cache = _build_config()
	return _cache

static func get_save_version() -> int:
	return int(get_config()["balance"]["save_version"])

static func get_hand_limit() -> int:
	return int(get_config()["balance"]["hand_limit"])

static func get_hand_level_max() -> int:
	return int(get_config()["balance"]["hand_level_max"])

static func get_hand_type_order() -> Array:
	return get_config()["balance"]["hand_type_order"].duplicate()

static func get_default_hand_levels() -> Dictionary:
	return get_config()["balance"]["default_hand_levels"].duplicate(true)

static func get_hand_stats() -> Dictionary:
	return get_config()["hand_stats"].duplicate(true)

static func get_hand_growth() -> Dictionary:
	return get_config()["hand_growth"].duplicate(true)

static func get_base_settings() -> Dictionary:
	return get_config()["balance"]["base_settings"].duplicate(true)

static func get_run_node_sequence() -> Array:
	return get_config()["balance"]["run_node_sequence"].duplicate()

static func get_enemy_table() -> Array:
	return get_config()["enemies"].duplicate(true)

static func get_relic_pool() -> Array:
	return get_config()["relic_pool"].duplicate(true)

static func get_drop_weights() -> Dictionary:
	return get_config()["drop_weights"].duplicate(true)

static func get_enemy_names() -> Array:
	return get_config()["balance"]["enemy_names"].duplicate()

static func get_node_type_for_battle_index(battle_index: int, total_battles: int) -> String:
	var sequence: Array = get_run_node_sequence()
	if total_battles <= sequence.size():
		var idx := clampi(battle_index - 1, 0, sequence.size() - 1)
		return String(sequence[idx])
	if battle_index >= total_battles:
		return "boss"
	if battle_index == total_battles - 1:
		return "elite"
	return "normal"

static func get_xp_to_next_level(level: int) -> int:
	var xp_cfg: Dictionary = get_config()["balance"]["xp_to_next"]
	var base := int(xp_cfg.get("base", 140))
	var step := int(xp_cfg.get("step", 55))
	return base + maxi(0, level - 1) * step

static func get_leveled_hand_stats(hand_type: String, level: int) -> Dictionary:
	var hand_stats: Dictionary = get_config()["hand_stats"]
	var growth: Dictionary = get_config()["hand_growth"]
	var base: Dictionary = hand_stats.get(hand_type, hand_stats["single"])
	var inc: Dictionary = growth.get(hand_type, growth["single"])
	var lv := clampi(level, 1, get_hand_level_max())
	var base_chips := int(base.get("base_chips", 0)) + (lv - 1) * int(inc.get("chips_inc", 0))
	var mult := float(base.get("mult", 1.0)) + float(lv - 1) * float(inc.get("mult_inc", 0.0))
	return {
		"name": String(base.get("name", hand_type)),
		"base_chips": base_chips,
		"mult": snappedf(mult, 0.01),
	}

static func _build_config() -> Dictionary:
	var hand_stats = _read_json("%s/hand_stats.json" % CONFIG_DIR, _FALLBACK_HAND_STATS)
	var hand_growth = _read_json("%s/hand_growth.json" % CONFIG_DIR, _FALLBACK_HAND_GROWTH)
	var balance = _read_json("%s/balance.json" % CONFIG_DIR, _FALLBACK_BALANCE)
	var relic_pool = _read_json("%s/relic_pool.json" % CONFIG_DIR, _FALLBACK_RELIC_POOL)
	var drop_weights = _read_json("%s/drop_weights.json" % CONFIG_DIR, _FALLBACK_DROP_WEIGHTS)
	var enemies = _read_json("%s/enemies.json" % CONFIG_DIR, _FALLBACK_ENEMIES)

	if typeof(hand_stats) != TYPE_DICTIONARY:
		hand_stats = _FALLBACK_HAND_STATS.duplicate(true)
	if typeof(hand_growth) != TYPE_DICTIONARY:
		hand_growth = _FALLBACK_HAND_GROWTH.duplicate(true)
	if typeof(balance) != TYPE_DICTIONARY:
		balance = _FALLBACK_BALANCE.duplicate(true)
	if typeof(drop_weights) != TYPE_DICTIONARY:
		drop_weights = _FALLBACK_DROP_WEIGHTS.duplicate(true)
	if typeof(relic_pool) != TYPE_ARRAY:
		relic_pool = _FALLBACK_RELIC_POOL.duplicate(true)
	if typeof(enemies) != TYPE_ARRAY:
		enemies = _FALLBACK_ENEMIES.duplicate(true)

	return {
		"hand_stats": hand_stats,
		"hand_growth": hand_growth,
		"balance": balance,
		"relic_pool": relic_pool,
		"drop_weights": drop_weights,
		"enemies": enemies,
	}

static func _read_json(path: String, fallback_data):
	if not FileAccess.file_exists(path):
		return fallback_data.duplicate(true)

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return fallback_data.duplicate(true)

	var parsed = JSON.parse_string(file.get_as_text())
	if parsed == null:
		return fallback_data.duplicate(true)

	if typeof(parsed) == TYPE_DICTIONARY:
		return (parsed as Dictionary).duplicate(true)
	if typeof(parsed) == TYPE_ARRAY:
		return (parsed as Array).duplicate(true)
	return fallback_data.duplicate(true)