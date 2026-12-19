## Deterministic random numbers for the combat simulation.
## Uses only 32-bit integer xor and shifts, so every machine gives the same
## sequence for the same seed. Never use randf()/randi() in sim code.
class_name SimRng
extends RefCounted

const MASK32 := 0xFFFFFFFF

var state: int = 1


func _init(seed_value: int = 1) -> void:
	state = mix(seed_value)


## Seed for one shot: match seed combined with the shot number.
static func for_shot(match_seed: int, shot_number: int) -> SimRng:
	return SimRng.new(mix(match_seed) ^ mix(shot_number + 0x9E37))


## Scrambles any integer into a non-zero 32-bit state.
static func mix(x: int) -> int:
	var s := (x ^ (x >> 32)) & MASK32
	for _i in 4:
		s ^= (s << 13) & MASK32
		s ^= s >> 17
		s ^= (s << 5) & MASK32
		s = (s + 0x6D2B79F5) & MASK32
	return s if s != 0 else 0x1234567


## Next raw value in [0, 2^32).
func next_u32() -> int:
	var s := state
	s ^= (s << 13) & MASK32
	s ^= s >> 17
	s ^= (s << 5) & MASK32
	state = s
	return s


## Integer in [0, n).
func range_int(n: int) -> int:
	assert(n > 0)
	return next_u32() % n


## Integer in [lo, hi] inclusive.
func between(lo: int, hi: int) -> int:
	return lo + range_int(hi - lo + 1)
