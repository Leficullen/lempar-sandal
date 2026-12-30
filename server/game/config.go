// Package game is the authoritative, deterministic Lempar Sandal simulation.
package game

import "math"

// TickRate is the number of simulation steps per second.
const TickRate = 60

// The places a match can be played. They share the field's size, and differ in
// what is on it: see MapConfig.
const (
	Kampung = "kampung"
	School  = "sekolah"
	Lounge  = "stulo"   // Stulo Pacil, a student lounge
	Beach   = "nelayan" // a fishing village by the sea
)

// MapName returns the known map of this name, or the kampung.
func MapName(name string) string {
	if name == School || name == Lounge || name == Beach {
		return name
	}
	return Kampung
}

// How well the rivals' bots play in a solo match.
const (
	Easy   = "santai"
	Normal = "biasa"
	Hard   = "jago"
)

// Wave is a swell that keeps running up the field from the far side (-Z) and
// slows whoever walks in it. Times are seconds, distances metres.
type Wave struct {
	Every float64 `json:"every"` // from one wave to the next
	Rise  float64 `json:"rise"`
	Hold  float64 `json:"hold"`
	Fall  float64 `json:"fall"`
	Rest  float64 `json:"rest"`  // z of the water's edge between waves
	Reach float64 `json:"reach"` // and at the top of one
	Slow  float64 `json:"slow"`  // the share of walking speed left in the water
}

// since is how long ago, in seconds, the latest wave started; below zero before
// this one's turn.
func (w *Wave) since(tick int) float64 {
	every := int(w.Every * TickRate)
	first := int(math.Round((w.Every - w.Rise - w.Hold - w.Fall) * TickRate))
	// Counted in whole ticks: subtracting seconds rounds differently between
	// processors, and could let a wave start twice.
	return float64(tick%every-first) * dt
}

// starts reports the tick at which the water begins to rise. No wave, no start.
func (w *Wave) starts(tick int) bool {
	return w != nil && w.since(tick) >= 0 && w.since(tick) < dt
}

// Edge is the z that the water reaches at a tick.
func (w *Wave) Edge(tick int) float64 {
	t, up := w.since(tick), 0.0
	switch {
	case t <= 0:
	case t < w.Rise:
		up = t / w.Rise
	case t < w.Rise+w.Hold:
		up = 1
	default:
		up = 1 - (t-w.Rise-w.Hold)/w.Fall
	}
	return w.Rest + (w.Reach-w.Rest)*up*up*(3-2*up)
}

// Config holds prototype tuning values. Distances are metres, times seconds.
type Config struct {
	Map      string `json:"map"` // where it is played: Kampung, School, Lounge or Beach
	TeamSize int    `json:"teamSize"`
	Seed     uint64 `json:"seed"`
	Rounds   int    `json:"rounds"`

	FieldHalfW float64 `json:"fieldHalfW"`
	FieldHalfH float64 `json:"fieldHalfH"`
	LineX      float64 `json:"lineX"` // throwing line; the stack is at the origin

	ThrowTimeLimit float64 `json:"throwTimeLimit"`
	ChaseTime      float64 `json:"chaseTime"`
	RoundEndPause  float64 `json:"roundEndPause"`
	Attempts       int     `json:"attempts"`

	AttackerSpeed float64 `json:"attackerSpeed"`
	DefenderSpeed float64 `json:"defenderSpeed"`
	DodgeSpeed    float64 `json:"dodgeSpeed"`
	DodgeTime     float64 `json:"dodgeTime"`
	DodgeCooldown float64 `json:"dodgeCooldown"`

	PlaceTime   float64 `json:"placeTime"` // per sandal
	BuildReach  float64 `json:"buildReach"`
	PickupReach float64 `json:"pickupReach"`
	StaleTime   float64 `json:"staleTime"`

	ThrowMinSpeed float64 `json:"throwMinSpeed"`
	ThrowMaxSpeed float64 `json:"throwMaxSpeed"`
	PassSpeed     float64 `json:"passSpeed"`
	MinHitSpeed   float64 `json:"minHitSpeed"`
	HitRadius     float64 `json:"hitRadius"`
	StackRadius   float64 `json:"stackRadius"`

	// The opening throw, at the stack, takes a steady hand: beyond ThrowLobFrom
	// of full strength the sandal rises ThrowLob m/s more for each unit and
	// sails over, and one going slower than StackSpeed does not topple it.
	ThrowLob     float64 `json:"throwLob"`
	ThrowLobFrom float64 `json:"throwLobFrom"`
	StackSpeed   float64 `json:"stackSpeed"`

	// Grabbing, in the chase.
	GrabReach    float64 `json:"grabReach"`
	GrabLink     float64 `json:"grabLink"` // the furthest apart the two can be
	GrabTime     float64 `json:"grabTime"`
	GrabCooldown float64 `json:"grabCooldown"` // before the same child grabs again
	GrabSlip     float64 `json:"grabSlip"`     // before the child let go can be grabbed
	GrabSlow     float64 `json:"grabSlow"`     // share of speed left to both

	Obstacles []Obstacle `json:"obstacles"`
	Wave      *Wave      `json:"wave,omitempty"` // only by the sea

	// BotLevel is how well team 1's bots play, for solo matches: Easy, Normal
	// or Hard. Team 0's always play as Normal.
	BotLevel string `json:"botLevel,omitempty"`
}

