// Command loadtest fills a running server with pretend players, to see whether
// it and its connection keep up. Every connection comes from one address, so
// raise the server's -per-address and -rooms-per-address while testing.
package main

import (
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"log"
	"math"
	"math/rand/v2"
	"net"
	"net/http"
	"slices"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/coder/websocket"

	"github.com/Leficullen/lempar-sandal/server/game"
	"github.com/Leficullen/lempar-sandal/server/room"
)

type results struct {
	mu        sync.Mutex
	measuring bool
	snapshots int
	gaps      []float64 // ms between snapshots at one player
	pings     []float64 // ms there and back
	dropped   int
}

func (r *results) add(f func()) {
	r.mu.Lock()
	defer r.mu.Unlock()
	f()
}

// compressed is whether the last connection agreed to compression. Without it
// the upload is many times larger, and a proxy in between can take it away.
var compressed bool

// received counts the bytes that reach us, as the server's upload would.
var received atomic.Int64

type counted struct{ net.Conn }

func (c counted) Read(b []byte) (int, error) {
	n, err := c.Conn.Read(b)
	received.Add(int64(n))
	return n, err
}

var web = &http.Client{Transport: &http.Transport{
	DialContext: func(ctx context.Context, network, address string) (net.Conn, error) {
		c, err := (&net.Dialer{}).DialContext(ctx, network, address)
		return counted{c}, err
	},
}}

type message struct {
	T       string `json:"t"`
	Code    string `json:"code"`
	Phase   string `json:"phase"`
	Message string `json:"message"`
	TS      int64  `json:"ts"`
}

type player struct{ conn *websocket.Conn }

func (p player) send(ctx context.Context, m any) error {
	b, err := json.Marshal(m)
	if err != nil {
		return err
	}
	return p.conn.Write(ctx, websocket.MessageText, b)
}

func (p player) read(ctx context.Context) (m message, err error) {
	_, b, err := p.conn.Read(ctx)
	if err == nil {
		err = json.Unmarshal(b, &m)
	}
	return m, err
}

// enter connects and creates or joins a room, returning its code.
func enter(ctx context.Context, url string, request room.ClientMessage) (player, string) {
	conn, resp, err := websocket.Dial(ctx, url, &websocket.DialOptions{
		HTTPClient: web, CompressionMode: websocket.CompressionContextTakeover})
	if err != nil {
		if resp != nil && resp.StatusCode == http.StatusTooManyRequests {
			log.Fatal("refused: raise the server's -per-address for the test")
		}
		log.Fatal(err)
	}
	compressed = strings.Contains(resp.Header.Get("Sec-WebSocket-Extensions"), "permessage-deflate")
	conn.SetReadLimit(1 << 20)
	p := player{conn}
	for _, m := range []room.ClientMessage{{T: "hello", V: room.Version, Name: "Uji"}, request} {
		if err := p.send(ctx, m); err != nil {
			log.Fatal(err)
		}
	}
	for {
		m, err := p.read(ctx)
		if err != nil {
			log.Fatal(err)
		}
		switch m.T {
		case "error":
			log.Fatalf("refused: %s", m.Message)
		case "welcome":
			return p, m.Code
		}
	}
}

func (p player) listen(ctx context.Context, host bool, r *results) {
	var last time.Time
	for {
		m, err := p.read(ctx)
		if err != nil {
			if ctx.Err() == nil {
				r.add(func() { r.dropped++ })
			}
			return
		}
		now := time.Now()
		switch m.T {
		case "snapshot":
			r.add(func() {
				if r.measuring {
					r.snapshots++
					if !last.IsZero() {
						r.gaps = append(r.gaps, float64(now.Sub(last).Microseconds())/1000)
					}
				}
			})
			last = now
		case "pong":
			r.add(func() {
				if r.measuring {
					r.pings = append(r.pings, float64(now.UnixMicro()-m.TS)/1000)
				}
			})
		case "room":
			if host && m.Phase == room.PhaseResult {
				p.send(ctx, room.ClientMessage{T: "start"})
			}
		}
	}
}

// play sends what a busy browser would: 60 inputs a second and a ping.
func (p player) play(ctx context.Context) {
	tick := time.NewTicker(time.Second / game.TickRate)
	defer tick.Stop()
	var in game.Input
	for n := 0; ; n++ {
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
		}
		if n%game.TickRate == 0 {
			angle := rand.Float64() * 2 * math.Pi
			in.MX, in.MZ, in.Aim = math.Cos(angle), math.Sin(angle), rand.Float64()*2*math.Pi
		}
		in.Throw, in.Power = rand.IntN(3*game.TickRate) == 0, 0.5+rand.Float64()/2
		if p.send(ctx, room.ClientMessage{T: "input", Seq: n + 1, Input: in}) != nil {
			return
		}
		if n%(2*game.TickRate) == 0 {
			p.send(ctx, room.ClientMessage{T: "ping", TS: time.Now().UnixMicro()})
		}
	}
}

// at returns the value this fraction of the way up a sorted list.
func at(sorted []float64, fraction float64) float64 {
	if len(sorted) == 0 {
		return 0
	}
	return sorted[int(fraction*float64(len(sorted)-1))]
}

func main() {
	url := flag.String("url", "ws://127.0.0.1:8060/ws", "the server; wss://your.domain/ws once deployed")
	rooms := flag.Int("rooms", 5, "rooms playing at once")
	size := flag.Int("size", 7, "children a side: 3, 5 or 7")
	length := flag.Duration("duration", time.Minute, "how long to measure")
	flag.Parse()

	ctx, stop := context.WithCancel(context.Background())
	defer stop()
	r := &results{}
	var players, hosts []player
	for range *rooms {
		host, code := enter(ctx, *url, room.ClientMessage{T: "create", Size: *size})
		hosts, players = append(hosts, host), append(players, host)
		go host.listen(ctx, true, r)
		for range 2**size - 1 {
			p, _ := enter(ctx, *url, room.ClientMessage{T: "join", Code: code})
			players = append(players, p)
			go p.listen(ctx, false, r)
		}
	}
	for _, h := range hosts {
		h.send(ctx, room.ClientMessage{T: "start"})
	}
	for _, p := range players {
		go p.play(ctx)
	}
	time.Sleep(2 * time.Second) // let it settle
	received.Store(0)
	r.add(func() { r.measuring = true })
	log.Printf("%d rooms, %d players: measuring for %v", *rooms, len(players), *length)
	time.Sleep(*length)
	bytes := received.Load()

	r.mu.Lock()
	r.measuring = false
	slices.Sort(r.gaps)
	slices.Sort(r.pings)
	seconds := length.Seconds()
	fmt.Printf("snapshots per player per second: %.1f (full speed is %d)\n",
		float64(r.snapshots)/float64(len(players))/seconds, game.TickRate)
	fmt.Printf("between snapshots: median %.0f ms, 99%% under %.0f ms, worst %.0f ms\n",
		at(r.gaps, 0.5), at(r.gaps, 0.99), at(r.gaps, 1))
	fmt.Printf("ping: median %.0f ms, 99%% under %.0f ms\n", at(r.pings, 0.5), at(r.pings, 0.99))
	fmt.Printf("server upload: %.1f Mbit/s, compressed: %t\n", float64(bytes)*8/seconds/1e6, compressed)
	fmt.Printf("dropped connections: %d\n", r.dropped)
	r.mu.Unlock()

	// Leaving on purpose closes the rooms at once.
	for _, p := range players {
		p.send(ctx, room.ClientMessage{T: "leave"})
	}
	time.Sleep(time.Second)
}
