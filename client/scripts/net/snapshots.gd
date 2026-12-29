extends RefCounted
## Match snapshots as they come from the simulation, local or on a server.


const TICK_RATE := 60.0  # must match game.TickRate
const TICK := 1.0 / TICK_RATE


## JSON numbers arrive as floats; convert the ones used as indices or in text.
static func clean(s: Dictionary) -> Dictionary:
	for key in ["tick", "round", "rounds", "attackTeam", "winner", "roundWon", "thrower", "attempts", "placed"]:
		s[key] = int(s[key])
	s.score = [int(s.score[0]), int(s.score[1])]
	s.sandal.holder = int(s.sandal.holder)
	for p in s.players:
		p.id = int(p.id)
		p.team = int(p.team)
		p.holding = p.id == s.sandal.holder
		p.holds = int(p.get("holds", -1))  # a lesson's or an old server's have none
		p.heldBy = int(p.get("heldBy", -1))
	if s.has("summary"):  # only once the match is over
		s.summary.mvp = [int(s.summary.mvp[0]), int(s.summary.mvp[1])]
	return s
