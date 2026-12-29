package game

import (
	"encoding/json"
	"math"
	"testing"
)

// chase returns a 3v3 match of idle humans with the stack already down.
func chase() *Match {
	cfg := DefaultConfig(3)
	cfg.Obstacles = nil
	m := New(cfg, 0, 1, 2, 3, 4, 5)
	m.knockDown()
	for _, p := range m.Players {
		p.X, p.Z = -10, float64(p.ID)-3
	}
	m.Sandal = Sandal{X: 10, Z: 0, State: SandalLoose, Holder: -1, target: -1}
	return m
}

// incoming puts a shot that will reach player p on the next step.
func incoming(m *Match, p *Player) {
	m.Sandal = Sandal{X: p.X + 0.5, Y: 0.8, Z: p.Z, State: SandalShot, Holder: -1, target: -1, vx: -12}
}

func almostBuilt(m *Match) map[int]Input {
	p := m.Players[0]
	p.X, p.Z = 1, 0
	m.builder, p.Building = 0, true
	m.Placed, m.Progress = 2, 0.999
	return map[int]Input{0: {Interact: true}}
}

func TestThrowKnocksStackDown(t *testing.T) {
	m := New(DefaultConfig(3), 0)
	m.Step(map[int]Input{0: {Aim: 0, Power: 0.6, Throw: true}})
	for i := 0; i < 90 && m.Phase == PhaseThrow; i++ {
		m.Step(nil)
	}
	if m.Phase != PhaseChase || m.Standing {
		t.Fatalf("phase %s standing %v", m.Phase, m.Standing)
	}
}

// Too hard a throw sails over the stack.
func TestHardThrowFliesOver(t *testing.T) {
	m := New(DefaultConfig(3), 0)
	m.Step(map[int]Input{0: {Aim: 0, Power: 1, Throw: true}})
	for i := 0; i < 90 && m.Attempts == 3; i++ {
		m.Step(nil)
	}
	if !m.Standing || m.Attempts != 2 {
		t.Fatalf("standing %v attempts %d", m.Standing, m.Attempts)
	}
}

// The strengths that knock the stack over are a narrow band in the middle.
func TestOpeningThrowNeedsItsStrength(t *testing.T) {
	for _, c := range []struct {
		power float64
		knock bool
	}{{0.3, false}, {0.42, false}, {0.5, true}, {0.56, true}, {0.62, true}, {0.7, false}, {0.85, false}} {
		m := New(DefaultConfig(3), 0)
		m.Step(map[int]Input{0: {Aim: 0, Power: c.power, Throw: true}})
		for i := 0; i < 120 && m.Phase == PhaseThrow && m.Attempts == 3; i++ {
			m.Step(nil)
		}
		if m.Standing == c.knock {
			t.Errorf("power %v: standing %v", c.power, m.Standing)
		}
	}
}

// From 10 m a soft throw no longer reaches the stack.
func TestWeakThrowFallsShort(t *testing.T) {
	m := New(DefaultConfig(3), 0)
	m.Step(map[int]Input{0: {Aim: 0, Power: 0.1, Throw: true}})
	for i := 0; i < 90 && m.Attempts == 3; i++ {
		m.Step(nil)
	}
	if m.Phase != PhaseThrow || m.Attempts != 2 {
		t.Fatalf("phase %s attempts %d", m.Phase, m.Attempts)
	}
}

// Props must not sit on the stack, in the throwing lane, on a starting place
// or on each other.
func TestObstaclesLeaveRoomToPlay(t *testing.T) {
	const player = 0.35
	for i := range 12 {
		size, place := []int{3, 5, 7}[i%3], []string{Kampung, School, Lounge, Beach}[i/3]
		m := New(MapConfig(size, place))
		c := m.Cfg
		for i, o := range c.Obstacles {
			if math.Abs(o.X)+o.R > c.FieldHalfW || math.Abs(o.Z)+o.R > c.FieldHalfH {
				t.Errorf("%s %dv%d: %s is off the field", place, size, size, o.Kind)
			}
			if math.Hypot(o.X, o.Z) < c.BuildReach+o.R+1 {
				t.Errorf("%s %dv%d: %s crowds the stack", place, size, size, o.Kind)
			}
			if o.X > c.LineX-1 && o.X < 1 && math.Abs(o.Z) < o.R+1.5 {
				t.Errorf("%s %dv%d: %s is in the throwing lane", place, size, size, o.Kind)
			}
			for _, p := range m.Players {
				if math.Hypot(o.X-p.X, o.Z-p.Z) < o.R+player-1e-9 {
					t.Errorf("%s %dv%d: player %d starts inside %s", place, size, size, p.ID, o.Kind)
				}
			}
			for _, q := range c.Obstacles[i+1:] {
				if math.Hypot(o.X-q.X, o.Z-q.Z) < o.R+q.R+2*player {
					t.Errorf("%s %dv%d: no way between %s and %s", place, size, size, o.Kind, q.Kind)
				}
			}
		}
	}
}

