// Command push-auth answers Caddy's forward_auth for pushes of metrics, logs
// and traces. It allows the grafana.push_token credential as a bearer token or
// as the password of any username, and nothing at all without one.
package main

import (
	"bytes"
	"crypto/subtle"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"strings"
)

func main() {
	token, err := os.ReadFile(filepath.Join(os.Getenv("CREDENTIALS_DIRECTORY"), "grafana.push_token"))
	token = bytes.TrimSpace(token)
	if err != nil || len(token) == 0 {
		log.Print("no grafana.push_token credential, so every push is refused")
		token = nil
	}
	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		got, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
		if !ok {
			_, got, ok = r.BasicAuth()
		}
		if ok && token != nil && subtle.ConstantTimeCompare([]byte(got), token) == 1 {
			return
		}
		w.Header().Set("WWW-Authenticate", `Basic realm="push"`)
		http.Error(w, "Unauthorized", http.StatusUnauthorized)
	})
	log.Fatal(http.ListenAndServe("127.0.0.1:9094", nil))
}
