package game

import (
	"math"
	"math/rand/v2"
)

const dt = 1.0 / TickRate

// Phases of a match.
const (
	PhaseThrow    = "throw"
	PhaseChase    = "chase"
	PhaseRoundEnd = "roundEnd"
	PhaseMatchEnd = "matchEnd"
)

// Sandal states.
const (
	SandalHeld  = "held"
	SandalShot  = "shot" // thrown; can knock the stack or eliminate
	SandalPass  = "pass"
	SandalLoose = "loose"
)

// Input is one player's intent for a tick. Throw, Pass and Dodge are one-shot.
type Input struct {
	MX       float64 `json:"mx"`
	MZ       float64 `json:"mz"`
	Aim      float64 `json:"aim"` // radians, atan2(z, x)
	Power    float64 `json:"power"`
	Throw    bool    `json:"throw"`
	Pass     bool    `json:"pass"`
	Dodge    bool    `json:"dodge"`
	Interact bool    `json:"interact"` // held
	Grab     bool    `json:"grab"`     // one-shot
}

// Player is one child on the field.
type Player struct {
	ID       int     `json:"id"`
	Team     int     `json:"team"`
	Slot     int     `json:"slot"`
	Bot      bool    `json:"bot"`
	X        float64 `json:"x"`
	Z        float64 `json:"z"`
	Yaw      float64 `json:"yaw"`
	Alive    bool    `json:"alive"`
	Moving   bool    `json:"moving"`
	Dodging  bool    `json:"dodging"`
	Building bool    `json:"building"`
	// DodgeCool is the seconds left before this player can dodge again.
	DodgeCool float64 `json:"dodgeCool"`
	// Holds is the child this one has grabbed, HeldBy the one who has grabbed
	// this one; -1 when nobody. Grip is the seconds the hold has left, on the
	// child held, and GrabCool those before this child can grab again.
	Holds    int     `json:"holds"`
	HeldBy   int     `json:"heldBy"`
	Grip     float64 `json:"grip"`
	GrabCool float64 `json:"grabCool"`
	slip     float64 // cannot be grabbed again just yet

	dodgeLeft      float64
	dodgeX, dodgeZ float64
	brain          brain
}

// Sandal is the single throwing sandal.
type Sandal struct {
	X      float64 `json:"x"`
	Y      float64 `json:"y"`
	Z      float64 `json:"z"`
	State  string  `json:"state"`
	Holder int     `json:"holder"` // -1 when nobody
	vx, vy float64
	vz     float64
	target int
	idle   float64
}

// Event tells the client about something that happened during a step.
type Event struct {
	Type   string `json:"type"`
	Player int    `json:"player"`
}

// Match is a full game. All mutation goes through Step and SetBot.
type Match struct {
	Cfg        Config
	Tick       int
	Phase      string
	Round      int // 0-based
	AttackTeam int
	Score      [2]int
	RebuildSec [2]float64
	Winner     int // -1 while running or on a draw
	RoundWon   int // team that won the last round
	Timer      float64
	Thrower    int
	Attempts   int // left for the current thrower
	Placed     int // sandals back on the stack, 0..3
	Progress   float64
	Standing   bool
	Players    []*Player
	Sandal     Sandal

	builder int
	events  []Event
	rng     *rand.Rand

	stats  []Stat // by player id
	dodged []bool // who has dodged the shot now in the air
	by     int    // who last let go of the sandal, or -1
	feeder int    // who passed it to its holder, or -1
}

// New creates a match in the throw phase. Players listed in humans are not bots;
// ids run 0..TeamSize-1 for team 0 and TeamSize..2*TeamSize-1 for team 1.
func New(cfg Config, humans ...int) *Match {
	m := &Match{Cfg: cfg, Winner: -1, RoundWon: -1, rng: rand.New(rand.NewPCG(cfg.Seed, 0x5a7d))}
	for t := 0; t < 2; t++ {
		for s := 0; s < cfg.TeamSize; s++ {
			m.Players = append(m.Players, &Player{ID: t*cfg.TeamSize + s, Team: t, Slot: s, Bot: true})
		}
	}
	m.stats, m.dodged = make([]Stat, len(m.Players)), make([]bool, len(m.Players))
	for _, id := range humans {
		m.SetBot(id, false)
	}
	m.startRound()
	return m
}

