package room

import (
	"crypto/rand"
	"sync"
	"time"

	"github.com/Leficullen/lempar-sandal/server/game"
)

// Hub holds the open rooms and runs each on a goroutine of its own.
type Hub struct {
	Max int // rooms open at once, matches from the queue not counted
	// MaxMatches is how many matches from the queue run at once, so that
	// strangers and groups of friends never take each other's places.
	MaxMatches int
	Step       time.Duration // time between ticks; tests shorten it

	mu      sync.Mutex
	rooms   map[string]*Runner
	matches int    // of them, from the queue
	closed  func() // called when a match from the queue has closed
}

// NewHub makes a hub that runs matches in real time.
func NewHub(max int) *Hub {
	return &Hub{Max: max, MaxMatches: 2, Step: time.Second / game.TickRate, rooms: map[string]*Runner{}}
}

// Runner is the way in to one running room.
type Runner struct {
	cmds   chan func(*Room)
	done   chan struct{}
	public bool
}

// Done is closed once the room has closed.
func (r *Runner) Done() <-chan struct{} { return r.done }

// Do runs f on the room's goroutine and waits for it. It reports false, without
// running f, when the room has closed.
func (r *Runner) Do(f func(*Room)) bool {
	finished := make(chan struct{})
	select {
	case r.cmds <- func(room *Room) { f(room); close(finished) }:
		<-finished
		return true
	case <-r.done:
		return false
	}
}

// Create opens a room under a new code.
func (h *Hub) Create(size int) (*Runner, error) {
	h.mu.Lock()
	defer h.mu.Unlock()
	if len(h.rooms)-h.matches >= h.Max {
		return nil, ErrBusy
	}
	return h.open(size, false), nil
}

// createMatch opens a room for a match from the queue.
func (h *Hub) createMatch(size int) (*Runner, error) {
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.matches >= h.MaxMatches {
		return nil, ErrBusy
	}
	h.matches++
	return h.open(size, true), nil
}

// freeMatches is how many more matches from the queue could start now.
func (h *Hub) freeMatches() int {
	h.mu.Lock()
	defer h.mu.Unlock()
	return h.MaxMatches - h.matches
}

// open needs the lock held.
func (h *Hub) open(size int, public bool) *Runner {
	code := newCode()
	for h.rooms[code] != nil {
		code = newCode()
	}
	r := &Runner{cmds: make(chan func(*Room)), done: make(chan struct{}), public: public}
	h.rooms[code] = r
	room := New(code, size)
	room.public = public
	go h.run(r, room)
	return r
}

// Find returns the room with this code.
func (h *Hub) Find(code string) (*Runner, error) {
	h.mu.Lock()
	defer h.mu.Unlock()
	if r := h.rooms[code]; r != nil {
		return r, nil
	}
	return nil, ErrNoRoom
}

// Free reports whether another room can be opened.
func (h *Hub) Free() bool {
	h.mu.Lock()
	defer h.mu.Unlock()
	return len(h.rooms)-h.matches < h.Max
}

// Count returns the number of open rooms, matches from the queue included.
func (h *Hub) Count() int {
	h.mu.Lock()
	defer h.mu.Unlock()
	return len(h.rooms)
}

func (h *Hub) run(r *Runner, room *Room) {
	ticker := time.NewTicker(h.Step)
	defer ticker.Stop()
	last := time.Now()
	for !room.Expired() {
		select {
		case f := <-r.cmds:
			f(room)
		case <-ticker.C:
			now := time.Now()
			room.Lagged(now.Sub(last) - h.Step)
			last = now
			room.Tick()
		}
	}
	h.mu.Lock()
	delete(h.rooms, room.Code)
	if r.public {
		h.matches--
	}
	closed := h.closed
	h.mu.Unlock()
	close(r.done)
	if r.public && closed != nil {
		closed()
	}
}

// newCode returns five letters that are hard to mix up when read out loud.
func newCode() string {
	const letters = "ABCDEFGHJKLMNPQRSTUVWXYZ"
	b := make([]byte, 5)
	rand.Read(b)
	for i := range b {
		b[i] = letters[int(b[i])%len(letters)]
	}
	return string(b)
}
