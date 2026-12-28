// Command server serves the web build and runs online rooms.
package main

import (
	"flag"
	"fmt"
	"log"
	"net/http"
	"os"
	"strings"
	"time"

	"github.com/Leficullen/lempar-sandal/server/room"
)

// routes puts the game's page, its WebSocket and a health check on one address.
func routes(dir string, hub *room.Hub, ws *sockets) http.Handler {
	mux := http.NewServeMux()
	mux.Handle("/ws", ws)
	mux.HandleFunc("/healthz", func(w http.ResponseWriter, _ *http.Request) {
		fmt.Fprintf(w, "ok, %d rooms\n", hub.Count())
	})
	// For the menu: whether anyone is looking for opponents.
	mux.HandleFunc("/waiting", func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		w.Header().Set("Content-Type", "application/json")
		fmt.Fprintf(w, "{\"waiting\":%d}\n", ws.queue.Waiting())
	})
	mux.Handle("/", files(dir))
	return mux
}

func main() {
	addr := flag.String("addr", "127.0.0.1:8060", "listen address; use 0.0.0.0:8060 for others on your network")
	dir := flag.String("dir", "../build/web", "web build to serve")
	rooms := flag.Int("max-rooms", 10, "rooms open at once")
	matches := flag.Int("max-matches", 2, "matches between strangers at once, besides the rooms")
	origins := flag.String("origins", "", "comma separated hosts whose pages may connect, besides this server's own")
	ipFrom := flag.String("client-ip-header", "", "header with the player's address, only behind a proxy that sets it")
	connections := flag.Int("per-address", perAddress, "connections open at once from one address")
	created := flag.Int("rooms-per-address", roomsPerAddress, "rooms open at once that one address created")
	fromEnvironment()
	flag.Parse()

	var allowed []string
	if *origins != "" {
		allowed = strings.Split(*origins, ",")
	}
	hub := room.NewHub(*rooms)
	hub.MaxMatches = *matches
	ws := newSockets(hub, allowed, *ipFrom)
	ws.perAddress, ws.roomsPerAddress = *connections, *created
	server := &http.Server{
		Addr:              *addr,
		Handler:           routes(*dir, hub, ws),
		ReadHeaderTimeout: 10 * time.Second,
	}
	log.Printf("serving %s on http://%s", *dir, *addr)
	log.Fatal(server.ListenAndServe())
}

// fromEnvironment lets each flag come from the environment too, such as
// -max-rooms from LEMPAR_MAX_ROOMS. The command line wins.
func fromEnvironment() {
	flag.VisitAll(func(f *flag.Flag) {
		name := "LEMPAR_" + strings.ToUpper(strings.ReplaceAll(f.Name, "-", "_"))
		if value := os.Getenv(name); value != "" {
			if err := f.Value.Set(value); err != nil {
				log.Fatalf("%s: %v", name, err)
			}
		}
	})
}