func TestAllAttemptsMissedEndsRoundWithoutPoint(t *testing.T) {
	m := New(DefaultConfig(3), 0, 1, 2)
	for i := 0; i < 9; i++ {
		m.miss()
	}
	if m.Phase != PhaseRoundEnd || m.Score != [2]int{} || m.RoundWon != 1 {
		t.Fatalf("phase %s score %v won %d", m.Phase, m.Score, m.RoundWon)
	}
}

func TestAttemptNotThrownInTimeIsLost(t *testing.T) {
	m := New(DefaultConfig(3), 0)
	for i := 0; i < int(m.Cfg.ThrowTimeLimit*TickRate)+1; i++ {
		m.Step(nil)
	}
	if m.Attempts != 2 {
		t.Fatalf("attempts %d", m.Attempts)
	}
}

func TestShotEliminatesAttackerButNeverDefender(t *testing.T) {
	m := chase()
	incoming(m, m.Players[1])
	m.Step(nil)
	if m.Players[1].Alive {
		t.Fatal("attacker survived")
	}
	incoming(m, m.Players[4])
	m.Step(nil)
	if !m.Players[4].Alive {
		t.Fatal("teammate eliminated")
	}
}

func TestPassAndLooseSandalDoNotEliminate(t *testing.T) {
	for _, state := range []string{SandalPass, SandalLoose} {
		m := chase()
		incoming(m, m.Players[0])
		m.Sandal.State, m.Sandal.target = state, 4
		m.Step(nil)
		if !m.Players[0].Alive {
			t.Fatalf("%s eliminated", state)
		}
	}
}

func TestHitOnBuilderBeatsCompletion(t *testing.T) {
	m := chase()
	in := almostBuilt(m)
	incoming(m, m.Players[0])
	m.Step(in)
	if m.Placed != 2 || m.Score[0] != 0 || m.Players[0].Alive {
		t.Fatalf("placed %d score %v", m.Placed, m.Score)
	}
}

func TestLastAttackerHitLoses(t *testing.T) {
	m := chase()
	in := almostBuilt(m)
	m.Players[1].Alive, m.Players[2].Alive = false, false
	incoming(m, m.Players[0])
	m.Step(in)
	if m.Phase != PhaseRoundEnd || m.RoundWon != 1 {
		t.Fatalf("phase %s won %d", m.Phase, m.RoundWon)
	}
}

func TestOtherAttackerHitSameTickStillWins(t *testing.T) {
	m := chase()
	in := almostBuilt(m)
	incoming(m, m.Players[1])
	m.Step(in)
	if m.Score[0] != 1 || m.RoundWon != 0 {
		t.Fatalf("score %v", m.Score)
	}
}

func TestCompletionBeatsTimeout(t *testing.T) {
	m := chase()
	in := almostBuilt(m)
	m.Timer = dt
	m.Step(in)
	if m.Score[0] != 1 {
		t.Fatalf("score %v", m.Score)
	}
}

func TestTimeoutWithSandalInAir(t *testing.T) {
	m := chase()
	m.Timer = dt
	m.Sandal = Sandal{X: 5, Y: 1, State: SandalShot, Holder: -1, vx: 12, target: -1}
	m.Step(nil)
	if m.Phase != PhaseRoundEnd || m.RoundWon != 1 {
		t.Fatalf("phase %s", m.Phase)
	}
}

func TestMovingCancelsPlacementButKeepsPlaced(t *testing.T) {
	m := chase()
	in := almostBuilt(m)
	m.Progress = 0.5
	in[0] = Input{Interact: true, MX: 1}
	m.Step(in)
	if m.Placed != 2 || m.Progress != 0 || m.Players[0].Building {
		t.Fatalf("placed %d progress %v", m.Placed, m.Progress)
	}
}

func TestHolderCannotMove(t *testing.T) {
	m := chase()
	m.hold(3)
	x := m.Players[3].X
	m.Step(map[int]Input{3: {MX: 1, Dodge: true}})
	if m.Players[3].X != x {
		t.Fatal("holder moved")
	}
}

