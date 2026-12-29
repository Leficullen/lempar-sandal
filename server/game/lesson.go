package game

import "math"

// The steps of the lesson, in order.
const (
	LessonWalk   = "walk"
	LessonThrow  = "throw"
	LessonBuild  = "build"
	LessonDodge  = "dodge"
	LessonPickup = "pickup"
	LessonPass   = "pass"
	LessonHit    = "hit"
	LessonDone   = "done"
)

var lessonSteps = []string{LessonWalk, LessonThrow, LessonBuild, LessonDodge,
	LessonPickup, LessonPass, LessonHit, LessonDone}

// The children in the lesson. The learner plays; the other two are scripted.
const (
	learner = 0
	friend  = 1
	rival   = 2
)

const (
	praiseTime   = 1.5 // between solving a step and the next one
	windUpTime   = 1.8 // the rival aims this long before throwing
	earlyDodge   = 0.6 // a dodge this close to the release still counts
	slowThrow    = 8.5
	walkReach    = 0.8
	assistMisses = 3 // misses before a throwing step gets easier
	// Outside these an opening throw at the stack is short, or sails over.
	weakThrow, hardThrow = 0.46, 0.66
)

// Point is a place on the field.
type Point struct {
	X float64 `json:"x"`
	Z float64 `json:"z"`
}

// LessonState is what the client needs to show the current step. The words are
// the client's; Tip only names what just went wrong.
type LessonState struct {
	Step   string `json:"step"`
	Index  int    `json:"index"`
	Total  int    `json:"total"` // steps to do, "done" not counted
	Solved bool   `json:"solved"`
	Tip    string `json:"tip"`             // "", "missed", "hit", "useDodge", "usePass", "aimFriend"
	Cast   []int  `json:"cast"`            // the children on the field in this step
	Target *Point `json:"target"`          // where to look, if anywhere
	Drill  *Drill `json:"drill,omitempty"` // only on the training field
}

// Lesson is a guided practice for one player: one action per step, nothing to
// lose, and the next step only when the current one is done. It uses the match's
// own movement, throwing and catching, without its clock or rounds.
type Lesson struct {
	m      *Match
	index  int
	solved float64 // seconds of praise left
	retry  float64 // seconds until the exercise is set up again
	wind   float64 // seconds until the rival throws
	tip    string
	misses int
	dodged bool
	side   float64 // which way the runner is going
	// strength is that of the learner's last throw.
	strength float64
	skip     bool
}

// NewLesson starts at the first step. The learner is player 0.
func NewLesson() *Lesson {
	cfg := DefaultConfig(3)
	cfg.TeamSize = 2
	l := &Lesson{m: New(cfg, learner)}
	l.enter(0)
	return l
}

// Config is the lesson's field and tuning.
func (l *Lesson) Config() Config { return l.m.Cfg }

// Skip moves to the next step on the next tick.
func (l *Lesson) Skip() { l.skip = true }

// Snapshot is the match snapshot with the lesson's state added.
func (l *Lesson) Snapshot(events []Event) Snapshot {
	s := l.m.Snapshot(events)
	state := &LessonState{
		Step: lessonSteps[l.index], Index: l.index, Total: len(lessonSteps) - 1,
		Solved: l.solved > 0, Tip: l.tip,
	}
	at := func(id int) *Point { return &Point{l.m.Players[id].X, l.m.Players[id].Z} }
	switch state.Step {
	case LessonWalk:
		state.Cast, state.Target = []int{learner}, &Point{-4, -2.5}
	case LessonThrow, LessonBuild:
		state.Cast, state.Target = []int{learner}, &Point{0, 0}
	case LessonDodge:
		state.Cast = []int{learner, rival}
	case LessonPickup:
		state.Cast = []int{learner}
		if l.m.Sandal.Holder < 0 {
			state.Target = &Point{l.m.Sandal.X, l.m.Sandal.Z}
		}
	case LessonPass:
		state.Cast, state.Target = []int{learner, friend}, at(friend)
	case LessonHit:
		state.Cast = []int{learner, rival}
		if l.m.Players[rival].Alive {
			state.Target = at(rival)
		}
	default:
		state.Cast = []int{learner}
	}
	if state.Solved {
		state.Target = nil
	}
	s.Lesson = state
	return s
}

