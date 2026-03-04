class_name RNG
extends RefCounted

const _UINT32_MASK := 0xFFFFFFFF
const _FNV_OFFSET_BASIS := 2166136261
const _FNV_PRIME := 16777619

static func hash_seed(seed: String) -> int:
	var h: int = _FNV_OFFSET_BASIS
	for i in range(seed.length()):
		h = _to_u32(h ^ seed.unicode_at(i))
		h = _to_u32(h * _FNV_PRIME)
	return _to_u32(h)

static func next_random(rng_state: int) -> Dictionary:
	var next_state: int = _to_u32(rng_state + 0x6D2B79F5)
	var t: int = next_state
	t = _to_u32((_to_u32(t ^ (t >> 15))) * (t | 1))
	t = _to_u32(t ^ _to_u32(t + _to_u32((_to_u32(t ^ (t >> 7))) * (t | 61))))
	var value: float = float(_to_u32(t ^ (t >> 14))) / 4294967296.0
	return {"value": value, "rng_state": next_state}

static func random_int(rng_state: int, max_exclusive: int) -> Dictionary:
	if max_exclusive <= 0:
		return {"value": 0, "rng_state": _to_u32(rng_state)}
	var roll := next_random(rng_state)
	return {
		"value": int(floor(float(roll["value"]) * max_exclusive)),
		"rng_state": int(roll["rng_state"]),
	}

static func _to_u32(value: int) -> int:
	return value & _UINT32_MASK
