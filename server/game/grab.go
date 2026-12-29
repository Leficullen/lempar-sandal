package game

import "math"

// In the chase, a defender without the sandal can grab an attacker. The two
// then walk slowly, never far apart, and the child held cannot rebuild but can
// still be hit. A dodge by either ends it, as does its time running out.

// free forgets any hold on or by this child. stride calls it as a dodge starts,
// so a predictor knows at once that the child walks at full speed again.
func (p *Player) free() { p.Holds, p.HeldBy, p.Grip = -1, -1, 0 }

// held reports whether this child is grabbing or grabbed.
func (p *Player) held() bool { return p.Holds >= 0 || p.HeldBy >= 0 }

// release ends the hold of grabber on child.
func (m *Match) release(grabber, child int) {
	g, c := m.Players[grabber], m.Players[child]
	g.Holds, g.GrabCool = -1, m.Cfg.GrabCooldown
	c.HeldBy, c.Grip, c.slip = -1, 0, m.Cfg.GrabSlip
	m.emit("release", child)
}

// letGo ends whatever hold p is part of.
func (m *Match) letGo(p *Player) {
	switch {
	case p.HeldBy >= 0:
		m.release(p.HeldBy, p.ID)
	case p.Holds >= 0:
		m.release(p.ID, p.Holds)
	}
}

// stepGrab runs the holds under way, then starts new ones.
func (m *Match) stepGrab(cmds []Input) {
	c := m.Cfg
	for _, p := range m.Players {
		p.GrabCool = math.Max(0, p.GrabCool-dt)
		p.slip = math.Max(0, p.slip-dt)
		if p.HeldBy < 0 {
			continue
		}
		g := m.Players[p.HeldBy]
		p.Grip -= dt
		dx, dz := p.X-g.X, p.Z-g.Z
		d := math.Hypot(dx, dz)
		if p.Grip <= 0 || !p.Alive || m.Sandal.Holder == g.ID || d > c.GrabReach*2 {
			m.release(g.ID, p.ID)
			continue
		}
		if d > c.GrabLink { // the arm is at full stretch: pull both together
			pull := (d - c.GrabLink) / 2 / d
			g.X, g.Z = g.X+dx*pull, g.Z+dz*pull
			p.X, p.Z = p.X-dx*pull, p.Z-dz*pull
			m.confine(g)
			m.confine(p)
		}
		g.Yaw = math.Atan2(p.Z-g.Z, p.X-g.X)
	}
	for _, g := range m.Players {
		if !cmds[g.ID].Grab || !m.canGrab(g) {
			continue
		}
		if p := m.withinReach(g); p != nil {
			g.Holds, p.HeldBy, p.Grip = p.ID, g.ID, c.GrabTime
			m.emit("grab", p.ID)
		}
	}
}

func (m *Match) canGrab(g *Player) bool {
	return g.Team != m.AttackTeam && g.Alive && !g.held() && g.GrabCool == 0 &&
		!g.Dodging && m.Sandal.Holder != g.ID
}

// withinReach is the nearest attacker g could take hold of, or nil.
func (m *Match) withinReach(g *Player) *Player {
	var best *Player
	near := m.Cfg.GrabReach
	for _, p := range m.Players {
		if p.Team != m.AttackTeam || !p.Alive || p.held() || p.slip > 0 || p.Dodging {
			continue
		}
		if d := math.Hypot(p.X-g.X, p.Z-g.Z); d < near {
			best, near = p, d
		}
	}
	return best
}
