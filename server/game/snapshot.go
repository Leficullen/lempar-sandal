package game

import "math"

// Snapshot is the render state sent to a client.
type Snapshot struct {
	Tick       int       `json:"tick"`
	Phase      string    `json:"phase"`
	Round      int       `json:"round"`
	Rounds     int       `json:"rounds"`
	AttackTeam int       `json:"attackTeam"`
	Score      [2]int    `json:"score"`
	Winner     int       `json:"winner"`
	RoundWon   int       `json:"roundWon"`
	Timer      float64   `json:"timer"`
	Thrower    int       `json:"thrower"`
	Attempts   int       `json:"attempts"`
	Placed     int       `json:"placed"`
	Progress   float64   `json:"progress"`
	Standing   bool      `json:"standing"`
	Players    []*Player `json:"players"`
	Sandal     Sandal    `json:"sandal"`
	Events     []Event   `json:"events"`
	// Water is the z the sea reaches now, on a map with waves.
	Water *float64 `json:"water,omitempty"`
	// Summary is set only once the match is over.
	Summary *Summary `json:"summary,omitempty"`
	// Lesson is set only in the practice lesson and on the training field.
	Lesson *LessonState `json:"lesson,omitempty"`
}

// Snapshot captures the current state together with the given events.
func (m *Match) Snapshot(events []Event) Snapshot {
	if events == nil {
		events = []Event{}
	}
	var water *float64
	if m.Cfg.Wave != nil {
		edge := round3(m.Cfg.Wave.Edge(m.Tick))
		water = &edge
	}
	return Snapshot{
		Water: water, Summary: m.summary(),
		Tick: m.Tick, Phase: m.Phase, Round: m.Round, Rounds: m.Cfg.Rounds,
		AttackTeam: m.AttackTeam, Score: m.Score, Winner: m.Winner, RoundWon: m.RoundWon,
		Timer: m.Timer, Thrower: m.Thrower, Attempts: m.Attempts, Placed: m.Placed,
		Progress: m.Progress, Standing: m.Standing, Players: m.Players, Sandal: m.Sandal,
		Events: events,
	}
}

// Compact returns a copy with its numbers rounded to the millimetre, for
// sending: full precision is noise that compression cannot shrink. The match
// itself is not touched.
func (s Snapshot) Compact() Snapshot {
	players := make([]*Player, len(s.Players))
	for i, p := range s.Players {
		q := *p
		q.X, q.Z, q.Yaw, q.DodgeCool = round3(q.X), round3(q.Z), round3(q.Yaw), round3(q.DodgeCool)
		q.Grip, q.GrabCool = round3(q.Grip), round3(q.GrabCool)
		players[i] = &q
	}
	s.Players = players
	s.Sandal.X, s.Sandal.Y, s.Sandal.Z = round3(s.Sandal.X), round3(s.Sandal.Y), round3(s.Sandal.Z)
	s.Timer, s.Progress = round3(s.Timer), round3(s.Progress)
	return s
}

func round3(v float64) float64 { return math.Round(v*1000) / 1000 }
