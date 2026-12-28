package room

import (
	"encoding/json"
	"math"
	"math/rand/v2"
	"testing"

	"github.com/Leficullen/lempar-sandal/server/game"
)

// wire is one direction of a slow connection: in order, like the real one, each
// message a while after it was sent.
type wire struct {
	delay, jitter int // ticks
	rng           *rand.Rand
	queue         []delivery
}

type delivery struct {
	at int
	b  []byte
}

func (w *wire) put(now int, b []byte) {
	at := now + w.delay
	if w.jitter > 0 {
		at += w.rng.IntN(w.jitter + 1)
	}
	if n := len(w.queue); n > 0 {
		at = max(at, w.queue[n-1].at)
	}
	w.queue = append(w.queue, delivery{at, b})
}

func (w *wire) take(now int) (out [][]byte) {
	for len(w.queue) > 0 && w.queue[0].at <= now {
		out = append(out, w.queue[0].b)
		w.queue = w.queue[1:]
	}
	return out
}

type slow struct {
	*fake
	down *wire
	now  *int
}

func (s slow) Send(b []byte) { s.down.put(*s.now, b) }

// walkOnline walks one child back and forth over a slow line, as a browser would,
// and returns how far in metres the prediction was from where the server then
// had the child, having applied the same input: typically and at worst.
func walkOnline(t *testing.T, delay, jitter int, dodge bool) (mean, worst float64) {
	t.Helper()
	rng := rand.New(rand.NewPCG(1, 2))
	up := &wire{delay: delay, jitter: jitter, rng: rng}
	down := &wire{delay: delay, jitter: jitter, rng: rng}
	now := 0
	r := New("ABCDE", 3)
	f := &fake{events: map[string]int{}}
	conn := slow{f, down, &now}
	id, err := r.Join(conn, "a", "", "")
	if err != nil {
		t.Fatal(err)
	}
	r.Handle(id, ClientMessage{T: "team", Team: 1}) // a defender: free to walk
	r.Handle(id, ClientMessage{T: "start"})
	// A chase in which nothing interrupts anyone: nobody can pick up the sandal
	// or finish the stack, so what is left to measure is the guessing alone.
	r.match.Phase, r.match.Timer, r.match.Standing = game.PhaseChase, 60, false
	r.match.Cfg.PickupReach, r.match.Cfg.PlaceTime = 0, 1e9
	r.match.Sandal = game.Sandal{State: game.SandalLoose, X: -12, Z: -8, Holder: -1}

	var guess *game.Predictor
	predicted, actual := map[int]game.Player{}, map[int]game.Player{}
	sent, dodging := 0, 0
	for ; now < 60*8; now++ {
		for _, b := range down.take(now) {
			f.Send(b)
			var head struct {
				T      string
				Ack    [2]int
				Config game.Config
			}
			json.Unmarshal(b, &head)
			switch head.T {
			case "start":
				guess = game.NewPredictor(head.Config)
			case "snapshot":
				s := f.state
				guess.Correct(game.Correction{Phase: s.Phase, Tick: s.Tick, AttackTeam: s.AttackTeam, Holder: s.Sandal.Holder,
					You: *s.Players[f.you], Seq: head.Ack[0], Ran: head.Ack[1]})
			}
		}
		if guess != nil {
			// Turn round every 40 ticks, well inside the defenders' half.
			in := game.Input{MZ: 1}
			if (now/40)%2 == 1 {
				in = game.Input{MZ: -1}
			}
			in.Dodge = dodge && now%170 == 0
			sent = guess.Record(in, 1)
			b, _ := json.Marshal(ClientMessage{T: "input", Seq: sent, Input: in})
			up.put(now, b)
			if p, _, ok := guess.Predict(); ok {
				predicted[sent] = p
			}
		}
		for _, b := range up.take(now) {
			var msg ClientMessage
			json.Unmarshal(b, &msg)
			r.Handle(id, msg)
		}
		r.Tick()
		if r.match.Players[f.you].Dodging {
			dodging++
		}
		// Where the server has the child once it has run the input for tick n.
		for _, m := range r.members {
			if r.match != nil && m.seq > 0 {
				actual[m.seq+m.ran-1] = *r.match.Players[m.Player]
			}
		}
	}
	if dodge && dodging == 0 {
		t.Fatal("the child never dodged")
	}
	n := 0
	for tick, p := range predicted {
		a, ok := actual[tick]
		if !ok || tick < 120 { // the first moments have nothing to go on
			continue
		}
		d := math.Hypot(p.X-a.X, p.Z-a.Z)
		mean, worst, n = mean+d, math.Max(worst, d), n+1
	}
	if n < 100 {
		t.Fatalf("only %d ticks compared", n)
	}
	return mean / float64(n), worst
}

func TestPredictionMatchesAServerOverASlowLine(t *testing.T) {
	for _, c := range []struct {
		name          string
		delay, jitter int
		dodge         bool
		mean, worst   float64
	}{
		{"100 ms round trip", 3, 0, false, 0.001, 0.01},
		{"300 ms round trip", 9, 0, false, 0.001, 0.01},
		{"300 ms with dodges", 9, 0, true, 0.001, 0.01},
		// Jitter cannot be foreseen: the server holds an input for as long as
		// the next one is late.
		{"shaky, up to 100 ms extra each way", 6, 6, false, 0.25, 0.8},
	} {
		mean, worst := walkOnline(t, c.delay, c.jitter, c.dodge)
		t.Logf("%s: off by %.3f m typically, %.3f m at worst", c.name, mean, worst)
		if mean > c.mean || worst > c.worst {
			t.Errorf("%s: off by %.3f m typically and %.3f m at worst", c.name, mean, worst)
		}
	}
}