func TestDodgeWaitsForItsCooldown(t *testing.T) {
	m := chase()
	p := m.Players[0]
	in := map[int]Input{0: {MX: 1, Dodge: true}}
	m.Step(in)
	if !p.Dodging || p.DodgeCool != m.Cfg.DodgeCooldown {
		t.Fatalf("dodging %v cool %v", p.Dodging, p.DodgeCool)
	}
	for i := 0; i < int(m.Cfg.DodgeCooldown*TickRate)/2; i++ {
		m.Step(nil)
	}
	m.Step(in)
	if p.Dodging || p.DodgeCool <= 0 {
		t.Fatalf("dodged during cooldown: %v %v", p.Dodging, p.DodgeCool)
	}
	for i := 0; i < int(m.Cfg.DodgeCooldown*TickRate); i++ {
		m.Step(nil)
	}
	m.Step(in)
	if !p.Dodging {
		t.Fatal("cannot dodge after the cooldown")
	}
}

func TestAttackerCannotPickUp(t *testing.T) {
	m := chase()
	m.Sandal.X, m.Sandal.Z = m.Players[0].X, m.Players[0].Z
	m.Step(map[int]Input{0: {Interact: true}})
	if m.Sandal.Holder != -1 {
		t.Fatal("attacker holds sandal")
	}
}

func TestPickupGoesToNearestDefender(t *testing.T) {
	m := chase()
	m.Players[3].X, m.Players[3].Z = 9.2, 0
	m.Players[4].X, m.Players[4].Z = 10.3, 0
	m.Step(map[int]Input{3: {Interact: true}, 4: {Interact: true}})
	if m.Sandal.Holder != 4 {
		t.Fatalf("holder %d", m.Sandal.Holder)
	}
}

func TestPassReachesTeammate(t *testing.T) {
	m := chase()
	a, b := m.Players[3], m.Players[4]
	a.X, a.Z, b.X, b.Z = 0, 5, 8, 5
	m.hold(3)
	m.Step(map[int]Input{3: {Aim: 0, Pass: true}})
	for i := 0; i < 60 && m.Sandal.Holder < 0; i++ {
		m.Step(nil)
	}
	if m.Sandal.Holder != 4 {
		t.Fatalf("holder %d state %s", m.Sandal.Holder, m.Sandal.State)
	}
}

func TestOutOfBoundsAndStaleRecovery(t *testing.T) {
	m := chase()
	m.Sandal = Sandal{X: m.Cfg.FieldHalfW - 0.1, Y: 1, State: SandalShot, Holder: -1, vx: 16, target: -1}
	m.Step(nil)
	if math.Abs(m.Sandal.X) > m.Cfg.FieldHalfW-1 || m.Sandal.State != SandalLoose {
		t.Fatalf("x %v", m.Sandal.X)
	}
	for i := 0; i < int(m.Cfg.StaleTime*TickRate)+2; i++ {
		m.Step(nil)
	}
	if m.Sandal.X != 0 || m.Sandal.Z != 3 {
		t.Fatalf("not recovered: %v %v", m.Sandal.X, m.Sandal.Z)
	}
}

func TestLeavingWhileBuildingAndHolding(t *testing.T) {
	m := chase()
	almostBuilt(m)
	m.SetBot(0, true)
	if m.Progress != 0 || m.Placed != 2 || m.Players[0].Building {
		t.Fatal("partial placement kept")
	}
	m.hold(3)
	m.SetBot(3, true)
	if m.Sandal.Holder != 3 {
		t.Fatal("bot lost the sandal")
	}
}

func TestInvalidInputIsSanitized(t *testing.T) {
	m := chase()
	x := m.Players[0].X
	m.Step(map[int]Input{0: {MX: 1000, MZ: math.NaN(), Power: math.Inf(1)}, 99: {Throw: true}})
	if d := m.Players[0].X - x; d > m.Cfg.AttackerSpeed*dt+1e-9 {
		t.Fatalf("moved %v", d)
	}
}

func TestTiebreak(t *testing.T) {
	cases := []struct {
		score  [2]int
		sec    [2]float64
		winner int
	}{
		{[2]int{2, 1}, [2]float64{}, 0},
		{[2]int{2, 2}, [2]float64{50, 40}, 1},
		{[2]int{0, 0}, [2]float64{}, -1},
		{[2]int{1, 1}, [2]float64{30, 30}, -1},
	}
	for _, c := range cases {
		m := chase()
		m.Score, m.RebuildSec, m.Round = c.score, c.sec, m.Cfg.Rounds+1
		m.nextRound()
		if m.Phase != PhaseMatchEnd || m.Winner != c.winner {
			t.Errorf("%v %v: winner %d", c.score, c.sec, m.Winner)
		}
	}
	m := chase()
	m.Score, m.Round = [2]int{1, 1}, m.Cfg.Rounds-1
	m.nextRound()
	if m.Phase != PhaseThrow {
		t.Fatal("tie did not go to extra rounds")
	}
}

