package main

import "net/http"

// newHandler answers requests of the tests without a port
func newHandler(notes Notes) http.Handler {
	return newServer(":0", notes)
}
