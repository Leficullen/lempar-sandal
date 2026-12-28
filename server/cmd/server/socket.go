package main

import (
	"context"
	"encoding/json"
	"log"
	"net"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/coder/websocket"

	"github.com/Leficullen/lempar-sandal/server/room"
)

const (
	maxMessage      = 1024 // bytes; the largest real message is an input of under 200
	queue           = 512  // messages waiting to be written before a player is dropped
	messageRate     = 180  // per second; a browser sends about 60
	messageBurst    = 600  // what a stalled connection may deliver at once
	perAddress      = 20   // connections; a full 7 vs 7 behind one router is 14
	roomsPerAddress = 2    // so that one visitor cannot take every room
	pingEvery       = 10 * time.Second
	patience        = 10 * time.Second
)

// sockets serves the WebSocket endpoint.
type sockets struct {
	hub     *room.Hub
	queue   *room.Queue
	origins []string // extra hosts allowed to connect, besides the page's own
	ipFrom  string   // header holding the player's address behind a proxy

	perAddress, roomsPerAddress int

	mu    sync.Mutex
	count map[string]int // open connections by address
	rooms map[string]int // open rooms by the address that created them
}

func newSockets(hub *room.Hub, origins []string, ipFrom string) *sockets {
	return &sockets{
		hub: hub, queue: room.NewQueue(hub), origins: origins, ipFrom: ipFrom,
		perAddress: perAddress, roomsPerAddress: roomsPerAddress,
		count: map[string]int{}, rooms: map[string]int{},
	}
}

// client is one connection as a room sees it.
type client struct {
	out    chan []byte
	cancel context.CancelFunc
}

// Send queues a message. A player too slow to keep up is dropped; they can join
// again and get their child back.
func (c *client) Send(b []byte) {
	select {
	case c.out <- b:
	default:
		c.cancel()
	}
}

func (c *client) Close() { c.cancel() }

func (s *sockets) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	address := s.address(r)
	if !s.enter(address) {
		http.Error(w, "too many connections", http.StatusTooManyRequests)
		return
	}
	defer s.exit(address)
	// Accept refuses pages from other sites. Compression keeps its window from
	// one snapshot to the next, which shrinks them about sixteen times.
	conn, err := websocket.Accept(w, r, &websocket.AcceptOptions{
		OriginPatterns:  s.origins,
		CompressionMode: websocket.CompressionContextTakeover,
	})
	if err != nil {
		return
	}
	defer conn.CloseNow()
	conn.SetReadLimit(maxMessage)
	ctx, cancel := context.WithCancel(r.Context())
	defer cancel()
	c := &client{out: make(chan []byte, queue), cancel: cancel}

	hello, ok := read(ctx, conn, patience)
	if !ok || hello.T != "hello" {
		return
	}
	if hello.V != room.Version {
		refuse(ctx, conn, room.ErrVersion)
		return
	}
	place, err := s.enterRoom(ctx, conn, c, hello, address)
	if err != nil {
		if e, ok := err.(room.Error); ok {
			refuse(ctx, conn, e)
		}
		return
	}
	defer place.Leave()
	go write(ctx, conn, c)

	allowance, last := float64(messageBurst), time.Now()
	for {
		msg, ok := read(ctx, conn, 0)
		if !ok {
			return
		}
		now := time.Now()
		allowance = min(messageBurst, allowance+now.Sub(last).Seconds()*messageRate) - 1
		last = now
		if allowance < 0 {
			return
		}
		if !place.Handle(msg) || msg.T == "leave" {
			return
		}
	}
}

// place is where a connection's messages go: a room, or the queue.
type place interface {
	Handle(room.ClientMessage) bool // false once it is gone
	Leave()
}

// seat is someone's place in a room.
type seat struct {
	runner *room.Runner
	id     int
	c      *client
}

func (s seat) Handle(msg room.ClientMessage) bool {
	return s.runner.Do(func(r *room.Room) { r.Handle(s.id, msg) })
}

func (s seat) Leave() { s.runner.Do(func(r *room.Room) { r.Disconnect(s.id, s.c) }) }

