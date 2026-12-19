## The seeded generator must give the same numbers every run, on every machine.
extends TestBase


func test_same_seed_same_sequence() -> void:
	var a := SimRng.new(12345)
	var b := SimRng.new(12345)
	for i in 1000:
		if not check_eq(a.next_u32(), b.next_u32(), "draw %d" % i):
			return


func test_known_values() -> void:
	# Golden values: if these change, determinism (and saved replays) broke.
	var r := SimRng.new(42)
	var got := [r.next_u32(), r.next_u32(), r.next_u32()]
	check_eq(got, GOLDEN, "first three draws for seed 42")


func test_shot_seeds_differ() -> void:
	var seen := {}
	for shot in 500:
		seen[SimRng.for_shot(777, shot).next_u32()] = true
	check(seen.size() == 500, "shot seeds collide: %d unique" % seen.size())


func test_range_is_bounded_and_spread() -> void:
	var r := SimRng.new(9)
	var counts := [0, 0, 0, 0, 0, 0]
	for i in 6000:
		var v := r.range_int(6)
		check(v >= 0 and v < 6, "out of range")
		counts[v] += 1
	for c in counts:
		check(c > 800 and c < 1200, "uneven distribution %s" % str(counts))


const GOLDEN := [969877001, 2093185358, 1857857499]
