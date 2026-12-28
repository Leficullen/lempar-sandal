package game

import "math"

// The two exercises of the training field, as named in LessonState.Step.
const (
	DrillThrow = "drillThrow" // hit the children who walk about
	DrillDodge = "drillDodge" // stay clear of the sandals thrown at you
)

// Drill is how the exercise is going.
type Drill struct {
	Pace   int `json:"pace"` // 0 slow, 1 middling, 2 fast
	Tries  int `json:"tries"`
	Good   int `json:"good"`   // hits, or throws survived
	Streak int `json:"streak"` // of them in a row, now
	Best   int `json:"best"`   // and at most
}

// drillPace is what changes with the pace of an exercise.
type drillPace struct {
	walk   float64 // how fast the targets go, as a share of a run
	turn   float64 // seconds between their changes of mind
	windUp float64 // how long a thrower aims
	speed  float64 // of the throw
	lead   float64 // how much of your run is allowed for
}

var drillPaces = [3]drillPace{
	{0, 99, 1.5, 8.5, 0},
	{0.45, 2.2, 1.1, 11, 0.5},
	{0.9, 1.1, 0.75, 14, 0.9},
}

const (
	backInHand = 0.7 // seconds until your sandal is back
	backUp     = 1.4 // until a child who was hit stands up again
)

// Practice is the training field: one exercise, over and over, with nothing to
// win or lose. You are player 0; three others are the targets or the throwers.
type Practice struct {
	m       *Match
	kind    string
	pace    drillPace
	drill   Drill
	thrown  bool       // a throw is being watched
	next    float64    // seconds until the next throw can be made
	wind    float64    // seconds until the thrower lets go
	thrower int        // whose throw it is
	down    [6]float64 // by player: seconds until they stand up
	turn    [6]float64 // until a target changes its mind
	heading [6]Point   // where it is going meanwhile
}

// NewPractice opens the training field for DrillThrow or DrillDodge, at a pace
// from 0 to 2.
func NewPractice(kind string, pace int, seed uint64) *Practice {
	cfg := DefaultConfig(3)
	cfg.Seed = seed
	pace = min(max(pace, 0), len(drillPaces)-1)
	p := &Practice{m: New(cfg, 0), kind: kind, pace: drillPaces[pace], drill: Drill{Pace: pace}}
	m := p.m
	m.Phase, m.Standing = PhaseChase, true
	for i, q := range m.Players {
		q.X, q.Z = -cfg.FieldHalfW+1, -cfg.FieldHalfH+1+float64(i)
	}
	if kind == DrillDodge {
		m.AttackTeam = 0
		p.stand(0, 0, 2.6, 0)
		p.stand(3, 7, -5.5, math.Pi)
		p.stand(4, 8.5, 1.5, math.Pi)
		p.stand(5, -7, 5.5, 0)
		p.next = 1
		m.Sandal = Sandal{Y: -5, State: SandalLoose, Holder: -1, target: -1} // out of sight
		return p
	}
	p.kind, m.AttackTeam = DrillThrow, 1
	p.stand(0, -4, 1, 0)
	for id := 3; id < 6; id++ {
		p.reappear(id)
	}
	p.give(0)
	return p
}

// Config is the field and its tuning.
func (p *Practice) Config() Config { return p.m.Cfg }

// Skip does nothing: there are no steps to leave out.
func (p *Practice) Skip() {}

// Snapshot is the match snapshot with the exercise's state added.
func (p *Practice) Snapshot(events []Event) Snapshot {
	s, drill := p.m.Snapshot(events), p.drill
	s.Lesson = &LessonState{Step: p.kind, Cast: []int{0, 3, 4, 5}, Drill: &drill}
	return s
}

func (p *Practice) stand(id int, x, z, yaw float64) {
	q := p.m.Players[id]
	q.X, q.Z, q.Yaw = x, z, yaw
	p.m.confine(q)
}

func (p *Practice) give(id int) {
	q := p.m.Players[id]
	p.m.Sandal = Sandal{State: SandalHeld, Holder: id, X: q.X, Y: 1, Z: q.Z, target: -1}
}

// clear reports whether nothing stands between two places.
func (p *Practice) clear(x, z, tx, tz float64) bool {
	dx, dz := tx-x, tz-z
	length := math.Hypot(dx, dz)
	if length < 1e-6 {
		return true
	}
	dx, dz = dx/length, dz/length
	for _, o := range p.m.Cfg.Obstacles {
		along := clamp((o.X-x)*dx+(o.Z-z)*dz, 0, length)
		if math.Hypot(x+dx*along-o.X, z+dz*along-o.Z) < o.R+0.35 {
			return false
		}
	}
	return true
}

// reappear puts a target somewhere new, in reach and in plain sight.
func (p *Practice) reappear(id int) {
	m := p.m
	you, q := m.Players[0], m.Players[id]
	for range 40 {
		angle, far := m.rng.Float64()*2*math.Pi, 3.5+m.rng.Float64()*4
		x, z := you.X+math.Cos(angle)*far, you.Z+math.Sin(angle)*far
		if math.Abs(x) > m.Cfg.FieldHalfW-1 || math.Abs(z) > m.Cfg.FieldHalfH-1 || math.Hypot(x, z) < 1.2 ||
			!p.clear(you.X, you.Z, x, z) {
			continue
		}
		crowded := false
		for other := 3; other < 6; other++ {
			o := m.Players[other]
			crowded = crowded || other != id && math.Hypot(o.X-x, o.Z-z) < 1.5
		}
		if !crowded {
			q.X, q.Z = x, z
			break
		}
	}
	m.confine(q)
	q.Alive, q.Moving, q.Yaw = true, false, math.Atan2(you.Z-q.Z, you.X-q.X)
	p.turn[id] = 0
}

