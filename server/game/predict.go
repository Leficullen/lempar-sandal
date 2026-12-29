package game

import "math"

const (
	remembered = 128  // ticks of one's own input kept
	maxReplay  = 90   // a second and a half; a line worse than that is not guessed at
	ease       = 12.0 // how fast a correction is slid away, per second
	teleport   = 1.5  // metres; a correction this large is a reset: jump
)

// Predictor tells where one's own child is now, ahead of an online server, by
// replaying on the server's latest word the input it had not yet applied. It
// runs in the browser. The server still decides everything: each Correct
// replaces the guess.
type Predictor struct {
	cfg  Config
	past [remembered]Input
	next int // number of the next tick to be recorded

	base               Player // the child as the server last had it
	phase              string
	attacking, holding bool
	from               int // first recorded tick that base does not include
	tick               int // the server's tick of base
	known              bool

	offX, offZ float64 // what is left of the latest corrections, still shown
}

// Correction is what the predictor needs from a snapshot.
type Correction struct {
	Phase      string `json:"phase"`
	AttackTeam int    `json:"attackTeam"`
	Holder     int    `json:"holder"`
	You        Player `json:"you"`
	Tick       int    `json:"tick"`
	// Seq is the number sent with the input the server is applying, and Ran
	// the ticks it has applied it for.
	Seq int `json:"seq"`
	Ran int `json:"ran"`
}

// NewPredictor predicts for one child in a match with this setup.
func NewPredictor(cfg Config) *Predictor { return &Predictor{cfg: cfg, next: 1} }

// Record notes the input held for the next n ticks and returns the number of
// the first of them, to be sent with it. Dodge applies to that tick only.
func (p *Predictor) Record(in Input, n int) int {
	first := p.next
	in = sanitize(in)
	for range max(1, min(n, remembered)) {
		p.past[p.next%remembered] = in
		p.next++
		in.Dodge, in.Grab = false, false
	}
	return first
}

// Correct takes the server's latest word. Where that moves the guess, Draw
// slides there.
func (p *Predictor) Correct(c Correction) {
	old, _, had := p.Predict()
	defer func() {
		if !had {
			return
		}
		now, _, _ := p.Predict()
		p.offX, p.offZ = p.offX+old.X-now.X, p.offZ+old.Z-now.Z
		if math.Hypot(p.offX, p.offZ) > teleport {
			p.offX, p.offZ = 0, 0
		}
	}()
	b := c.You
	b.dodgeLeft = 0
	if b.Dodging { // a dodge under way: where it heads and how long is left
		b.dodgeLeft = p.cfg.DodgeTime - (p.cfg.DodgeCooldown - b.DodgeCool) - dt
		b.dodgeX, b.dodgeZ = math.Cos(b.Yaw), math.Sin(b.Yaw)
	}
	p.base, p.phase, p.known = b, c.Phase, true
	p.attacking, p.holding = b.Team == c.AttackTeam, c.Holder == b.ID
	p.from, p.tick = c.Seq+c.Ran, c.Tick
}

// Predict returns the child after the last recorded tick and after the one
// before it, so that a screen can draw between the two. ok is false until the
// server has been heard from.
func (p *Predictor) Predict() (now, before Player, ok bool) {
	now = p.base
	before = now
	if !p.known || (p.phase != PhaseThrow && p.phase != PhaseChase) {
		return now, before, p.known
	}
	for t := max(p.from, p.next-maxReplay, 1); t < p.next; t++ {
		before = now
		p.cfg.stride(&now, p.past[t%remembered], p.attacking, p.holding, p.phase, p.tick+1+t-p.from)
	}
	return now, before, true
}

// Draw returns the child to show on a frame: part (0 to 1) of the way through
// the newest tick, `seconds` after the last frame.
func (p *Predictor) Draw(part, seconds float64) (Player, bool) {
	now, before, ok := p.Predict()
	fade := math.Exp(-ease * seconds)
	p.offX, p.offZ = p.offX*fade, p.offZ*fade
	part = clamp(part, 0, 1)
	now.X = before.X + (now.X-before.X)*part + p.offX
	now.Z = before.Z + (now.Z-before.Z)*part + p.offZ
	return now, ok
}