// SetBot hands a character to a bot (player left) or back to a human.
func (m *Match) SetBot(id int, bot bool) {
	if id < 0 || id >= len(m.Players) {
		return
	}
	p := m.Players[id]
	if p.Bot == bot {
		return
	}
	p.Bot, p.brain = bot, brain{}
	if m.builder == id {
		m.stopBuilding()
	}
}

func (m *Match) startRound() {
	c := m.Cfg
	m.Phase, m.Timer = PhaseThrow, c.ThrowTimeLimit
	m.Standing, m.Placed, m.Progress, m.builder = true, 0, 0, -1
	m.by, m.feeder = -1, -1
	clear(m.dodged)
	n := float64(c.TeamSize)
	for _, p := range m.Players {
		p.Alive, p.Building, p.Moving, p.Dodging = true, false, false, false
		p.dodgeLeft, p.DodgeCool, p.brain = 0, 0, brain{}
		p.free()
		p.GrabCool, p.slip = 0, 0
		spread := (float64(p.Slot) - (n-1)/2) * 1.6
		if p.Team == m.AttackTeam {
			p.X, p.Z, p.Yaw = c.LineX-1.5, spread, 0
		} else {
			p.X, p.Z, p.Yaw = 4+float64(p.Slot%2)*2, spread*1.3, math.Pi
		}
		m.confine(p) // a starting place may fall inside a prop
	}
	m.Thrower = m.AttackTeam * c.TeamSize
	m.Attempts = c.Attempts
	m.giveThrower()
}

func (m *Match) giveThrower() {
	p := m.Players[m.Thrower]
	p.X, p.Z, p.Yaw = m.Cfg.LineX-0.2, 0, 0
	m.Timer = m.Cfg.ThrowTimeLimit
	m.Sandal = Sandal{State: SandalHeld, Holder: p.ID, X: p.X, Y: 1, Z: p.Z, target: -1}
}

// Step advances one tick. inputs is keyed by player id; bot inputs are ignored.
// The returned events describe this tick only.
func (m *Match) Step(inputs map[int]Input) []Event {
	m.events = nil
	if m.Phase == PhaseMatchEnd {
		return nil
	}
	m.Tick++
	if m.Cfg.Wave.starts(m.Tick) {
		m.emit("wave", -1)
	}
	if m.Phase == PhaseRoundEnd {
		if m.Timer -= dt; m.Timer <= 0 {
			m.nextRound()
		}
		return m.events
	}
	cmds := make([]Input, len(m.Players))
	for i, p := range m.Players {
		if p.Bot {
			cmds[i] = m.think(p)
		} else {
			cmds[i] = sanitize(inputs[p.ID])
		}
	}
	for i, p := range m.Players {
		m.act(p, cmds[i])
	}
	if m.Phase == PhaseThrow {
		m.stepThrowPhase()
		return m.events
	}
	m.stepGrab(cmds)
	m.stepSandal()
	m.watchDodges()
	m.stepPickup()
	m.stepRebuild(cmds)
	m.stepRoundEnd()
	return m.events
}

// sanitize rejects non-finite values and clamps ranges from untrusted clients.
func sanitize(in Input) Input {
	for _, v := range []*float64{&in.MX, &in.MZ, &in.Aim, &in.Power} {
		if math.IsNaN(*v) || math.IsInf(*v, 0) {
			*v = 0
		}
	}
	if l := math.Hypot(in.MX, in.MZ); l > 1 {
		in.MX, in.MZ = in.MX/l, in.MZ/l
	}
	in.Power = clamp(in.Power, 0, 1)
	return in
}

