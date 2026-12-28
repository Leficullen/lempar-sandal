package game

// What each deed is worth when choosing the best player of a team.
const (
	hitPoints    = 3
	knockPoints  = 3
	placePoints  = 2
	assistPoints = 2
	dodgePoints  = 1

	dodgeReach = 2.5 // a dodge counts when the sandal comes this near
)

// Stat is what one child did in the whole match, whoever was playing it.
type Stat struct {
	Hits    int `json:"hits"`    // attackers knocked out
	Knocks  int `json:"knocks"`  // times the stack fell to their throw
	Placed  int `json:"placed"`  // sandals put back
	Assists int `json:"assists"` // passes whose receiver then hit someone
	Dodges  int `json:"dodges"`  // throws dodged up close
	Points  int `json:"points"`
}

// Summary closes a match: everyone's numbers, and the best of each team or -1.
type Summary struct {
	Stats []Stat `json:"stats"`
	MVP   [2]int `json:"mvp"`
}

func (s Stat) points() int {
	return s.Hits*hitPoints + s.Knocks*knockPoints + s.Placed*placePoints +
		s.Assists*assistPoints + s.Dodges*dodgePoints
}

// better orders two children by points, then hits, then sandals put back.
func (s Stat) better(than Stat) bool {
	a, b := [3]int{s.points(), s.Hits, s.Placed}, [3]int{than.points(), than.Hits, than.Placed}
	for i := range a {
		if a[i] != b[i] {
			return a[i] > b[i]
		}
	}
	return false
}

// summary is nil until the match is over.
func (m *Match) summary() *Summary {
	if m.Phase != PhaseMatchEnd {
		return nil
	}
	out := &Summary{Stats: make([]Stat, len(m.stats)), MVP: [2]int{-1, -1}}
	copy(out.Stats, m.stats)
	for id := range out.Stats {
		s := &out.Stats[id]
		s.Points = s.points()
		best := &out.MVP[m.Players[id].Team]
		if s.Points > 0 && (*best < 0 || s.better(out.Stats[*best])) {
			*best = id
		}
	}
	return out
}

// watchDodges notes who is dodging close to the sandal in the air, and credits
// them once it has come down without hitting them.
func (m *Match) watchDodges() {
	s := &m.Sandal
	if s.State == SandalShot {
		for _, p := range m.Players {
			dx, dz := s.X-p.X, s.Z-p.Z
			if p.Team == m.AttackTeam && p.Alive && p.Dodging && dx*dx+dz*dz < dodgeReach*dodgeReach {
				m.dodged[p.ID] = true
			}
		}
		return
	}
	for id, did := range m.dodged {
		if did && m.Players[id].Alive {
			m.stats[id].Dodges++
		}
		m.dodged[id] = false
	}
}
