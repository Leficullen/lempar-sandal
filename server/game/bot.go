package game

import "math"

// brain is a bot's short-term memory. The behaviour is a small state machine
// chosen from the match phase and the bot's role.
type brain struct {
	wait      float64 // reaction delay before throwing
	stuck     float64
	sidestep  float64
	sideSign  float64
	lastX     float64
	lastZ     float64
	wanted    bool
	threatAge float64
	dodges    bool // whether this bot reacts to the current shot
	reachAge  float64
	heldAge   float64
	struggles bool // whether this bot tries to break the current hold
}

// skill is how good a bot is. Angles are radians, times seconds.
type skill struct {
	stackNoise   float64 // spread of its throws at the stack
	hitNoise     float64 // and at a child
	wait, wander float64 // before throwing at a child: at least, and up to this much more
	lead         float64 // how much of a target's run it allows for
	dodge        float64 // the chance that it reacts to a throw at all
	reaction     float64 // and how long that takes
	wary         float64 // it leaves the stack when the sandal is this near
	grab         float64 // how long it takes to grab a child in reach
}

// How often the rivals beat a team of Normal bots: see TestBotLevels.
var skills = map[string]skill{
	Easy:   {stackNoise: 0.11, hitNoise: 0.08, wait: 0.6, wander: 0.6, lead: 0.8, dodge: 0.25, reaction: 0.2, wary: 4.5, grab: 1.5},
	Normal: {stackNoise: 0.09, hitNoise: 0.05, wait: 0.35, wander: 0.5, lead: 1, dodge: 0.4, reaction: 0.15, wary: 4.5, grab: 0.9},
	Hard:   {stackNoise: 0.06, hitNoise: 0.035, wait: 0.22, wander: 0.38, lead: 1, dodge: 0.62, reaction: 0.09, wary: 4.5, grab: 0.7},
}

// skill is the bot's own: only the rivals of a solo player differ.
func (m *Match) skill(p *Player) skill {
	if s, known := skills[m.Cfg.BotLevel]; known && p.Team == 1 {
		return s
	}
	return skills[Normal]
}

func (m *Match) think(p *Player) Input {
	if !p.Alive {
		return Input{}
	}
	b := &p.brain
	// Anti-stuck: wanted to move but barely did, so slide sideways for a while.
	if b.wanted && math.Hypot(p.X-b.lastX, p.Z-b.lastZ) < 0.9*dt {
		b.stuck += dt
	} else {
		b.stuck = 0
	}
	b.lastX, b.lastZ, b.wanted = p.X, p.Z, false
	if b.stuck > 0.5 {
		b.stuck, b.sidestep, b.sideSign = 0, 0.6, 1
		if m.rng.IntN(2) == 0 {
			b.sideSign = -1
		}
	}
	var in Input
	switch {
	case m.Phase == PhaseThrow:
		in = m.thinkThrow(p)
	case p.Team == m.AttackTeam:
		in = m.thinkAttack(p)
	default:
		in = m.thinkDefend(p)
	}
	if b.sidestep > 0 && (in.MX != 0 || in.MZ != 0) {
		b.sidestep -= dt
		in.MX, in.MZ = -in.MZ*b.sideSign, in.MX*b.sideSign
	}
	b.wanted = (in.MX != 0 || in.MZ != 0) && m.Sandal.Holder != p.ID
	return in
}

// goTo steers toward a point, going around obstacles that block the way.
func (m *Match) goTo(p *Player, x, z, stop float64) Input {
	dx, dz := x-p.X, z-p.Z
	dist := math.Hypot(dx, dz)
	if dist <= stop {
		return Input{}
	}
	dx, dz = dx/dist, dz/dist
	for _, o := range m.Cfg.Obstacles {
		ox, oz := o.X-p.X, o.Z-p.Z
		along := ox*dx + oz*dz
		side := ox*dz - oz*dx
		clear := o.R + 0.6
		if along > 0 && along < math.Min(dist, clear+1.5) && math.Abs(side) < clear {
			turn := 1.0
			if side < 0 {
				turn = -1
			}
			a := math.Atan2(dz, dx) + turn*math.Pi/3
			dx, dz = math.Cos(a), math.Sin(a)
			break
		}
	}
	return Input{MX: dx, MZ: dz}
}