// enter sets the field up for a step.
func (l *Lesson) enter(index int) {
	m := l.m
	l.index = min(index, len(lessonSteps)-1)
	l.solved, l.retry, l.wind, l.tip, l.misses, l.side = 0, 0, 0, "", 0, 1
	m.stopBuilding()
	m.Cfg.StackRadius, m.Cfg.StackSpeed = DefaultConfig(3).StackRadius, DefaultConfig(3).StackSpeed
	m.Phase, m.AttackTeam, m.Standing, m.Placed = PhaseChase, 0, true, 0
	m.Thrower, m.Attempts, m.Timer = learner, m.Cfg.Attempts, m.Cfg.ChaseTime
	for i, p := range m.Players {
		p.Alive, p.Moving, p.Dodging, p.dodgeLeft, p.DodgeCool = true, false, false, 0, 0
		// Out of the way until the step puts them somewhere.
		p.X, p.Z, p.Yaw = -m.Cfg.FieldHalfW+1, -m.Cfg.FieldHalfH+1+float64(i), 0
	}
	l.hideSandal()

	switch lessonSteps[l.index] {
	case LessonWalk:
		l.place(learner, -7, 0, 0)
	case LessonThrow:
		m.Phase = PhaseThrow
		m.giveThrower()
	case LessonBuild:
		m.Standing = false
		l.place(learner, -5, 1, 0)
	case LessonDodge:
		m.Standing = false
		l.place(learner, -1, 1.2, 0)
		l.place(rival, 5, 1.2, math.Pi)
		l.serve()
	case LessonPickup:
		m.Standing, m.AttackTeam = false, 1
		l.place(learner, -3, -1, 0)
		m.Sandal = Sandal{X: 1, Z: -1.5, State: SandalLoose, Holder: -1, target: -1}
	case LessonPass:
		m.Standing, m.AttackTeam = false, 1
		l.place(learner, -2, 0, 0)
		l.place(friend, 4, 1.5, math.Pi)
		l.give(learner)
	case LessonHit:
		m.Standing, m.AttackTeam = false, 1
		l.place(learner, -1.5, 0, 0)
		l.place(rival, 4, 0, math.Pi/2)
		l.give(learner)
	default:
		l.place(learner, -3, 0, 0)
	}
}

func (l *Lesson) place(id int, x, z, yaw float64) {
	p := l.m.Players[id]
	p.X, p.Z, p.Yaw = x, z, yaw
}

// hideSandal puts the sandal under the ground, for steps that do not use it.
func (l *Lesson) hideSandal() {
	l.m.Sandal = Sandal{Y: -5, State: SandalLoose, Holder: -1, target: -1}
}

// give puts the sandal in a child's hand without announcing a pickup.
func (l *Lesson) give(id int) {
	p := l.m.Players[id]
	l.m.Sandal = Sandal{State: SandalHeld, Holder: id, X: p.X, Y: 1, Z: p.Z, target: -1}
}

// serve hands the rival the sandal and starts aiming at the learner.
func (l *Lesson) serve() {
	l.give(rival)
	l.wind, l.dodged = windUpTime, false
	l.m.emit("aim", rival)
}

// Advance moves the lesson one tick with the learner's input.
func (l *Lesson) Advance(in Input) []Event {
	m := l.m
	m.events = nil
	m.Tick++
	if in.Throw && m.Sandal.Holder == learner {
		l.strength = in.Power
	}
	if l.skip {
		l.skip = false
		l.enter(l.index + 1)
		return m.events
	}
	cmds := make([]Input, len(m.Players))
	cmds[learner] = sanitize(in)
	l.script(cmds)
	for i, p := range m.Players {
		m.act(p, cmds[i])
	}
	l.moveSandal(cmds)

	if l.solved > 0 {
		if l.solved -= dt; l.solved <= 0 {
			l.enter(l.index + 1)
		}
		return m.events
	}
	if l.retry > 0 {
		if l.retry -= dt; l.retry <= 0 {
			l.again()
		}
		return m.events
	}
	l.judge(cmds)
	return m.events
}