func (m *Match) act(p *Player, in Input) {
	holding := m.Sandal.Holder == p.ID
	held, holds := p.HeldBy, p.Holds
	m.Cfg.stride(p, in, p.Team == m.AttackTeam, holding, m.Phase, m.Tick)
	if held >= 0 && p.HeldBy < 0 { // dodged out of it
		m.release(held, p.ID)
	}
	if holds >= 0 && p.Holds < 0 {
		m.release(p.ID, holds)
	}
	if !p.Alive || !holding {
		return
	}
	c := m.Cfg
	if in.Throw {
		rise := 2.2
		if m.Phase == PhaseThrow {
			rise += c.ThrowLob * math.Max(0, in.Power-c.ThrowLobFrom)
		}
		m.launch(p, in.Aim, c.ThrowMinSpeed+(c.ThrowMaxSpeed-c.ThrowMinSpeed)*in.Power, rise, SandalShot, -1)
	} else if in.Pass && m.Phase == PhaseChase {
		m.pass(p, in.Aim)
	}
}

// stride is one tick of a child's own movement. Predictor runs the very same,
// so that a browser can tell where its child will be; tick tells it the tide.
func (c Config) stride(p *Player, in Input, attacking, holding bool, phase string, tick int) {
	p.Moving = false
	if !p.Alive {
		return
	}
	p.DodgeCool = math.Max(0, p.DodgeCool-dt)
	if holding { // the holder stands still and only turns
		p.Yaw = in.Aim
		return
	}
	speed := c.AttackerSpeed
	if !attacking {
		speed = c.DefenderSpeed
	}
	if c.Wave != nil && p.Z < c.Wave.Edge(tick) {
		speed *= c.Wave.Slow // a dodge leaps over the water, below
	}
	mx, mz := in.MX, in.MZ
	if p.held() {
		speed *= c.GrabSlow
		if in.Dodge && mx == 0 && mz == 0 { // breaking free needs no direction
			mx, mz = math.Cos(p.Yaw), math.Sin(p.Yaw)
		}
	}
	if in.Dodge && p.DodgeCool == 0 && phase == PhaseChase && (mx != 0 || mz != 0) {
		p.free()
		l := math.Hypot(mx, mz)
		p.dodgeX, p.dodgeZ = mx/l, mz/l
		p.dodgeLeft, p.DodgeCool = c.DodgeTime, c.DodgeCooldown
	}
	p.Dodging = p.dodgeLeft > 0
	if p.Dodging {
		p.dodgeLeft -= dt
		mx, mz, speed = p.dodgeX, p.dodgeZ, c.DodgeSpeed
	}
	if mx == 0 && mz == 0 {
		return
	}
	p.Moving = true
	p.Yaw = math.Atan2(mz, mx)
	p.X, p.Z = p.X+mx*speed*dt, p.Z+mz*speed*dt
	c.confine(p, attacking, phase)
}

// confine keeps a child on the field, out of the props and, before the stack
// falls, on their own side of the lines.
func (c Config) confine(p *Player, attacking bool, phase string) {
	const r = 0.35
	p.X = clamp(p.X, -c.FieldHalfW+r, c.FieldHalfW-r)
	p.Z = clamp(p.Z, -c.FieldHalfH+r, c.FieldHalfH-r)
	for _, o := range c.Obstacles {
		p.X, p.Z = pushOut(p.X, p.Z, o.X, o.Z, o.R+r)
	}
	if phase == PhaseThrow {
		if attacking {
			p.X = math.Min(p.X, c.LineX-0.2)
		} else {
			p.X = math.Max(p.X, 2)
		}
	}
}

func (m *Match) confine(p *Player) {
	m.Cfg.confine(p, p.Team == m.AttackTeam, m.Phase)
}

func (m *Match) launch(p *Player, aim, speed, vy float64, state string, target int) {
	s := &m.Sandal
	s.State, s.Holder, s.target, s.idle = state, -1, target, 0
	m.by = p.ID
	clear(m.dodged)
	s.X, s.Y, s.Z = p.X+math.Cos(aim)*0.45, 1, p.Z+math.Sin(aim)*0.45
	s.vx, s.vz, s.vy = math.Cos(aim)*speed, math.Sin(aim)*speed, vy
	kind := "throw"
	if state == SandalPass {
		kind = "pass"
	}
	m.emit(kind, p.ID)
}

