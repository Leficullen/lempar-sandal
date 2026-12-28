package game

import (
	"math"
	"testing"
)

func TestWavesSlowTheFarHalfAndLeaveTheStackDry(t *testing.T) {
	for _, size := range []int{3, 5, 7} {
		c := MapConfig(size, Beach)
		starts, wet, highest := 0, 0, math.Inf(-1)
		ticks := int(c.Wave.Every * TickRate)
		for tick := range ticks {
			edge := c.Wave.Edge(tick)
			highest = math.Max(highest, edge)
			if edge > -c.FieldHalfH {
				wet++
			}
			if c.Wave.starts(tick) {
				starts++
			}
			if next := c.Wave.Edge(tick + 1); math.Abs(next-edge) > 0.3 {
				t.Fatalf("the water jumps from %.2f to %.2f", edge, next)
			}
		}
		if starts != 1 {
			t.Errorf("%d waves in one round of the tide", starts)
		}
		if highest > -c.BuildReach || highest < -c.BuildReach-1 {
			t.Errorf("the water reaches %.1f; the stack's circle ends at %.1f", highest, -c.BuildReach)
		}
		if part := float64(wet) / float64(ticks); part < 0.2 || part > 0.45 {
			t.Errorf("the field is wet %.0f%% of the time", part*100)
		}
	}
	if DefaultConfig(3).Wave.starts(0) {
		t.Error("a wave on dry land")
	}
}

// walked is how far a defender gets in a second from this z, during a wave.
func walked(z float64, dodge bool) float64 {
	c := MapConfig(3, Beach)
	c.Obstacles = nil
	m := New(c, 0, 1, 2, 3, 4, 5)
	m.knockDown()
	m.Sandal = Sandal{X: -10, Z: 8, State: SandalLoose, Holder: -1, target: -1}
	m.Tick = int((c.Wave.Every - c.Wave.Fall - c.Wave.Hold/2) * TickRate)
	p := m.Players[3]
	p.X, p.Z = 0, z
	for i := range TickRate / 4 {
		m.Step(map[int]Input{3: {MX: 1, Dodge: dodge && i == 0}})
	}
	return p.X
}

func TestWaterSlowsWalkingButNotADodge(t *testing.T) {
	if wet, dry := walked(-5, false), walked(3, false); math.Abs(wet/dry-0.5) > 0.02 {
		t.Errorf("%.2f m in the water, %.2f m on the sand", wet, dry)
	}
	if wet, dry := walked(-5, true), walked(3, true); wet < dry*0.95 {
		t.Errorf("a dodge goes %.2f m in the water, %.2f m on the sand", wet, dry)
	}
}

// play runs a match of bots to its end.
func play(t *testing.T, c Config) *Match {
	t.Helper()
	m := New(c)
	for i := 0; m.Phase != PhaseMatchEnd; i++ {
		if i > 30*60*20 {
			t.Fatalf("%s, seed %d did not finish", c.Map, c.Seed)
		}
		m.Step(nil)
	}
	return m
}

func TestBotsFinishMatchesOnEveryMap(t *testing.T) {
	for _, place := range []string{School, Beach} {
		for _, size := range []int{3, 5, 7} {
			knocks, points, rounds := 0, 0, 0
			for seed := range uint64(20) {
				c := MapConfig(size, place)
				c.Seed = seed
				m := play(t, c)
				for _, s := range m.summary().Stats {
					knocks += s.Knocks
				}
				points += m.Score[0] + m.Score[1]
				rounds += m.Round + 1
			}
			t.Logf("%s %dv%d: %d rounds, stack down in %d, %d points", place, size, size, rounds, knocks, points)
			if points*5 < rounds || points*5 > rounds*4 {
				t.Errorf("%s %dv%d: %d points in %d rounds is one-sided", place, size, size, points, rounds)
			}
		}
	}
}

// The rivals of a solo player get better with the level; their own team does not.
func TestBotLevels(t *testing.T) {
	won := map[string]int{}
	const matches = 120
	for _, level := range []string{Easy, Normal, Hard} {
		for seed := range uint64(matches) {
			c := DefaultConfig(3)
			c.Seed, c.BotLevel = seed, level
			if play(t, c).Winner == 1 {
				won[level]++
			}
		}
	}
	t.Logf("matches of %d won by the rivals: %v", matches, won)
	// Apart, but none of them hopeless.
	if e, n, h := won[Easy], won[Normal], won[Hard]; e < 4 || e > matches/4 || n < matches/3 || n > matches*2/3 ||
		h < matches*2/3 || h > matches-8 {
		t.Errorf("levels badly spaced: %v", won)
	}
}
