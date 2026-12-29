## Hits on the head, body, arms, legs and shield, and what the wounds do.
extends TestBase

var data: GameData


func _data() -> GameData:
	if data == null:
		data = GameData.load_all()
	return data


func _sim() -> BattleSim:
	return BattleSim.create(_data(), "village_edge", VillageEdgeMap.build(_data()))


## What a level shot from the west hits of a man 10 m off, at this height and this far to one side.
func _at(up: float, aside: float, shape := "stand", shield := {}, facing := Vector2.ZERO) -> Array:
	var hit := Ballistics.part_hit(Vector3(0, up, aside), Vector3.RIGHT, [1, Vector3(10, 0, 0), 0.6 if shape == "rider" else 0.3, 2.5 if shape == "rider" else 1.8, shape, facing, shield])
	return hit.slice(1)


func _enemy(s: BattleSim, key: String) -> BattleSim.Unit:
	return s.units.filter(func(u): return u.side == BattleSim.ENEMY and u.key == key)[0]


func test_each_part_is_where_it_should_be() -> void:
	check_eq(_at(1.7, 0.0), ["head", false])
	check_eq(_at(1.7, 0.2), [], "past his ear")
	check_eq(_at(1.2, 0.0), ["body", false])
	check_eq(_at(1.2, 0.28), ["arm", false])
	check_eq(_at(0.4, 0.1), ["leg", false])
	check_eq(_at(0.4, 0.28), [], "past his knee")
	check_eq(_at(1.9, 0.0), [], "over his head")
	check_eq(_at(1.0, 0.4, "rider"), ["horse", false])
	check_eq(_at(2.0, 0.0, "rider"), ["body", false], "the man on it")


func test_a_shield_covers_only_the_front() -> void:
	var shield: Dictionary = _data().armour["hide_shield"]
	check_eq(_at(1.2, 0.0, "stand", shield, Vector2.LEFT), ["body", true], "held toward the shot")
	check_eq(_at(1.2, 0.0, "stand", shield, Vector2.RIGHT), ["body", false], "his back is open")
	check_eq(_at(1.2, 0.0, "stand", shield, Vector2.DOWN), ["body", false], "and his flank")
	check_eq(_at(0.4, 0.0, "stand", shield, Vector2.LEFT), ["leg", false], "and his legs")
	var g := VoxelGrid.new(40, 8, 8, 8, _data().materials)
	var b := Ballistics.new(g, _data())
	var man := [7, Vector3(5, 0, 2), 0.3, 1.8, "stand", Vector2.LEFT, shield]
	var pellet := b.trace(Vector3(1, 1.2, 2), Vector3.RIGHT, 2, 15.0, [man], false)
	check_eq([pellet["hits"], pellet["energy_left"]], [[[7, 0, "shield", 0.0]], 0], "birdshot stops in it")
	var rifle := b.trace(Vector3(1, 1.2, 2), Vector3.RIGHT, 209, 15.0, [man], false)
	check_eq(rifle["hits"][0].slice(1, 3), [206, "body"], "a rifle bullet goes through")
	check_eq(rifle["energy_left"], 209 - 3 - 60, "and through him")


func test_a_shield_weakens_canister() -> void:
	var s := _sim()
	var foe := _enemy(s, "mahdist_spear_mob")
	var e := {"w": {}, "ammo": _data().ammo["spats25_canister"]}
	check(s._bullet_wound(e, [foe.id, 3, "body", 0.5], foe) < s._bullet_wound(e, [foe.id, 6, "body", 1.0], foe), "less than in the open")


func test_armour_counts_only_where_it_is() -> void:
	var s := _sim()
	var man: BattleSim.Unit = s.units[0]
	var leader := _enemy(s, "mahdist_leader")
	var got := {}
	for part in ["head", "body", "arm", "leg"]:
		got[part] = [s.part_wound(man, 40, part, 1), s.part_wound(leader, 40, part, 1)]
	check_eq(got, {"head": [80, 65], "body": [30, 25], "arm": [14, 24], "leg": [24, 24]}, "a coat covers body and arms, mail and helmet head and body")


