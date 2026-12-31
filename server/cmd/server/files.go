package main

import (
	"mime"
	"net/http"
	"path"
	"strings"
)

// The compressed copies a build may hold, the smallest first.
var copies = []struct{ encoding, ext string }{{"br", ".br"}, {"gzip", ".gz"}}

// files serves the web build. Where a file has a compressed copy beside it,
// browsers that accept it get that: the first visit is then a fraction of the size.
func files(dir string) http.Handler {
	root := http.Dir(dir)
	plain := http.FileServer(root)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		// Ask every time, so that a new release is picked up at once.
		w.Header().Set("Cache-Control", "no-cache")
		w.Header().Set("Vary", "Accept-Encoding")
		name := path.Clean("/" + r.URL.Path)
		for _, c := range copies {
			if accepts(r.Header.Get("Accept-Encoding"), c.encoding) && send(w, r, root, name, c.encoding, c.ext) {
				return
			}
		}
		plain.ServeHTTP(w, r)
	})
}

// accepts reports whether an Accept-Encoding header names this encoding and
// does not refuse it with a weight of nothing.
func accepts(header, encoding string) bool {
	for part := range strings.SplitSeq(header, ",") {
		name, weight, _ := strings.Cut(part, ";")
		if strings.TrimSpace(name) == encoding {
			return strings.TrimSpace(weight) != "q=0"
		}
	}
	return false
}

// send answers with the compressed copy of a file, if there is one.
func send(w http.ResponseWriter, r *http.Request, root http.Dir, name, encoding, ext string) bool {
	f, err := root.Open(name + ext)
	if err != nil {
		return false
	}
	defer f.Close()
	info, err := f.Stat()
	if err != nil {
		return false
	}
	kind := mime.TypeByExtension(path.Ext(name))
	if kind == "" {
		kind = "application/octet-stream"
	}
	w.Header().Set("Content-Type", kind)
	w.Header().Set("Content-Encoding", encoding)
	http.ServeContent(w, r, name, info.ModTime(), f)
	return true
}
