package game

import (
	"math"
	"testing"
)

// Aiming straight at a standing target hits it, again and again.
func TestThrowingPractice(t *testing.T) {
	p := NewPractice(DrillThrow, 0, 4)
	for range 60 * 40 {
		m, in := p.m, Input{}
		you := m.Players[0]
		if m.Sandal.Holder == 0 {
			best := math.Inf(1)
			for _, q := range m.Players[3:] {
				if d := math.Hypot(q.X-you.X, q.Z-you.Z); q.Alive && d < best {
					best = d
					in = Input{Aim: math.Atan2(q.Z-you.Z, q.X-you.X), Power: clamp(d/9, 0.4, 1), Throw: true}
				}
			}
		}
		p.Advance(in)
	}
	if d := p.drill; d.Tries < 12 || d.Good*10 < d.Tries*9 || d.Best < 5 {
		t.Fatalf("%+v", d)
	}
	alive := 0
	for _, q := range p.m.Players[3:] {
		if q.Alive {
			alive++
		}
	}
	if alive == 0 || len(p.Snapshot(nil).Lesson.Cast) != 4 {
		t.Fatal("the targets did not come back")
	}
}

func TestAThrowIntoNothingEndsTheStreak(t *testing.T) {
	p := NewPractice(DrillThrow, 0, 4)
	p.drill.Streak, p.drill.Best = 3, 3
	for id := 3; id < 6; id++ {
		p.stand(id, 12, 8, 0)
	}
	p.Advance(Input{Aim: math.Pi, Power: 1, Throw: true})
	for range 300 {
		p.Advance(Input{})
	}
	if d := p.drill; d.Tries != 1 || d.Good != 0 || d.Streak != 0 || d.Best != 3 || p.m.Sandal.Holder != 0 {
		t.Fatalf("%+v, held by %d", d, p.m.Sandal.Holder)
	}
}

// Standing still gets you hit at any pace; running across a slow throw does not.
func TestDodgingPractice(t *testing.T) {
	for pace := range 3 {
		still := NewPractice(DrillDodge, pace, 9)
		for range 60 * 40 {
			still.Advance(Input{})
		}
		if d := still.drill; d.Tries < 8 || d.Good*4 > d.Tries {
			t.Errorf("standing still at pace %d: %+v", pace, d)
		}
	}
	runs := NewPractice(DrillDodge, 0, 9)
	for i := range 60 * 40 {
		way := 1.0
		if (i/90)%2 == 1 {
			way = -1
		}
		runs.Advance(Input{MX: way * 0.3, MZ: way})
	}
	if d := runs.drill; d.Tries < 8 || d.Good*2 < d.Tries {
		t.Errorf("running from slow throws: %+v", d)
	}
}
