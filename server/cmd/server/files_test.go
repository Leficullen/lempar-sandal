package main

import (
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
)

func TestFilesSendTheCompressedCopy(t *testing.T) {
	dir := t.TempDir()
	for name, body := range map[string]string{
		"game.wasm": "plain", "game.wasm.gz": "packed", "data.pck.gz": "packed", "game.wasm.br": "small", "index.html": "page",
	} {
		if err := os.WriteFile(filepath.Join(dir, name), []byte(body), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	handler := files(dir)
	get := func(path, accept string) *httptest.ResponseRecorder {
		r := httptest.NewRequest(http.MethodGet, path, nil)
		r.Header.Set("Accept-Encoding", accept)
		w := httptest.NewRecorder()
		handler.ServeHTTP(w, r)
		return w
	}
	for _, c := range []struct{ path, accept, body, encoding, kind string }{
		{"/game.wasm", "gzip, br", "small", "br", "application/wasm"},
		{"/game.wasm", "gzip", "packed", "gzip", "application/wasm"},
		{"/game.wasm", "br;q=0, gzip", "packed", "gzip", "application/wasm"},
		{"/data.pck", "br, gzip", "packed", "gzip", "application/octet-stream"},
		{"/game.wasm", "", "plain", "", "application/wasm"},
		{"/data.pck", "gzip", "packed", "gzip", "application/octet-stream"},
		{"/", "gzip", "page", "", "text/html; charset=utf-8"},
	} {
		w := get(c.path, c.accept)
		h := w.Header()
		if w.Body.String() != c.body || h.Get("Content-Encoding") != c.encoding || h.Get("Content-Type") != c.kind {
			t.Errorf("%s (%q): %q, %q, %q", c.path, c.accept, w.Body, h.Get("Content-Encoding"), h.Get("Content-Type"))
		}
	}
}