// A match ends early only once the team behind could not even draw level.
func TestEndsEarlyWhenDecided(t *testing.T) {
	cases := []struct {
		round, attacking int
		score            [2]int
		over             bool
	}{
		{3, 1, [2]int{2, 0}, true},  // team 1 has one attack left, two behind
		{3, 1, [2]int{1, 0}, false}, // that attack can level it
		{2, 0, [2]int{2, 0}, false}, // team 1 has two attacks left
		{4, 0, [2]int{2, 0}, true},
		{4, 0, [2]int{2, 1}, false}, // the last round is team 1's
		{4, 0, [2]int{3, 1}, true},
		{3, 1, [2]int{0, 2}, true}, // team 0 has one attack left, two behind
		{5, 1, [2]int{1, 1}, false},
	}
	for _, c := range cases {
		m := chase()
		m.Round, m.AttackTeam, m.Score = c.round, c.attacking, c.score
		if got := m.decided(); got != c.over {
			t.Errorf("after round %d at %v: decided %v", c.round+1, c.score, got)
		}
		m.nextRound()
		if c.over != (m.Phase == PhaseMatchEnd) && c.round+1 < m.Cfg.Rounds {
			t.Errorf("after round %d at %v: phase %s", c.round+1, c.score, m.Phase)
		}
	}
}

// Full bot matches must finish, stay in bounds, and replay identically.
func TestBotMatchesTerminateAndAreDeterministic(t *testing.T) {
	for _, size := range []int{3, 5, 7} {
		var knock, hit, place, won, lost, recover int
		for seed := uint64(1); seed <= 20; seed++ {
			cfg := DefaultConfig(size)
			cfg.Seed = seed
			a, b := New(cfg), New(cfg)
			for i := 0; a.Phase != PhaseMatchEnd; i++ {
				if i > 30*60*20 {
					t.Fatalf("size %d seed %d did not finish", size, seed)
				}
				events := a.Step(nil)
				b.Step(nil)
				for _, e := range events {
					switch e.Type {
					case "knockdown":
						knock++
					case "hit":
						hit++
					case "place":
						place++
					case "recover":
						recover++
					case "roundEnd":
						if a.RoundWon == a.AttackTeam {
							won++
						} else {
							lost++
						}
					}
				}
				for _, p := range a.Players {
					if math.Abs(p.X) > cfg.FieldHalfW || math.Abs(p.Z) > cfg.FieldHalfH {
						t.Fatalf("player out of bounds %+v", p)
					}
				}
			}
			x, _ := json.Marshal(a.Snapshot(nil))
			y, _ := json.Marshal(b.Snapshot(nil))
			if string(x) != string(y) {
				t.Fatalf("size %d seed %d not deterministic", size, seed)
			}
		}
		t.Logf("%dv%d: knockdowns %d, hits %d, placements %d, attack wins %d, defence wins %d, stale recoveries %d",
			size, size, knock, hit, place, won, lost, recover)
	}
}

// Reaching a loose sandal is enough for a defender; an attacker never takes it.
func TestDefenderPicksUpByReaching(t *testing.T) {
	for _, id := range []int{0, 3} {
		m := chase()
		p := m.Players[id]
		m.Sandal = Sandal{X: p.X + 0.5, Z: p.Z, State: SandalLoose, Holder: -1, target: -1}
		m.stepPickup()
		if got, want := m.Sandal.Holder == id, p.Team != m.AttackTeam; got != want {
			t.Fatalf("player %d holds the sandal: %v, want %v", id, got, want)
		}
	}
}

func TestPredictorSlidesToACorrectionAndJumpsAReset(t *testing.T) {
	p := NewPredictor(DefaultConfig(3))
	at := func(x float64) Correction {
		return Correction{Phase: PhaseChase, Holder: -1, You: Player{Team: 1, X: x, Alive: true}, Seq: 1, Ran: 1}
	}
	p.Correct(at(5))
	p.Correct(at(5.5))
	if got, _ := p.Draw(1, 0); got.X != 5 {
		t.Fatalf("jumped to the correction: %v", got.X)
	}
	if got, _ := p.Draw(1, 0.1); got.X <= 5.2 || got.X >= 5.5 {
		t.Fatalf("not sliding toward it: %v", got.X)
	}
	p.Correct(at(-5))
	if got, _ := p.Draw(1, 0); got.X != -5 {
		t.Fatalf("slid across the field: %v", got.X)
	}
}
