package main

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/coder/websocket"

	"github.com/Leficullen/lempar-sandal/server/room"
)

type message struct {
	T     string `json:"t"`
	Code  string `json:"code"`
	Token string `json:"token"`
	Phase string `json:"phase"`
	You   int    `json:"you"`
}

type player struct {
	t    *testing.T
	ctx  context.Context
	conn *websocket.Conn
}

func serve(t *testing.T, step time.Duration) (*httptest.Server, *room.Hub) {
	hub := room.NewHub(2)
	hub.Step = step
	server := httptest.NewServer(routes(t.TempDir(), hub, newSockets(hub, nil, "")))
	t.Cleanup(server.Close)
	return server, hub
}

func dial(t *testing.T, server *httptest.Server) player {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
	t.Cleanup(cancel)
	conn, _, err := websocket.Dial(ctx, server.URL+"/ws",
		&websocket.DialOptions{CompressionMode: websocket.CompressionContextTakeover})
	if err != nil {
		t.Fatal(err)
	}
	conn.SetReadLimit(1 << 20)
	t.Cleanup(func() { conn.CloseNow() })
	return player{t, ctx, conn}
}

func (p player) send(msg map[string]any) {
	p.t.Helper()
	b, _ := json.Marshal(msg)
	if err := p.conn.Write(p.ctx, websocket.MessageText, b); err != nil {
		p.t.Fatal(err)
	}
}

// until reads until a message of this kind that also satisfies ok.
func (p player) until(kind string, ok func(message) bool) message {
	p.t.Helper()
	for {
		_, b, err := p.conn.Read(p.ctx)
		if err != nil {
			p.t.Fatalf("waiting for %s: %v", kind, err)
		}
		var m message
		json.Unmarshal(b, &m)
		if m.T == kind && (ok == nil || ok(m)) {
			return m
		}
	}
}

func (p player) hello(request map[string]any) message {
	p.t.Helper()
	p.send(map[string]any{"t": "hello", "v": room.Version, "name": "A"})
	p.send(request)
	return p.until("welcome", nil)
}

func TestTwoClientsFinishAMatch(t *testing.T) {
	server, _ := serve(t, time.Millisecond)
	a, b := dial(t, server), dial(t, server)
	code := a.hello(map[string]any{"t": "create", "size": 3}).Code
	b.hello(map[string]any{"t": "join", "code": " " + strings.ToLower(code)})
	done := make(chan int)
	go func() { // b keeps reading, so that it is not dropped as too slow
		you := b.until("start", nil).You
		b.until("room", func(m message) bool { return m.Phase == room.PhaseResult })
		done <- you
	}()
	a.send(map[string]any{"t": "start"})
	if you := a.until("start", nil).You; you != 0 {
		t.Fatalf("host's child: %d", you)
	}
	a.until("room", func(m message) bool { return m.Phase == room.PhaseResult })
	if you := <-done; you != 3 {
		t.Fatalf("guest's child: %d", you)
	}
}

// Six strangers find each other, play, and one gets back in after a dropped line.
func TestTheQueueOverTheWire(t *testing.T) {
	server, hub := serve(t, time.Second/30)
	var all []player
	for i := range 6 {
		p := dial(t, server)
		p.send(map[string]any{"t": "hello", "v": room.Version, "name": "A", "look": []int{1, 1, 1, 1}})
		p.send(map[string]any{"t": "queue"})
		if i < 5 {
			p.until("queue", nil)
		}
		all = append(all, p)
	}
	for _, p := range all {
		p.until("ready", nil)
		p.send(map[string]any{"t": "yes"})
	}
	welcome := all[2].until("welcome", nil)
	child := all[2].until("start", nil).You
	if hub.Count() != 1 {
		t.Fatalf("%d rooms", hub.Count())
	}
	all[2].conn.CloseNow()
	again := dial(t, server)
	again.hello(map[string]any{"t": "join", "code": welcome.Code, "token": welcome.Token})
	if got := again.until("start", nil).You; got != child {
		t.Fatalf("child %d, had %d", got, child)
	}
	stranger := dial(t, server)
	stranger.send(map[string]any{"t": "hello", "v": room.Version, "name": "B"})
	stranger.send(map[string]any{"t": "join", "code": welcome.Code})
	if got := stranger.until("error", nil).Code; got != "noRoom" {
		t.Fatalf("a stranger with the code: %q", got)
	}
	resp, err := http.Get(server.URL + "/waiting")
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	var count struct{ Waiting int }
	if err := json.NewDecoder(resp.Body).Decode(&count); err != nil || count.Waiting != 0 {
		t.Fatalf("waiting: %+v %v", count, err)
	}
}