// script is what the other children do.
func (l *Lesson) script(cmds []Input) {
	m := l.m
	switch lessonSteps[l.index] {
	case LessonDodge:
		p, you := m.Players[rival], m.Players[learner]
		aim := math.Atan2(you.Z-p.Z, you.X-p.X)
		cmds[rival].Aim = aim
		if m.Sandal.Holder != rival || l.solved > 0 || l.wind <= 0 {
			return
		}
		if l.wind -= dt; l.wind <= 0 {
			m.launch(p, aim, slowThrow, 2.2, SandalShot, -1)
		}
	case LessonHit:
		p := m.Players[rival]
		if l.solved > 0 || l.misses >= assistMisses {
			return // stands still once it has been hard enough
		}
		if p.Z > 2.5 {
			l.side = -1
		} else if p.Z < -2.5 {
			l.side = 1
		}
		cmds[rival].MZ = 0.4 * l.side
	}
}

// moveSandal flies, catches and picks up as a match would.
func (l *Lesson) moveSandal(cmds []Input) {
	m := l.m
	m.Sandal.idle = 0 // nothing is put back by itself in a lesson
	if m.Phase != PhaseThrow {
		m.stepSandal()
		m.stepPickup()
		if lessonSteps[l.index] == LessonBuild {
			m.stepRebuild(cmds)
		}
		return
	}
	if m.Sandal.State == SandalShot {
		m.flySandal()
		if m.topples() {
			m.knockDown()
		}
	}
}

// judge looks for the end of an attempt: solved, or to be tried again.
func (l *Lesson) judge(cmds []Input) {
	m := l.m
	you, s := m.Players[learner], &m.Sandal
	switch lessonSteps[l.index] {
	case LessonWalk:
		if math.Hypot(you.X+4, you.Z+2.5) < walkReach {
			l.solve()
		}
	case LessonThrow:
		switch {
		case !m.Standing:
			l.solve()
		case s.State == SandalLoose,
			s.State == SandalShot && math.Hypot(s.vx, s.vz) <= 1:
			m.emit("miss", learner)
			tip := "missed"
			switch {
			case l.strength < weakThrow:
				tip = "tooSoft"
			case l.strength > hardThrow:
				tip = "tooHard"
			}
			l.fail(tip, 0.8)
		}
	case LessonBuild:
		if m.Placed >= 3 {
			m.Standing = true
			m.stopBuilding()
			l.solve()
		}
	case LessonDodge:
		inFlight := s.State == SandalShot
		if you.Dodging && (inFlight || s.Holder == rival && l.wind < earlyDodge) {
			l.dodged = true
		}
		switch {
		case !you.Alive:
			l.fail("hit", 1.8)
		case s.State == SandalLoose && l.dodged:
			l.solve()
		case s.State == SandalLoose:
			l.fail("useDodge", 1.0)
		}
	case LessonPickup:
		if s.Holder == learner {
			l.solve()
		}
	case LessonPass:
		switch {
		case s.Holder == friend:
			l.solve()
		case s.State == SandalLoose:
			l.fail("usePass", 1.0)
		case s.Holder == learner && cmds[learner].Pass:
			l.tip = "aimFriend" // nobody was where the mouse pointed
		}
	case LessonHit:
		switch {
		case !m.Players[rival].Alive:
			l.solve()
		case s.State == SandalLoose:
			l.fail("missed", 1.0)
		}
	}
}

func (l *Lesson) solve() { l.solved, l.tip = praiseTime, "" }

func (l *Lesson) fail(tip string, wait float64) {
	l.tip, l.retry = tip, wait
	l.misses++
}

// again sets the current exercise up once more, keeping the tip on screen.
func (l *Lesson) again() {
	m := l.m
	switch lessonSteps[l.index] {
	case LessonThrow:
		if l.misses >= assistMisses {
			m.Cfg.StackRadius, m.Cfg.StackSpeed = 1.0, 0
		}
		m.giveThrower()
	case LessonDodge:
		m.Players[learner].Alive = true
		l.serve()
	case LessonPass, LessonHit:
		l.give(learner)
	}
}
