package game

import (
	"math"
	"testing"
)

// grabbed is a chase in which defender 3 has just taken hold of attacker 1,
// with everyone played by hand.
func grabbed(t *testing.T) *Match {
	t.Helper()
	m := chase()
	for i := range m.Players {
		m.SetBot(i, false)
	}
	a, d := m.Players[1], m.Players[3]
	a.X, a.Z, d.X, d.Z = -3, 3, -2.3, 3
	m.Step(map[int]Input{3: {Grab: true}})
	if d.Holds != 1 || a.HeldBy != 3 {
		t.Fatalf("holds %d, held by %d", d.Holds, a.HeldBy)
	}
	return m
}

func TestGrabSlowsBothAndKeepsThemTogether(t *testing.T) {
	m := grabbed(t)
	a, d := m.Players[1], m.Players[3]
	x := a.X
	for range TickRate {
		m.Step(map[int]Input{1: {MX: -1}, 3: {MX: 1}})
	}
	if gap := math.Hypot(a.X-d.X, a.Z-d.Z); gap > m.Cfg.GrabLink+0.1 {
		t.Errorf("gap %v", gap)
	}
	if went := math.Abs(a.X - x); went > 0.5 {
		t.Errorf("pulled %v m against a hand holding on", went)
	}
}

func TestGrabEndsAfterItsTime(t *testing.T) {
	m := grabbed(t)
	for range int(m.Cfg.GrabTime*TickRate) + 2 {
		m.Step(nil)
	}
	a, d := m.Players[1], m.Players[3]
	if d.Holds != -1 || a.HeldBy != -1 || d.GrabCool < 5 {
		t.Fatalf("holds %d, held by %d, cool %v", d.Holds, a.HeldBy, d.GrabCool)
	}
	m.Step(map[int]Input{3: {Grab: true}})
	if d.Holds != -1 {
		t.Error("grabbed again while cooling down")
	}
}

func TestDodgeBreaksFree(t *testing.T) {
	m := grabbed(t)
	a, d := m.Players[1], m.Players[3]
	m.Step(map[int]Input{1: {Dodge: true}})
	if a.HeldBy != -1 || d.Holds != -1 || !a.Dodging {
		t.Fatalf("held by %d, holds %d, dodging %v", a.HeldBy, d.Holds, a.Dodging)
	}
}

func TestHeldChildCannotBuild(t *testing.T) {
	m := grabbed(t)
	a, d := m.Players[1], m.Players[3]
	a.X, a.Z, d.X, d.Z = 0.5, 0, 1.2, 0
	m.Step(map[int]Input{1: {Interact: true}})
	if a.Building || m.Progress != 0 {
		t.Fatal("rebuilt while held")
	}
}

func TestOneGrabberForAChild(t *testing.T) {
	m := grabbed(t)
	a, other := m.Players[1], m.Players[4]
	other.X, other.Z = a.X, a.Z+0.6
	m.Step(map[int]Input{4: {Grab: true}})
	if other.Holds != -1 || a.HeldBy != 3 {
		t.Fatalf("holds %d, held by %d", other.Holds, a.HeldBy)
	}
}

func TestHeldChildCanBeHit(t *testing.T) {
	m := grabbed(t)
	a := m.Players[1]
	incoming(m, a)
	for range 30 {
		m.Step(nil)
	}
	if a.Alive || a.HeldBy != -1 || m.Players[3].Holds != -1 {
		t.Fatalf("alive %v, held by %d", a.Alive, a.HeldBy)
	}
}

func TestGrabKeepsWhatWasRebuilt(t *testing.T) {
	m := chase()
	for i := range m.Players {
		m.SetBot(i, false)
	}
	a, d := m.Players[1], m.Players[3]
	a.X, a.Z, d.X, d.Z = 0.5, 0, 1.2, 0
	build := map[int]Input{1: {Interact: true}}
	for range TickRate / 2 {
		m.Step(build)
	}
	done := m.Progress
	m.Step(map[int]Input{1: {Interact: true}, 3: {Grab: true}})
	m.Step(build)
	if a.HeldBy != 3 || a.Building || m.Progress < done {
		t.Fatalf("held by %d, building %v, progress %v after %v", a.HeldBy, a.Building, m.Progress, done)
	}
}
