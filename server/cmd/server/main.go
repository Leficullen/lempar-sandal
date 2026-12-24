// Command server serves the web build and runs online rooms.
package main

import (
	"flag"
	"fmt"
	"log"
	"net/http"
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
	files := http.FileServer(http.Dir(dir))
	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-cache")
		files.ServeHTTP(w, r)
	})
	return mux
}

func main() {
	addr := flag.String("addr", "127.0.0.1:8060", "listen address; use 0.0.0.0:8060 for others on your network")
	dir := flag.String("dir", "../build/web", "web build to serve")
	rooms := flag.Int("max-rooms", 10, "rooms open at once")
	origins := flag.String("origins", "", "comma separated hosts whose pages may connect, besides this server's own")
	ipFrom := flag.String("client-ip-header", "", "header with the player's address, only behind a proxy that sets it")
	flag.Parse()

	var allowed []string
	if *origins != "" {
		allowed = strings.Split(*origins, ",")
	}
	hub := room.NewHub(*rooms)
	server := &http.Server{
		Addr:              *addr,
		Handler:           routes(*dir, hub, newSockets(hub, allowed, *ipFrom)),
		ReadHeaderTimeout: 10 * time.Second,
	}
	log.Printf("serving %s on http://%s", *dir, *addr)
	log.Fatal(server.ListenAndServe())
}
