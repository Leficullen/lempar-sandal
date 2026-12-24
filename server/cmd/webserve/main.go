// Command webserve serves the exported web build for local testing.
package main

import (
	"flag"
	"log"
	"net/http"
)

func main() {
	addr := flag.String("addr", "127.0.0.1:8060", "listen address")
	dir := flag.String("dir", "../build/web", "directory to serve")
	flag.Parse()
	files := http.FileServer(http.Dir(*dir))
	log.Printf("serving %s on http://%s", *dir, *addr)
	log.Fatal(http.ListenAndServe(*addr, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-cache")
		files.ServeHTTP(w, r)
	})))
}
