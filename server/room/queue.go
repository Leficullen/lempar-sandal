package room

import (
	"math/rand/v2"
	"slices"
	"strings"
	"sync"
	"time"

	"github.com/Leficullen/lempar-sandal/server/game"
)

// matchSize is the only size the queue plays: more sizes would split up the
// people waiting.
const matchSize = 3

// queueMaps are the places a match from the queue may be played.
var queueMaps = []string{game.Kampung, game.School, game.Beach}

// Queue finds opponents: it gathers people until there are enough for a match
// without bots, asks whether they are all still there, and starts it.
type Queue struct {
	// Patience is how long people have to say they are ready.
	Patience time.Duration

	hub     *Hub
	mu      sync.Mutex
	waiting []*Ticket // in the order they came
	calls   int       // being asked whether they are ready
}

// Ticket is one person's place in the queue and then in their match.
type Ticket struct {
	queue *Queue
	conn  Conn
	name  string
	look  []int

	call   *call // while being asked
	ready  bool
	runner *Runner // once the match has started
	id     int     // and who they are in it
}

// call is a full set of people being asked whether they are ready.
type call struct {
	people   []*Ticket
	deadline time.Time
	timer    *time.Timer
}

// NewQueue makes the queue whose matches run on this hub.
func NewQueue(hub *Hub) *Queue {
	q := &Queue{hub: hub, Patience: 12 * time.Second}
	hub.mu.Lock()
	hub.closed = func() { // room for another match
		q.mu.Lock()
		defer q.mu.Unlock()
		q.gather()
	}
	hub.mu.Unlock()
	return q
}

// Waiting is how many people are looking for a match.
func (q *Queue) Waiting() int {
	q.mu.Lock()
	defer q.mu.Unlock()
	return len(q.waiting) + q.calls*2*matchSize
}

// Enter puts someone at the end of the queue.
func (q *Queue) Enter(conn Conn, name string, look []int) *Ticket {
	q.mu.Lock()
	defer q.mu.Unlock()
	t := &Ticket{queue: q, conn: conn, name: decentName(name), look: look}
	q.waiting = append(q.waiting, t)
	q.gather()
	return t
}

// gather asks the first people in line as long as there are enough of them and
// a place to play, and tells the others how it stands. It needs the lock held.
func (q *Queue) gather() {
	need := 2 * matchSize
	for len(q.waiting) >= need && q.hub.freeMatches() > q.calls {
		c := &call{people: slices.Clone(q.waiting[:need]), deadline: time.Now().Add(q.Patience)}
		q.waiting = slices.Delete(q.waiting, 0, need)
		q.calls++
		for _, t := range c.people {
			t.call, t.ready = c, false
		}
		c.timer = time.AfterFunc(q.Patience, func() {
			q.mu.Lock()
			defer q.mu.Unlock()
			q.giveUp(c)
		})
		c.tell()
	}
	for _, t := range q.waiting {
		t.send(queueMessage{"queue", min(len(q.waiting), need), need, len(q.waiting) >= need})
	}
}

// tell shows everyone being asked how many have answered.
func (c *call) tell() {
	yes := 0
	for _, t := range c.people {
		if t.ready {
			yes++
		}
	}
	for _, t := range c.people {
		t.send(readyMessage{"ready", yes, len(c.people), t.ready, time.Until(c.deadline).Seconds()})
	}
}

// end stops asking; false if that had already happened.
func (q *Queue) end(c *call) bool {
	if c.people == nil {
		return false
	}
	for _, t := range c.people {
		t.call = nil
	}
	c.people = nil
	c.timer.Stop()
	q.calls--
	return true
}

// giveUp drops whoever did not answer in time. The others go back to the front.
func (q *Queue) giveUp(c *call) {
	people := c.people
	if !q.end(c) {
		return
	}
	var stay []*Ticket
	for _, t := range people {
		if t.ready {
			stay = append(stay, t)
		} else {
			t.send(errorMessage{"error", ErrNotReady.Code, ErrNotReady.Message})
		}
	}
	q.waiting = append(stay, q.waiting...)
	q.gather()
}

// start opens the match, teams and place left to chance.
func (q *Queue) start(c *call) {
	people := c.people
	q.end(c)
	runner, err := q.hub.createMatch(matchSize)
	if err != nil { // cannot happen: gather keeps a place for each call
		q.waiting = append(people, q.waiting...)
		return
	}
	rand.Shuffle(len(people), func(i, j int) { people[i], people[j] = people[j], people[i] })
	runner.Do(func(r *Room) {
		r.SetMap(queueMaps[rand.IntN(len(queueMaps))])
		for _, t := range people {
			t.id, _ = r.Join(t.conn, t.name, "", "", t.look...)
			t.runner = runner
		}
		r.begin()
	})
}

// Handle passes on what this person sent, to the queue or to their match. It
// reports false once there is nothing left to talk to.
func (t *Ticket) Handle(msg ClientMessage) bool {
	q := t.queue
	q.mu.Lock()
	if t.runner != nil {
		q.mu.Unlock()
		return t.runner.Do(func(r *Room) { r.Handle(t.id, msg) })
	}
	defer q.mu.Unlock()
	switch msg.T {
	case "yes":
		if t.call == nil || t.ready {
			break
		}
		t.ready = true
		if slices.ContainsFunc(t.call.people, func(o *Ticket) bool { return !o.ready }) {
			t.call.tell()
		} else {
			q.start(t.call)
		}
	case "ping":
		t.send(pongMessage{"pong", msg.TS, 0})
	}
	return true
}

// Leave is called when the connection has closed.
func (t *Ticket) Leave() {
	q := t.queue
	q.mu.Lock()
	if t.runner != nil {
		q.mu.Unlock()
		t.runner.Do(func(r *Room) { r.Disconnect(t.id, t.conn) })
		return
	}
	defer q.mu.Unlock()
	if c := t.call; c != nil { // one short: the others wait for another
		others := slices.DeleteFunc(slices.Clone(c.people), func(o *Ticket) bool { return o == t })
		q.end(c)
		q.waiting = append(others, q.waiting...)
	}
	q.waiting = slices.DeleteFunc(q.waiting, func(o *Ticket) bool { return o == t })
	q.gather()
}

func (t *Ticket) send(msg any) { t.conn.Send(encode(msg)) }

// rude words that strangers should not have to read. Friends' rooms are their
// own business.
var rude = []string{"anjing", "anjg", "bangsat", "babi", "kontol", "kntl", "memek", "mmk", "ngentot", "entot",
	"jancok", "jancuk", "goblok", "tolol", "bajingan", "pepek", "pelacur", "lonte", "fuck", "shit", "bitch",
	"nigg", "cunt", "hitler"}

// decentName drops a nickname with one of them in it; the room gives another.
func decentName(name string) string {
	plain := strings.NewReplacer("0", "o", "1", "i", "3", "e", "4", "a", "5", "s", " ", "", ".", "", "-", "", "_", "").
		Replace(strings.ToLower(name))
	for _, word := range rude {
		if strings.Contains(plain, word) {
			return ""
		}
	}
	return name
}