// Obstacle is a round, solid prop. Kind only affects how the client draws it.
type Obstacle struct {
	X    float64 `json:"x"`
	Z    float64 `json:"z"`
	R    float64 `json:"r"`
	Kind string  `json:"kind"`
}

// DefaultConfig returns prototype values for 3, 5 or 7 players per team.
// Any other size is treated as 3.
func DefaultConfig(teamSize int) Config {
	// Bigger teams have more throwers to get past but more spare builders, so
	// placement time grows with size to keep bot matches roughly even.
	w, h, place := 13.0, 9.0, 1.6
	switch teamSize {
	case 5:
		w, h, place = 15, 10, 2.0
	case 7:
		w, h, place = 18, 12, 2.5
	default:
		teamSize = 3
	}
	return Config{
		Map: Kampung, TeamSize: teamSize, Seed: 1, Rounds: 6,
		FieldHalfW: w, FieldHalfH: h, LineX: -10,
		ThrowTimeLimit: 10, ChaseTime: 90, RoundEndPause: 4, Attempts: 3,
		AttackerSpeed: 4.6, DefenderSpeed: 4.3,
		DodgeSpeed: 10, DodgeTime: 0.22, DodgeCooldown: 2.5,
		PlaceTime: place, BuildReach: 1.4, PickupReach: 1.1, StaleTime: 15,
		ThrowMinSpeed: 8, ThrowMaxSpeed: 16, PassSpeed: 11, MinHitSpeed: 4,
		HitRadius: 0.44, StackRadius: 0.55,
		ThrowLob: 10, ThrowLobFrom: 0.55, StackSpeed: 5,
		GrabReach: 1.2, GrabLink: 0.65, GrabTime: 2, GrabCooldown: 6, GrabSlip: 3, GrabSlow: 0.4,
		Obstacles: []Obstacle{
			{X: 3.5, Z: -4.5, R: 0.8, Kind: "pohon"},
			{X: -2.5, Z: 5, R: 0.7, Kind: "bangku"},
			{X: 7, Z: 3.5, R: 0.5, Kind: "drum"},
			{X: -3.5, Z: -5.5, R: 0.45, Kind: "pisang"},
			{X: 2, Z: 6, R: 0.7, Kind: "batu"},
			{X: -6, Z: 3, R: 0.5, Kind: "drum"},
			{X: 8, Z: -2.5, R: 0.7, Kind: "bangku"},
		},
	}
}

// MapConfig returns DefaultConfig with what makes the place its own: more to
// hide behind in the school yard, waves on the beach.
func MapConfig(teamSize int, place string) Config {
	c := DefaultConfig(teamSize)
	c.Map = MapName(place)
	switch c.Map {
	case School:
		c.Obstacles = append(c.Obstacles,
			Obstacle{X: -0.4, Z: -4.3, R: 0.6, Kind: "semak"},
			Obstacle{X: 5.2, Z: 0.8, R: 0.8, Kind: "toren"},
			Obstacle{X: -5.8, Z: -3, R: 0.6, Kind: "semak"},
			Obstacle{X: -0.2, Z: 7.2, R: 0.5, Kind: "kursi"},
			Obstacle{X: 5, Z: 6, R: 0.6, Kind: "semak"},
			Obstacle{X: 6.4, Z: -6, R: 0.5, Kind: "kursi"},
		)
	case Beach:
		// The far half is under water a third of the time. The stack is dry.
		c.Wave = &Wave{Every: 15, Rise: 1.6, Hold: 2.6, Fall: 2, Rest: -c.FieldHalfH - 3.5, Reach: -1.7, Slow: 0.5}
	}
	return c
}