// Advance moves the exercise one tick with your input.
func (p *Practice) Advance(in Input) []Event {
	m := p.m
	m.events = nil
	m.Tick++
	in = sanitize(in)
	in.Pass, in.Interact = false, false // nobody to pass to, nothing to build
	cmds := make([]Input, len(m.Players))
	cmds[0] = in
	for id := range p.down {
		if p.down[id] > 0 {
			if p.down[id] -= dt; p.down[id] <= 0 {
				m.Players[id].Alive = true
				if p.kind == DrillThrow {
					p.reappear(id)
				}
			}
		}
	}
	if p.kind == DrillThrow {
		p.walkTargets(cmds)
	} else {
		p.runThrower(cmds)
	}
	held := m.Sandal.Holder == 0
	for i, q := range m.Players {
		m.act(q, cmds[i])
	}
	if held && m.Sandal.Holder < 0 {
		p.thrown = true
	}
	m.Sandal.idle = 0 // nothing is put back by itself here
	m.stepSandal()
	p.judge()
	return m.events
}

// walkTargets sends each target strolling, turning now and then.
func (p *Practice) walkTargets(cmds []Input) {
	m := p.m
	for id := 3; id < 6; id++ {
		if !m.Players[id].Alive || p.pace.walk == 0 {
			continue
		}
		if p.turn[id] -= dt; p.turn[id] <= 0 {
			p.turn[id] = p.pace.turn * (0.6 + 0.8*m.rng.Float64())
			angle := m.rng.Float64() * 2 * math.Pi
			p.heading[id] = Point{math.Cos(angle), math.Sin(angle)}
		}
		q, h := m.Players[id], &p.heading[id]
		if math.Abs(q.X+h.X*2) > m.Cfg.FieldHalfW-0.5 {
			h.X = -h.X
		}
		if math.Abs(q.Z+h.Z*2) > m.Cfg.FieldHalfH-0.5 {
			h.Z = -h.Z
		}
		cmds[id].MX, cmds[id].MZ = h.X*p.pace.walk, h.Z*p.pace.walk
	}
}

// runThrower has the children round you take turns, picked at random among those
// who can see you.
func (p *Practice) runThrower(cmds []Input) {
	m, you := p.m, p.m.Players[0]
	aim := func(id int) float64 {
		q := m.Players[id]
		x, z := you.X, you.Z
		if you.Moving {
			ahead := p.pace.lead * m.Cfg.AttackerSpeed * math.Hypot(x-q.X, z-q.Z) / p.pace.speed
			x, z = x+math.Cos(you.Yaw)*ahead, z+math.Sin(you.Yaw)*ahead
		}
		return math.Atan2(z-q.Z, x-q.X)
	}
	if m.Sandal.Holder >= 3 {
		cmds[p.thrower].Aim = aim(p.thrower)
		if p.wind -= dt; p.wind <= 0 {
			from := m.Players[p.thrower]
			// Fast enough to get there: a slow sandal lands after some 6 m.
			speed := math.Max(p.pace.speed, math.Hypot(you.X-from.X, you.Z-from.Z)/0.6)
			m.launch(from, cmds[p.thrower].Aim, speed, 2.2, SandalShot, -1)
			p.thrown = true
		}
		return
	}
	if p.thrown || !you.Alive {
		return
	}
	if p.next -= dt; p.next > 0 {
		return
	}
	var sees []int
	for id := 3; id < 6; id++ {
		if p.clear(m.Players[id].X, m.Players[id].Z, you.X, you.Z) {
			sees = append(sees, id)
		}
	}
	if len(sees) == 0 {
		sees = []int{3, 4, 5}
	}
	p.thrower = sees[m.rng.IntN(len(sees))]
	p.give(p.thrower)
	p.wind = p.pace.windUp
	m.emit("aim", p.thrower)
}

// judge counts a throw once the sandal has done its work.
func (p *Practice) judge() {
	m := p.m
	if p.thrown && m.Sandal.State == SandalLoose {
		p.thrown = false
		p.next = backInHand
		hit := false
		for id, q := range m.Players {
			if !q.Alive && p.down[id] <= 0 {
				hit, p.down[id] = true, backUp
			}
		}
		p.drill.Tries++
		if hit == (p.kind == DrillThrow) {
			p.drill.Good++
			p.drill.Streak++
			p.drill.Best = max(p.drill.Best, p.drill.Streak)
		} else {
			p.drill.Streak = 0
			if p.kind == DrillThrow {
				m.emit("miss", 0)
			}
		}
		return
	}
	if p.kind == DrillThrow && !p.thrown && m.Sandal.Holder < 0 {
		if p.next -= dt; p.next <= 0 {
			p.give(0)
		}
	}
}