// pass sends the sandal to the teammate closest to the aim direction.
func (m *Match) pass(p *Player, aim float64) {
	best, bestDiff := -1, math.Pi/3
	for _, q := range m.Players {
		if q.Team != p.Team || q.ID == p.ID {
			continue
		}
		d := math.Abs(angleDiff(math.Atan2(q.Z-p.Z, q.X-p.X), aim))
		if d < bestDiff {
			best, bestDiff = q.ID, d
		}
	}
	if best < 0 {
		return
	}
	q := m.Players[best]
	dist := math.Hypot(q.X-p.X, q.Z-p.Z)
	t := math.Max(dist/m.Cfg.PassSpeed, 0.15)
	// Arc that comes down at chest height on the receiver.
	m.launch(p, math.Atan2(q.Z-p.Z, q.X-p.X), dist/t, 4.9*t, SandalPass, best)
}

// flySandal moves an airborne or skidding sandal one tick.
func (m *Match) flySandal() {
	s, c := &m.Sandal, m.Cfg
	s.X, s.Z, s.Y = s.X+s.vx*dt, s.Z+s.vz*dt, s.Y+s.vy*dt
	if s.Y > 0 {
		s.vy -= 9.8 * dt
	} else {
		if s.vy < 0 { // landing takes some speed away, then it skids
			s.vx, s.vz = s.vx*0.55, s.vz*0.55
			if s.State == SandalPass {
				s.State = SandalLoose
			}
		}
		s.Y, s.vy = 0, 0
		sp := math.Hypot(s.vx, s.vz)
		if next := sp - 14*dt; next > 0.2 {
			s.vx, s.vz = s.vx*next/sp, s.vz*next/sp
		} else {
			s.vx, s.vz = 0, 0
			s.State = SandalLoose
		}
	}
	for _, o := range c.Obstacles {
		dx, dz := s.X-o.X, s.Z-o.Z
		d := math.Hypot(dx, dz)
		if d >= o.R {
			continue
		}
		s.X, s.Z = pushOut(s.X, s.Z, o.X, o.Z, o.R)
		if d > 1e-6 {
			nx, nz := dx/d, dz/d
			if dot := s.vx*nx + s.vz*nz; dot < 0 {
				s.vx, s.vz = (s.vx-2*dot*nx)*0.4, (s.vz-2*dot*nz)*0.4
			}
		}
	}
	if math.Abs(s.X) > c.FieldHalfW || math.Abs(s.Z) > c.FieldHalfH {
		s.X = clamp(s.X, -c.FieldHalfW+1, c.FieldHalfW-1)
		s.Z = clamp(s.Z, -c.FieldHalfH+1, c.FieldHalfH-1)
		s.Y, s.vx, s.vy, s.vz, s.State = 0, 0, 0, 0, SandalLoose
		m.emit("out", -1)
	}
}

func (m *Match) stepThrowPhase() {
	s := &m.Sandal
	switch s.State {
	case SandalHeld:
		if m.Timer -= dt; m.Timer <= 0 {
			m.miss()
		}
		return
	case SandalShot:
		m.flySandal()
		if m.topples() {
			m.knockDown()
			return
		}
		if s.State == SandalShot && math.Hypot(s.vx, s.vz) > 1 {
			return
		}
	}
	m.miss()
}

// topples reports whether the sandal in flight is knocking the stack over.
func (m *Match) topples() bool {
	s := &m.Sandal
	return s.Y < 0.9 && math.Hypot(s.X, s.Z) < m.Cfg.StackRadius && math.Hypot(s.vx, s.vz) >= m.Cfg.StackSpeed
}

