package game

import (
	"math"
	"testing"
)

func step(l *Lesson) string { return l.Snapshot(nil).Lesson.Step }

func walkTo(p *Player, x, z float64) Input {
	dx, dz := x-p.X, z-p.Z
	if d := math.Hypot(dx, dz); d > 0.3 {
		return Input{MX: dx / d, MZ: dz / d}
	}
	return Input{}
}

// A learner that does what each step asks finishes the lesson.
func TestLessonCanBeFinished(t *testing.T) {
	l := NewLesson()
	m := l.m
	you := m.Players[learner]
	power := 0.3
	var seen []string
	for range 60 * TickRate * 3 {
		name := step(l)
		if len(seen) == 0 || seen[len(seen)-1] != name {
			seen = append(seen, name)
		}
		if name == LessonDone {
			break
		}
		var in Input
		switch name {
		case LessonWalk:
			in = walkTo(you, -4, -2.5)
		case LessonThrow:
			if m.Sandal.Holder == learner && l.retry <= 0 {
				in = Input{Throw: true, Power: power, Aim: math.Atan2(-you.Z, -you.X)}
				power += 0.03
				if power > 1 {
					power = 0.3
				}
			}
		case LessonBuild:
			if math.Hypot(you.X, you.Z) > 1 {
				in = walkTo(you, 0, 0)
			} else {
				in.Interact = true
			}
		case LessonDodge:
			if m.Sandal.State == SandalShot {
				in = Input{MZ: 1, Dodge: true}
			} else if you.Z > 1.3 {
				in = walkTo(you, -1, 1.2)
			}
		case LessonPickup:
			in = walkTo(you, m.Sandal.X, m.Sandal.Z)
			in.Interact = true
		case LessonPass:
			f := m.Players[friend]
			in = Input{Pass: m.Sandal.Holder == learner, Aim: math.Atan2(f.Z-you.Z, f.X-you.X)}
		case LessonHit:
			r := m.Players[rival]
			lead := 0.0
			if r.Moving {
				lead = math.Sin(r.Yaw) * 0.8
			}
			in = Input{Throw: m.Sandal.Holder == learner, Power: 0.9,
				Aim: math.Atan2(r.Z+lead-you.Z, r.X-you.X)}
		}
		l.Advance(in)
	}
	if step(l) != LessonDone {
		t.Fatalf("stopped at %q after %v, tip %q after %d misses", step(l), seen, l.tip, l.misses)
	}
	if len(seen) != len(lessonSteps) {
		t.Fatalf("saw %v, want every step once", seen)
	}
}

// Standing still in the dodge step gets the learner hit, and then a new throw.
func TestLessonDodgeCanBeRetried(t *testing.T) {
	l := NewLesson()
	for step(l) != LessonDodge {
		l.Skip()
		l.Advance(Input{})
	}
	hits := 0
	for range 12 * TickRate {
		for _, ev := range l.Advance(Input{}) {
			if ev.Type == "hit" {
				hits++
			}
		}
	}
	if hits < 2 {
		t.Fatalf("hit %d times, want a new throw after the first", hits)
	}
	if step(l) != LessonDodge {
		t.Fatalf("moved on to %q without a dodge", step(l))
	}
}

// Walking out of the way is not the lesson: it asks for the dodge.
func TestLessonDodgeAsksForTheDodge(t *testing.T) {
	l := NewLesson()
	for step(l) != LessonDodge {
		l.Skip()
		l.Advance(Input{})
	}
	for range 4 * TickRate {
		in := Input{}
		if l.m.Sandal.State == SandalShot {
			in.MZ = 1
		}
		l.Advance(in)
		if l.tip == "useDodge" {
			return
		}
	}
	t.Fatalf("no tip; step %q tip %q", step(l), l.tip)
}

// Every step can be skipped, down to the end.
func TestLessonSkip(t *testing.T) {
	l := NewLesson()
	for i := range lessonSteps {
		if got := step(l); got != lessonSteps[i] {
			t.Fatalf("step %d is %q, want %q", i, got, lessonSteps[i])
		}
		l.Skip()
		l.Advance(Input{})
	}
	if step(l) != LessonDone {
		t.Fatalf("skipping past the end gave %q", step(l))
	}
}