func test_an_arm_wound_spoils_aim_and_a_leg_wound_slows() -> void:
	var s := _sim()
	var u: BattleSim.Unit = s.units[0]
	var foe := _enemy(s, "mahdist_spear_mob")
	var off := func() -> float: return s.scatter(u, Vector3.RIGHT, 0, SimRng.new(3)).angle_to(Vector3.RIGHT)
	var spread: float = off.call()
	var pace := s.leg_cost(u)
	var blow := s.melee_chance(u, foe)
	var ev := s._wound(u, 5, foe, "arm")
	check_eq(ev[0]["part"], "arm", "the event says where")
	check(absf(off.call() / spread - 1.6) < 0.05, "shoots wider")
	check_eq(s.melee_chance(u, foe), blow - 25, "strikes worse")
	check_eq(s.leg_cost(u), pace, "walks as before")
	s._wound(u, 5, foe, "arm")
	check_eq(u.hurt_arms, 1, "one man counts once")
	s._wound(u, 5, foe, "leg")
	check(absf(s.leg_cost(u) - pace * 0.6) <= 1.0, "and now he limps")
	check_eq(Array(s.wound_words(u)), ["arm hurt", "leg hurt"])
	s._patch(u, u, 60)
	check_eq([u.hurt_arms, u.hurt_legs, off.call()], [0, 0, spread], "bound up")


func test_a_team_suffers_by_the_share_of_its_hurt_men() -> void:
	var s := _sim()
	var u: BattleSim.Unit = s.units.filter(func(x): return x.side == BattleSim.HOUSE and x.members > 1)[0]
	var foe := _enemy(s, "mahdist_spear_mob")
	var whole := s.move_now(u)
	s._wound(u, 5, foe, "leg")
	check(is_equal_approx(s.move_now(u), whole * (1.0 - 0.4 / u.members)), "one lame man slows them a little")
	s._wound(u, u.hp_per_man, foe, "leg")
	check_eq([u.standing(), u.hurt_legs], [u.members - 1, 0], "the hurt man is the one who falls")


func test_care_is_offered_for_a_wound_without_lost_hp() -> void:
	var s := _sim()
	var u: BattleSim.Unit = s.units[0]
	check(not s.needs_care(u), "unhurt")
	u.hurt_legs = 1
	check(s.needs_care(u), "a bad leg is enough")


func test_crippled_men_wear_a_band_down() -> void:
	var s := _sim()
	var b: BattleSim.Band = s.bands[0]
	var half := ceili(b.start_count * 0.5)
	for i in half:
		s.units[b.members[-1 - i]].alive = false
	s._check_morale()
	check(not b.broken, "half of them down: a steady band still comes")
	for id in b.members:
		if s.units[id].alive and s._crippled(b) < 4:
			s.units[id].hurt_legs = 1
	s._check_morale()
	check(b.broken, "four of the rest crippled count as two more lost")


func test_facing_follows_what_he_does() -> void:
	var s := _sim()
	var u: BattleSim.Unit = s.units[0]
	var foe := _enemy(s, "mahdist_spear_mob")
	s.move_to(u, u.cell + Vector2i(0, 3))
	check(u.facing.y > 0.5, "the way he walked")
	s._blow(u, foe)
	check(foe.facing.dot(Vector2(u.cell - foe.cell)) > 0.0, "a man who is struck turns to face it")


func test_half_the_spearmen_have_shields() -> void:
	var s := _sim()
	var men := s.units.filter(func(u): return u.key == "mahdist_spear_mob")
	var with := men.filter(func(u): return not u.shield.is_empty()).size()
	check(absi(with * 2 - men.size()) <= s.bands.size(), "%d of %d" % [with, men.size()])
	check(s.units.all(func(u): return u.shield.is_empty() or u.key in ["mahdist_spear_mob", "mahdist_veteran_mob"]), "nobody else")


func test_the_kill_chance_is_never_more_than_the_hit_chance() -> void:
	var s := _sim()
	var foe := _enemy(s, "mahdist_spear_mob")
	for u in s.living(BattleSim.HOUSE):
		var est := s.hit_estimate(u, foe)
		check(est["kill"] <= est["chance"], "%s: %s" % [u.name, est])