func TestRejoinWithToken(t *testing.T) {
	server, _ := serve(t, time.Second/30)
	a, b := dial(t, server), dial(t, server)
	code := a.hello(map[string]any{"t": "create", "size": 3}).Code
	token := b.hello(map[string]any{"t": "join", "code": code}).Token
	a.send(map[string]any{"t": "start"})
	child := b.until("start", nil).You
	b.conn.CloseNow()
	again := dial(t, server)
	again.hello(map[string]any{"t": "join", "code": code, "token": token})
	if got := again.until("start", nil).You; got != child {
		t.Fatalf("child %d, had %d", got, child)
	}
}

func TestRefusals(t *testing.T) {
	server, hub := serve(t, time.Second/30)
	for name, c := range map[string]struct {
		hello, request map[string]any
		code           string
	}{
		"old page":     {map[string]any{"t": "hello", "v": room.Version + 1}, nil, "version"},
		"unknown room": {map[string]any{"t": "hello", "v": room.Version}, map[string]any{"t": "join", "code": "ZZZZZ"}, "noRoom"},
	} {
		p := dial(t, server)
		p.send(c.hello)
		if c.request != nil {
			p.send(c.request)
		}
		if got := p.until("error", nil).Code; got != c.code {
			t.Errorf("%s: %q", name, got)
		}
	}
	for range hub.Max {
		dial(t, server).hello(map[string]any{"t": "create"})
	}
	p := dial(t, server)
	p.send(map[string]any{"t": "hello", "v": room.Version})
	p.send(map[string]any{"t": "create"})
	if got := p.until("error", nil).Code; got != "busy" {
		t.Errorf("room limit: %q", got)
	}
}

func TestOtherSitesAndOversizedMessagesAreRefused(t *testing.T) {
	server, _ := serve(t, time.Second/30)
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	_, resp, err := websocket.Dial(ctx, server.URL+"/ws",
		&websocket.DialOptions{HTTPHeader: http.Header{"Origin": {"http://elsewhere.example"}}})
	if err == nil || resp == nil || resp.StatusCode != http.StatusForbidden {
		t.Fatalf("another site was let in: %v", err)
	}
	p := dial(t, server)
	p.send(map[string]any{"t": "hello", "v": room.Version, "name": strings.Repeat("x", 2*maxMessage)})
	if _, _, err := p.conn.Read(p.ctx); websocket.CloseStatus(err) != websocket.StatusMessageTooBig {
		t.Fatalf("oversized message: %v", err)
	}
}

func TestAddressLimit(t *testing.T) {
	s := newSockets(room.NewHub(1), nil, "X-Forwarded-For")
	for range perAddress {
		if !s.enter("a") {
			t.Fatal("refused too early")
		}
	}
	if s.enter("a") || !s.enter("b") {
		t.Fatal("limit is per address")
	}
	r := httptest.NewRequest("GET", "/ws", nil)
	r.Header.Set("X-Forwarded-For", "6.6.6.6, 10.0.0.9")
	if got := s.address(r); got != "10.0.0.9" {
		t.Fatalf("address: %q", got)
	}
}

func TestOneAddressCannotTakeEveryRoom(t *testing.T) {
	hub := room.NewHub(5)
	server := httptest.NewServer(routes(t.TempDir(), hub, newSockets(hub, nil, "")))
	t.Cleanup(server.Close)
	create := map[string]any{"t": "create", "size": 3}
	first := dial(t, server)
	first.hello(create)
	dial(t, server).hello(create)
	third := dial(t, server)
	third.send(map[string]any{"t": "hello", "v": room.Version, "name": "A"})
	third.send(create)
	if m := third.until("error", nil); m.Code != room.ErrMyRooms.Code {
		t.Fatalf("a third room: %+v", m)
	}
	// Leaving on purpose closes the room and gives the place back.
	first.send(map[string]any{"t": "leave"})
	for start := time.Now(); hub.Count() > 1; time.Sleep(time.Millisecond) {
		if time.Since(start) > 5*time.Second {
			t.Fatal("the room stayed open after its last player left")
		}
	}
	time.Sleep(50 * time.Millisecond) // the place is freed just after
	dial(t, server).hello(create)
}
