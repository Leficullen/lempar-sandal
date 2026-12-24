package main

import (
	"mime"
	"net/http"
	"path"
	"strings"
)

// files serves the web build. Where a file has a .gz copy beside it, browsers
// that accept gzip get that: the first visit is then about a third of the size.
func files(dir string) http.Handler {
	root := http.Dir(dir)
	plain := http.FileServer(root)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		// Ask every time, so that a new release is picked up at once.
		w.Header().Set("Cache-Control", "no-cache")
		w.Header().Set("Vary", "Accept-Encoding")
		name := path.Clean("/" + r.URL.Path)
		if strings.Contains(r.Header.Get("Accept-Encoding"), "gzip") {
			if f, err := root.Open(name + ".gz"); err == nil {
				defer f.Close()
				if info, err := f.Stat(); err == nil {
					kind := mime.TypeByExtension(path.Ext(name))
					if kind == "" {
						kind = "application/octet-stream"
					}
					w.Header().Set("Content-Type", kind)
					w.Header().Set("Content-Encoding", "gzip")
					http.ServeContent(w, r, name, info.ModTime(), f)
					return
				}
			}
		}
		plain.ServeHTTP(w, r)
	})
}