func (m *Match) miss() {
	m.emit("miss", m.Thrower)
	m.Attempts--
	if m.Attempts <= 0 {
		m.Thrower++
		m.Attempts = m.Cfg.Attempts
		if m.Thrower >= (m.AttackTeam+1)*m.Cfg.TeamSize {
			m.Thrower--
			m.Attempts = 0
			m.endRound(1 - m.AttackTeam)
			return
		}
		old := m.Players[m.Thrower-1]
		old.X, old.Z = m.Cfg.LineX-1.5, -m.Cfg.FieldHalfH/2
	}
	m.giveThrower()
}

func (m *Match) knockDown() {
	m.Standing = false
	m.Phase, m.Timer = PhaseChase, m.Cfg.ChaseTime
	s := &m.Sandal
	s.State = SandalLoose // the knocking sandal can no longer eliminate
	s.vx, s.vz = s.vx*0.5, s.vz*0.5
	m.stats[m.Thrower].Knocks++
	m.emit("knockdown", m.Thrower)
}

func (m *Match) stepSandal() {
	s := &m.Sandal
	if s.State == SandalHeld {
		p := m.Players[s.Holder]
		s.X, s.Y, s.Z = p.X, 1, p.Z
		return
	}
	if s.Y > 0 || s.vx != 0 || s.vz != 0 || s.vy != 0 {
		m.flySandal()
	}
	switch s.State {
	case SandalShot:
		if math.Hypot(s.vx, s.vz) < m.Cfg.MinHitSpeed {
			s.State = SandalLoose
		} else {
			m.checkHit()
		}
	case SandalPass:
		q := m.Players[s.target]
		if s.Y < 1.6 && math.Hypot(s.X-q.X, s.Z-q.Z) < 0.8 {
			m.hold(q.ID)
			m.feeder = m.by
		}
	case SandalLoose:
		if s.idle += dt; s.idle >= m.Cfg.StaleTime {
			*s = Sandal{X: 0, Z: 3, State: SandalLoose, Holder: -1, target: -1}
			m.emit("recover", -1)
		}
	}
}

func (m *Match) checkHit() {
	s := &m.Sandal
	if s.Y > 1.6 {
		return
	}
	for _, p := range m.Players {
		if p.Team != m.AttackTeam || !p.Alive || math.Hypot(s.X-p.X, s.Z-p.Z) > m.Cfg.HitRadius {
			continue
		}
		p.Alive, p.Moving, p.Dodging = false, false, false
		m.letGo(p)
		if m.builder == p.ID {
			m.stopBuilding()
		}
		if m.by >= 0 {
			m.stats[m.by].Hits++
			if m.feeder >= 0 && m.feeder != m.by {
				m.stats[m.feeder].Assists++
			}
		}
		s.State = SandalLoose
		s.vx, s.vz, s.vy = -s.vx*0.2, -s.vz*0.2, 1.5
		m.emit("hit", p.ID)
		return
	}
}

func (m *Match) hold(id int) {
	p := m.Players[id]
	m.Sandal = Sandal{State: SandalHeld, Holder: id, X: p.X, Y: 1, Z: p.Z, target: -1}
	m.emit("pickup", id)
}

// stepPickup hands a loose sandal to the nearest defender within reach. There is
// no button for it: walking up to it is enough.
func (m *Match) stepPickup() {
	s := &m.Sandal
	if s.State != SandalLoose || s.Y > 1.2 || s.Y < 0 {
		return
	}
	best, bestD := -1, m.Cfg.PickupReach
	for _, p := range m.Players {
		if p.Team == m.AttackTeam {
			continue
		}
		if d := math.Hypot(s.X-p.X, s.Z-p.Z); d < bestD {
			best, bestD = p.ID, d
		}
	}
	if best >= 0 {
		m.hold(best)
		m.feeder = -1
	}
}

func (m *Match) canBuild(p *Player, in Input) bool {
	return p.Team == m.AttackTeam && p.Alive && in.Interact && !p.Moving && p.HeldBy < 0 &&
		math.Hypot(p.X, p.Z) <= m.Cfg.BuildReach
}

func (m *Match) stopBuilding() {
	if m.builder >= 0 {
		m.Players[m.builder].Building = false
	}
	m.builder, m.Progress = -1, 0
}