func (m *Match) thinkThrow(p *Player) Input {
	if p.ID != m.Thrower || m.Sandal.Holder != p.ID {
		return Input{}
	}
	b := &p.brain
	if b.wait == 0 {
		b.wait = 1 + m.rng.Float64()
	}
	aim := math.Atan2(-p.Z, -p.X)
	if b.wait -= dt; b.wait > 0 {
		return Input{Aim: aim}
	}
	b.wait = 0
	// Its arm is about as steady as its eye.
	noise := m.skill(p).stackNoise
	power := clamp(0.56+m.rng.NormFloat64()*noise*0.8, 0, 1)
	return Input{Aim: aim + m.rng.NormFloat64()*noise, Power: power, Throw: true}
}

// builderID is the living bot-or-human attacker nearest the stack.
func (m *Match) builderID() int {
	if m.builder >= 0 {
		return m.builder
	}
	best, bestD := -1, math.Inf(1)
	for _, q := range m.Players {
		if q.Team == m.AttackTeam && q.Alive && q.Bot && q.HeldBy < 0 {
			if d := math.Hypot(q.X, q.Z); d < bestD {
				best, bestD = q.ID, d
			}
		}
	}
	return best
}

func (m *Match) thinkAttack(p *Player) Input {
	s, able := &m.Sandal, m.skill(p)
	if in, pulling := m.thinkHeld(p); pulling {
		return in
	}
	// Dodge a shot that is heading this way.
	if s.State == SandalShot {
		rx, rz := p.X-s.X, p.Z-s.Z
		sp := math.Hypot(s.vx, s.vz)
		if sp > 0 && (rx*s.vx+rz*s.vz) > 0 && math.Abs(rx*s.vz-rz*s.vx)/sp < 1 && math.Hypot(rx, rz) < 5 {
			if p.brain.threatAge == 0 {
				p.brain.dodges = m.rng.Float64() < able.dodge
			}
			p.brain.threatAge += dt
			if p.brain.dodges && p.brain.threatAge > able.reaction {
				sign := 1.0
				if rx*s.vz-rz*s.vx > 0 {
					sign = -1
				}
				return Input{MX: -s.vz / sp * sign, MZ: s.vx / sp * sign, Dodge: true}
			}
		}
	} else {
		p.brain.threatAge = 0
	}
	var holder *Player
	if s.State == SandalHeld {
		holder = m.Players[s.Holder]
	}
	if p.ID == m.builderID() {
		danger := holder != nil && math.Hypot(holder.X-p.X, holder.Z-p.Z) < able.wary
		if !danger {
			in := m.goTo(p, 0, 0, m.Cfg.BuildReach*0.8)
			in.Interact = in.MX == 0 && in.MZ == 0
			return in
		}
	}
	// Otherwise keep away from the sandal, spread around the stack.
	fx, fz := s.X, s.Z
	a := math.Atan2(-fz, -fx) + (float64(p.Slot)-float64(m.Cfg.TeamSize-1)/2)*0.5
	r := 5.0
	x := clamp(math.Cos(a)*r, -m.Cfg.FieldHalfW+1, m.Cfg.FieldHalfW-1)
	z := clamp(math.Sin(a)*r, -m.Cfg.FieldHalfH+1, m.Cfg.FieldHalfH-1)
	return m.goTo(p, x, z, 0.4)
}

func (m *Match) thinkDefend(p *Player) Input {
	s := &m.Sandal
	if s.Holder == p.ID {
		return m.thinkHolder(p)
	}
	if s.State == SandalLoose {
		// The two nearest bots go for it, so one miss does not stall the team.
		mine, closer := math.Hypot(p.X-s.X, p.Z-s.Z), 0
		for _, q := range m.Players {
			if q.Team == p.Team && q.Bot && q.ID != p.ID && math.Hypot(q.X-s.X, q.Z-s.Z) < mine {
				closer++
			}
		}
		if closer < 2 {
			return m.goTo(p, s.X, s.Z, m.Cfg.PickupReach*0.5)
		}
	}
	if in, after := m.thinkGrab(p); after {
		return in
	}
	// Surround the stack so that a pass can reach any side.
	a := float64(p.Slot) / float64(m.Cfg.TeamSize) * 2 * math.Pi
	return m.goTo(p, math.Cos(a)*4.5, math.Sin(a)*4.5, 0.5)
}

