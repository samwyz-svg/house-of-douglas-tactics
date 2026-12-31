## What a soldier answers when asked how he feels about a shot. Samuel, 29 Dec 2026: the
## player hears this and never sees a percentage. The lines are in data/speech.json.
class_name Confidence


## The first entry whose "from" the share (0 to 1) reaches; they run from high to low.
static func _entry(list: Array, share: float) -> Dictionary:
	for e in list:
		if share >= float(e["from"]) - 0.0001:
			return e
	return list[-1]


## est, aimed: from BattleSim.hit_estimate, now and with Aim first ({} if he can't aim).
## An est without "kill" leaves out what a hit would do. pick: any number, chooses among
## lines that mean the same. Returns {pips, ids: the lines, for voices, text}.
static func answer(speech: Dictionary, est: Dictionary, aimed: Dictionary, team: bool, pick: int) -> Dictionary:
	var feel := _entry(speech["feel"], est["chance"])
	var says: Array = [feel["lines"][pick % feel["lines"].size()]]
	if est["chance"] >= 0.1:
		if est.get("rounds", 1) > 1:
			says.append(_entry(speech["rounds"], est["expected"] / est["rounds"]))
		if est.has("kill"):
			says.append(_entry(speech["kill"], est["kill"] / est["chance"]))
	if _aim_helps(est, aimed):
		says.append(speech["aim_burst" if est.get("rounds", 1) > 1 else "aim"])
	var form := "us" if team else "me"
	return {"pips": int(feel["pips"]), "ids": says.map(func(l): return l["id"]), "text": _wrap(says.map(func(l): return l[form]))}


## Two sentences to a line, so that it fits beside the pointer.
static func _wrap(sentences: Array) -> String:
	var out := ""
	for i in sentences.size():
		out += ("" if i == 0 else ("\n" if i % 2 == 0 else " ")) + sentences[i]
	return out


## Enough to be worth the AP.
static func _aim_helps(now: Dictionary, then: Dictionary) -> bool:
	if then.is_empty():
		return false
	return then["chance"] >= now["chance"] + 0.05 or (now.get("rounds", 1) > 1 and then["expected"] >= now["expected"] * 1.1 + 0.1)


static func pips(n: int) -> String:
	return "●".repeat(n) + "○".repeat(5 - n)
