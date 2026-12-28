package game

import "testing"

func TestStatsCountWhatEachChildDid(t *testing.T) {
	m := chase()
	clear(m.stats)
	attacker, passer, thrower := m.Players[0], m.Players[3], m.Players[4]
	// 3 passes to 4, who hits 0.
	passer.X, passer.Z, thrower.X, thrower.Z, attacker.X, attacker.Z = 0, 5, 4, 5, 4, 2
	m.hold(3)
	m.Step(map[int]Input{3: {Aim: 0, Pass: true}})
	for i := 0; i < 60 && m.Sandal.Holder != 4; i++ {
		m.Step(nil)
	}
	m.Step(map[int]Input{4: {Aim: -1.5708, Power: 0.8, Throw: true}})
	for i := 0; i < 30 && attacker.Alive; i++ {
		m.Step(nil)
	}
	if attacker.Alive || m.stats[4].Hits != 1 || m.stats[3].Assists != 1 {
		t.Fatalf("a pass and a hit: %+v", m.stats)
	}
	// 1 finishes a sandal.
	m.Players[1].X, m.Players[1].Z = 1, 0
	m.Sandal = Sandal{X: 12, Z: 8, State: SandalLoose, Holder: -1, target: -1}
	for i := 0; i < 200 && m.Placed == 0; i++ {
		m.Step(map[int]Input{1: {Interact: true}})
	}
	if m.stats[1].Placed != 1 {
		t.Fatalf("a sandal put back: %+v", m.stats)
	}
	if m.Snapshot(nil).Summary != nil {
		t.Fatal("the numbers are out before the match is over")
	}
	m.Score = [2]int{1, 0}
	m.finish()
	s := m.Snapshot(nil).Summary
	if s.MVP != [2]int{1, 4} || s.Stats[4].Points != hitPoints || s.Stats[3].Points != assistPoints {
		t.Fatalf("summary: %+v", s)
	}
}

func TestADodgeCountsOnlyWhenTheThrowMisses(t *testing.T) {
	for _, hit := range []bool{false, true} {
		m := chase()
		p := m.Players[0]
		m.by = 3
		p.X, p.Z = 0, 4
		z := p.Z + 1
		if hit {
			z = p.Z
		}
		m.Sandal = Sandal{X: 2, Y: 1.2, Z: z, State: SandalShot, Holder: -1, target: -1, vx: -12, vy: 1}
		p.Dodging, p.dodgeLeft, p.dodgeX = true, 0.2, -0.01
		for range 60 {
			m.Step(nil)
		}
		if got := m.stats[0].Dodges; (got == 1) == hit || p.Alive == hit {
			t.Fatalf("hit %v: alive %v, %d dodges", hit, p.Alive, got)
		}
	}
}

func TestNobodyIsBestWithoutAPoint(t *testing.T) {
	m := chase()
	clear(m.stats)
	m.finish()
	if s := m.Snapshot(nil).Summary; s.MVP != [2]int{-1, -1} {
		t.Fatalf("best of a match where nobody did anything: %v", s.MVP)
	}
}
