// Package game is the authoritative, deterministic Lempar Sandal simulation.
package game

// TickRate is the number of simulation steps per second.
const TickRate = 60

// The places a match can be played. They share the field's size and obstacles,
// so only the client tells them apart.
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

	Obstacles []Obstacle `json:"obstacles"`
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