// enterRoom reads the create, join or queue request that follows hello.
func (s *sockets) enterRoom(ctx context.Context, conn *websocket.Conn, c *client, hello room.ClientMessage, address string) (place, error) {
	msg, ok := read(ctx, conn, patience)
	if !ok {
		return nil, context.Canceled
	}
	var runner *room.Runner
	var err error
	switch msg.T {
	case "queue":
		return s.queue.Enter(c, hello.Name, hello.Look), nil
	case "create":
		runner, err = s.create(msg.Size, address)
		if err == nil {
			runner.Do(func(r *room.Room) { r.SetMap(msg.Map) })
		}
	case "join":
		runner, err = s.hub.Find(strings.ToUpper(strings.TrimSpace(msg.Code)))
	default:
		return nil, context.Canceled
	}
	if err != nil {
		return nil, err
	}
	var id int
	if !runner.Do(func(r *room.Room) { id, err = r.Join(c, hello.Name, msg.Token, msg.Spare, hello.Look...) }) {
		return nil, room.ErrNoRoom
	}
	return seat{runner, id, c}, err
}

// create opens a room and counts it against the address until it closes.
func (s *sockets) create(size int, address string) (*room.Runner, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	// A full server says so to everyone, whoever filled it.
	if s.hub.Free() && s.rooms[address] >= s.roomsPerAddress {
		return nil, room.ErrMyRooms
	}
	runner, err := s.hub.Create(size)
	if err != nil {
		return nil, err
	}
	s.rooms[address]++
	// The address also shows whether the proxy header is set up.
	log.Printf("room opened by %s, %d open", address, s.hub.Count())
	go func() {
		<-runner.Done()
		s.mu.Lock()
		defer s.mu.Unlock()
		if s.rooms[address]--; s.rooms[address] <= 0 {
			delete(s.rooms, address)
		}
	}()
	return runner, nil
}

// read waits for one message; limit 0 waits as long as the connection lives.
func read(ctx context.Context, conn *websocket.Conn, limit time.Duration) (msg room.ClientMessage, ok bool) {
	if limit > 0 {
		var cancel context.CancelFunc
		ctx, cancel = context.WithTimeout(ctx, limit)
		defer cancel()
	}
	_, b, err := conn.Read(ctx)
	if err != nil {
		return msg, false
	}
	return msg, json.Unmarshal(b, &msg) == nil
}

// write sends the queue, and pings so that a vanished player is noticed. A
// browser answers pings even while its tab is hidden and the game is paused.
func write(ctx context.Context, conn *websocket.Conn, c *client) {
	defer c.cancel()
	ping := time.NewTicker(pingEvery)
	defer ping.Stop()
	for {
		select {
		case b := <-c.out:
			timed, done := context.WithTimeout(ctx, patience)
			err := conn.Write(timed, websocket.MessageText, b)
			done()
			if err != nil {
				return
			}
		case <-ping.C:
			timed, done := context.WithTimeout(ctx, patience)
			err := conn.Ping(timed)
			done()
			if err != nil {
				return
			}
		case <-ctx.Done():
			return
		}
	}
}

func refuse(ctx context.Context, conn *websocket.Conn, e room.Error) {
	b, _ := json.Marshal(map[string]string{"t": "error", "code": e.Code, "message": e.Message})
	timed, done := context.WithTimeout(ctx, patience)
	defer done()
	if conn.Write(timed, websocket.MessageText, b) == nil {
		conn.Close(websocket.StatusNormalClosure, e.Code)
	}
}

// address identifies where a connection comes from, for the per-address limit.
func (s *sockets) address(r *http.Request) string {
	if s.ipFrom != "" {
		// A proxy appends what it saw, so the last entry is the one to trust.
		parts := strings.Split(r.Header.Get(s.ipFrom), ",")
		if last := strings.TrimSpace(parts[len(parts)-1]); last != "" {
			return last
		}
	}
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		return r.RemoteAddr
	}
	return host
}

func (s *sockets) enter(address string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.count[address] >= s.perAddress {
		return false
	}
	s.count[address]++
	return true
}

func (s *sockets) exit(address string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.count[address]--; s.count[address] <= 0 {
		delete(s.count, address)
	}
}