func (m *Match) stepRebuild(cmds []Input) {
	if m.builder >= 0 && !m.canBuild(m.Players[m.builder], cmds[m.builder]) {
		done, grabbed := m.Progress, m.Players[m.builder].HeldBy >= 0
		m.stopBuilding()
		if grabbed { // the sandal half set stays for whoever carries on
			m.Progress = done
		}
	}
	if m.builder < 0 {
		for _, p := range m.Players {
			if m.canBuild(p, cmds[p.ID]) {
				m.builder, p.Building = p.ID, true
				break
			}
		}
	}
	if m.builder < 0 {
		return
	}
	m.Progress += dt / m.Cfg.PlaceTime
	if m.Progress >= 1-1e-9 {
		m.Placed++
		m.stats[m.builder].Placed++
		m.Progress = 0
		m.emit("place", m.builder)
	}
}

func (m *Match) stepRoundEnd() {
	m.Timer -= dt
	if m.Placed >= 3 {
		m.RebuildSec[m.AttackTeam] += m.Cfg.ChaseTime - math.Max(m.Timer, 0)
		m.Standing = true
		m.stopBuilding()
		m.endRound(m.AttackTeam)
		return
	}
	alive := false
	for _, p := range m.Players {
		alive = alive || (p.Team == m.AttackTeam && p.Alive)
	}
	if !alive || m.Timer <= 1e-9 {
		m.stopBuilding()
		m.endRound(1 - m.AttackTeam)
	}
}

func (m *Match) endRound(winner int) {
	if winner == m.AttackTeam {
		m.Score[winner]++
	}
	m.RoundWon = winner
	m.Phase, m.Timer = PhaseRoundEnd, m.Cfg.RoundEndPause
	for _, p := range m.Players {
		p.Moving, p.Dodging, p.Building = false, false, false
		p.free()
	}
	m.emit("roundEnd", -1)
	if m.decided() {
		m.emit("decided", -1) // there will be no more rounds
	}
}

// decided reports whether, with rounds still to play, the team behind can no
// longer draw level even by scoring in every attack it has left.
func (m *Match) decided() bool {
	played := m.Round + 1
	if played >= m.Cfg.Rounds {
		return false
	}
	lead := 0
	if m.Score[1] > m.Score[0] {
		lead = 1
	}
	left, attacking := 0, m.AttackTeam
	for r := played; r < m.Cfg.Rounds; r++ {
		attacking = 1 - attacking
		if attacking != lead {
			left++
		}
	}
	return m.Score[lead] > m.Score[1-lead]+left
}

func (m *Match) nextRound() {
	played := m.Round + 1
	regular := m.Cfg.Rounds
	switch {
	case played >= regular+2, played == regular && m.Score[0] != m.Score[1], m.decided():
		m.finish()
		return
	}
	m.Round++
	m.AttackTeam = 1 - m.AttackTeam
	m.startRound()
}

func (m *Match) finish() {
	m.Phase, m.Timer = PhaseMatchEnd, 0
	a, b := m.Score[0], m.Score[1]
	ta, tb := m.RebuildSec[0], m.RebuildSec[1]
	switch {
	case a > b, a == b && a > 0 && ta < tb:
		m.Winner = 0
	case b > a, a == b && b > 0 && tb < ta:
		m.Winner = 1
	}
	m.emit("matchEnd", -1)
}

func (m *Match) emit(kind string, player int) {
	m.events = append(m.events, Event{Type: kind, Player: player})
}

func clamp(v, lo, hi float64) float64 { return math.Max(lo, math.Min(hi, v)) }

func angleDiff(a, b float64) float64 { return math.Remainder(a-b, 2*math.Pi) }

// pushOut moves (x, z) to the edge of a circle if it is inside it.
func pushOut(x, z, cx, cz, r float64) (float64, float64) {
	dx, dz := x-cx, z-cz
	d := math.Hypot(dx, dz)
	if d >= r {
		return x, z
	}
	if d < 1e-6 {
		return cx + r, cz
	}
	return cx + dx/d*r, cz + dz/d*r
}