// thinkHeld breaks a bot free of a hold, if it thinks to and can.
func (m *Match) thinkHeld(p *Player) (Input, bool) {
	b := &p.brain
	if p.HeldBy < 0 {
		b.heldAge = 0
		return Input{}, false
	}
	able := m.skill(p)
	if b.heldAge == 0 {
		b.struggles = m.rng.Float64() < able.dodge
	}
	b.heldAge += dt
	g := m.Players[p.HeldBy]
	away := math.Atan2(p.Z-g.Z, p.X-g.X)
	return Input{MX: math.Cos(away), MZ: math.Sin(away),
		Dodge: b.struggles && b.heldAge > able.reaction*2 && p.DodgeCool == 0}, true
}

func (m *Match) anyHold() bool {
	for _, p := range m.Players {
		if p.Holds >= 0 {
			return true
		}
	}
	return false
}

// thinkGrab has a defending bot hold on to an attacker in reach, and sends the
// one nearest the builder after them.
func (m *Match) thinkGrab(p *Player) (Input, bool) {
	b := &p.brain
	if p.Holds >= 0 { // pull them away from the stack
		a := math.Atan2(p.Z, p.X)
		return Input{MX: math.Cos(a), MZ: math.Sin(a)}, true
	}
	// Bots take one child at a time: more would leave no one able to rebuild.
	if !m.canGrab(p) || m.anyHold() {
		b.reachAge = 0
		return Input{}, false
	}
	if q := m.withinReach(p); q != nil {
		b.reachAge += dt
		in := m.goTo(p, q.X, q.Z, m.Cfg.GrabLink)
		in.Grab = b.reachAge > m.skill(p).grab
		return in, true
	}
	b.reachAge = 0
	if m.builder < 0 {
		return Input{}, false
	}
	q := m.Players[m.builder]
	mine := math.Hypot(q.X-p.X, q.Z-p.Z)
	if mine > 6 {
		return Input{}, false
	}
	for _, o := range m.Players {
		if o.Team == p.Team && o.Bot && o.ID != p.ID && m.canGrab(o) && math.Hypot(q.X-o.X, q.Z-o.Z) < mine {
			return Input{}, false
		}
	}
	return m.goTo(p, q.X, q.Z, m.Cfg.GrabReach*0.7), true
}

func (m *Match) thinkHolder(p *Player) Input {
	var target *Player
	bestD := math.Inf(1)
	for _, q := range m.Players {
		if q.Team != m.AttackTeam || !q.Alive {
			continue
		}
		d := math.Hypot(q.X-p.X, q.Z-p.Z)
		if q.Building {
			d *= 0.4 // stopping the builder matters most
		}
		if d < bestD {
			target, bestD = q, d
		}
	}
	if target == nil {
		return Input{}
	}
	able := m.skill(p)
	dist := math.Hypot(target.X-p.X, target.Z-p.Z)
	// Lead a moving target by its expected travel while the sandal flies.
	tx, tz := target.X, target.Z
	if target.Moving {
		lead := able.lead * m.Cfg.AttackerSpeed * dist / 13
		tx, tz = tx+math.Cos(target.Yaw)*lead, tz+math.Sin(target.Yaw)*lead
	}
	aim := math.Atan2(tz-p.Z, tx-p.X)
	b := &p.brain
	if b.wait == 0 {
		b.wait = able.wait + m.rng.Float64()*able.wander
	}
	if b.wait -= dt; b.wait > 0 {
		return Input{Aim: aim}
	}
	b.wait = 0
	if dist > 7 {
		for _, q := range m.Players {
			if q.Team == p.Team && q.ID != p.ID && math.Hypot(q.X-target.X, q.Z-target.Z) < dist*0.6 {
				return Input{Aim: math.Atan2(q.Z-p.Z, q.X-p.X), Pass: true}
			}
		}
	}
	return Input{Aim: aim + m.rng.NormFloat64()*able.hitNoise, Power: clamp(dist/9, 0.4, 1), Throw: true}
}
