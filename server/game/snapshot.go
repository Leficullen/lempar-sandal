package game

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
	// Lesson is set only in the practice lesson.
	Lesson *LessonState `json:"lesson,omitempty"`
}

// Snapshot captures the current state together with the given events.
func (m *Match) Snapshot(events []Event) Snapshot {
	if events == nil {
		events = []Event{}
	}
	return Snapshot{
		Tick: m.Tick, Phase: m.Phase, Round: m.Round, Rounds: m.Cfg.Rounds,
		AttackTeam: m.AttackTeam, Score: m.Score, Winner: m.Winner, RoundWon: m.RoundWon,
		Timer: m.Timer, Thrower: m.Thrower, Attempts: m.Attempts, Placed: m.Placed,
		Progress: m.Progress, Standing: m.Standing, Players: m.Players, Sandal: m.Sandal,
		Events: events,
	}
}
