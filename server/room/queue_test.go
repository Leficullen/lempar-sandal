package room

import (
	"encoding/json"
	"sync"
	"testing"
	"time"

	"github.com/Leficullen/lempar-sandal/server/game"
)

// caller is a connection in the queue. Rooms send from their own goroutine.
type caller struct {
	mu sync.Mutex
	heard
	ticket *Ticket
}

// heard is what they were told.
type heard struct {
	queue  queueMessage
	ready  readyMessage
	starts int
	room   roomMessage
	errors []string
}

func (c *caller) Close() {}

func (c *caller) Send(b []byte) {
	c.mu.Lock()
	defer c.mu.Unlock()
	var head struct{ T, Code string }
	json.Unmarshal(b, &head)
	switch head.T {
	case "queue":
		c.queue = queueMessage{}
		json.Unmarshal(b, &c.queue)
	case "ready":
		json.Unmarshal(b, &c.ready)
	case "start":
		c.starts++
	case "room":
		c.room = roomMessage{}
		json.Unmarshal(b, &c.room)
	case "error":
		c.errors = append(c.errors, head.Code)
	}
}

func (c *caller) get() heard {
	c.mu.Lock()
	defer c.mu.Unlock()
	return c.heard
}

func (c *caller) yes() { c.ticket.Handle(ClientMessage{T: "yes"}) }

func enter(q *Queue, n int) []*caller {
	var all []*caller
	for range n {
		c := &caller{}
		c.ticket = q.Enter(c, "Budi", []int{1, 2, 3, 3})
		all = append(all, c)
	}
	return all
}

func TestTheQueueStartsAMatchOfPeopleOnly(t *testing.T) {
	hub := NewHub(1)
	q := NewQueue(hub)
	people := enter(q, 5)
	if got := people[0].get(); got.queue.Found != 5 || got.queue.Need != 6 || got.ready.Need != 0 {
		t.Fatalf("five people: %+v", got)
	}
	people = append(people, enter(q, 1)...)
	for _, c := range people {
		if got := c.get(); got.ready.Need != 6 || got.ready.Yes != 0 {
			t.Fatalf("not asked: %+v", got)
		}
	}
	for _, c := range people[:5] {
		c.yes()
		c.yes() // twice counts once
	}
	if got := people[5].get(); got.ready.Yes != 5 || got.ready.Mine || got.starts != 0 {
		t.Fatalf("five have answered: %+v", got.ready)
	}
	people[5].yes()
	got := people[0].get()
	if got.starts != 1 || !got.room.Public || got.room.Host != -1 || len(got.room.Members) != 6 {
		t.Fatalf("the match: %+v", got)
	}
	teams := [2]int{}
	people[0].ticket.runner.Do(func(r *Room) {
		for _, m := range r.members {
			teams[m.Team]++
			if len(m.Look) != 4 {
				t.Errorf("the look was lost: %v", m.Look)
			}
		}
		for _, p := range r.match.Players {
			if p.Bot {
				t.Errorf("child %d is a bot", p.ID)
			}
		}
	})
	if teams != [2]int{3, 3} || q.Waiting() != 0 {
		t.Fatalf("teams %v, %d still waiting", teams, q.Waiting())
	}

	// No stranger gets in, nobody is in charge, and quitting leaves a bot.
	runner := people[0].ticket.runner
	runner.Do(func(r *Room) {
		if _, err := r.Join(&fake{}, "X", "", ""); err != ErrNoRoom {
			t.Errorf("a stranger walked in: %v", err)
		}
		r.Handle(people[0].ticket.id, ClientMessage{T: "lobby"})
		if r.match == nil {
			t.Error("someone ended the match for all")
		}
		child := r.byID(people[0].ticket.id).Player
		r.Handle(people[0].ticket.id, ClientMessage{T: "leave"})
		if !r.match.Players[child].Bot {
			t.Error("nobody plays for the one who left")
		}
	})
	// A room of friends still fits beside it.
	if _, err := hub.Create(3); err != nil {
		t.Errorf("no place for friends: %v", err)
	}
	for _, c := range people[1:] {
		c.ticket.Handle(ClientMessage{T: "leave"})
	}
	waitFor(t, "the match to close", func() bool { return hub.freeMatches() == 2 })
}

func waitFor(t *testing.T, what string, done func() bool) {
	t.Helper()
	for start := time.Now(); !done(); time.Sleep(time.Millisecond) {
		if time.Since(start) > 5*time.Second {
			t.Fatalf("waited too long for %s", what)
		}
	}
}

func TestWhoeverIsNotReadyLosesTheirPlace(t *testing.T) {
	q := NewQueue(NewHub(1))
	q.Patience = 50 * time.Millisecond
	people := enter(q, 7)
	for _, c := range people[:4] {
		c.yes()
	}
	waitFor(t, "the time to run out", func() bool { return len(people[4].get().errors) == 1 })
	if e := people[5].get().errors; len(e) != 1 || e[0] != "notReady" {
		t.Fatalf("the sixth: %v", e)
	}
	// The four who answered are ahead of the seventh again.
	if got := people[0].get(); got.queue.Found != 5 || len(got.errors) != 0 || q.Waiting() != 5 {
		t.Fatalf("back in line: %+v, %d waiting", got.queue, q.Waiting())
	}
	if q.waiting[0] != people[0].ticket || q.waiting[4] != people[6].ticket {
		t.Fatal("the order was lost")
	}
}

func TestLeavingWhileBeingAskedPutsTheOthersBack(t *testing.T) {
	q := NewQueue(NewHub(1))
	people := enter(q, 6)
	people[1].yes()
	people[0].ticket.Leave()
	if q.Waiting() != 5 || people[1].get().queue.Found != 5 {
		t.Fatalf("%d waiting", q.Waiting())
	}
	again := enter(q, 1) // full once more: everybody is asked again
	if got := people[1].get().ready; got.Yes != 0 || got.Mine {
		t.Fatalf("an old answer still counts: %+v", got)
	}
	for _, c := range append(people[1:], again...) {
		c.yes()
	}
	if people[1].get().starts != 1 {
		t.Fatal("no match")
	}
}

func TestAFullServerKeepsPeopleWaitingUntilAMatchCloses(t *testing.T) {
	hub := NewHub(1)
	hub.MaxMatches = 1
	hub.Step = time.Millisecond
	q := NewQueue(hub)
	first, second := enter(q, 6), enter(q, 6)
	if got := second[0].get(); !got.queue.Busy || got.ready.Need != 0 {
		t.Fatalf("a second match without a place for it: %+v", got)
	}
	for _, c := range first {
		c.yes()
	}
	for _, c := range first {
		c.ticket.Handle(ClientMessage{T: "leave"})
	}
	waitFor(t, "the second match", func() bool { return second[0].get().ready.Need == 6 })
}

func TestAPublicMatchClosesAWhileAfterItsEnd(t *testing.T) {
	r := New("ABCDE", 3)
	r.public = true
	a := join(t, r, "A", "")
	r.begin()
	r.hold = 0
	r.match.Phase = game.PhaseMatchEnd
	for range resultTime {
		if r.Expired() {
			t.Fatal("closed too early")
		}
		r.Handle(a.id, ClientMessage{T: "ping"})
		r.Tick()
	}
	if !r.Expired() {
		t.Fatal("a finished match keeps its place")
	}
}

func TestDecentNames(t *testing.T) {
	for name, want := range map[string]string{"Budi": "Budi", "G0BL0K": "", "an jing": "", "Siti 99": "Siti 99"} {
		if got := decentName(name); got != want {
			t.Errorf("%q became %q", name, got)
		}
	}
}

func TestReadyMadePhrases(t *testing.T) {
	r := New("ABCDE", 3)
	a, b := join(t, r, "A", ""), join(t, r, "B", "")
	r.Handle(a.id, ClientMessage{T: "say", Say: 1})
	if len(b.said) != 0 {
		t.Fatal("heard before there is a child to say it")
	}
	r.begin()
	for _, phrase := range []int{2, 3, -1, phrases} { // one a second, and only known ones
		r.Handle(a.id, ClientMessage{T: "say", Say: phrase})
	}
	if len(b.said) != 1 || b.said[0] != (sayMessage{"say", a.you, 2}) {
		t.Fatalf("heard %+v", b.said)
	}
	for range sayEvery {
		r.Tick()
	}
	r.Handle(a.id, ClientMessage{T: "say", Say: 3})
	if len(b.said) != 2 {
		t.Fatal("still hushed after a second")
	}
}

func TestLooksReachTheOthersIfTheyCanBeDrawn(t *testing.T) {
	r := New("ABCDE", 5)
	for _, look := range [][]int{{11, 4, 7, 7}, {12, 0, 0, 0}, {0, 0, 0, 8}, {0, 0, 0}, {0, -1, 0, 0}, nil} {
		if _, err := r.Join(&fake{events: map[string]int{}}, "", "", "", look...); err != nil {
			t.Fatal(err)
		}
	}
	last := join(t, r, "", "")
	for i, m := range last.room.Members {
		if (len(m.Look) == 4) != (i == 0) {
			t.Errorf("member %d looks like %v", i, m.Look)
		}
	}
}
