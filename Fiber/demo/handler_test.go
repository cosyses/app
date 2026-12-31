package main

import (
	"net/http"

	"github.com/gofiber/fiber/v3/middleware/adaptor"
)

// newHandler makes the application usable for the tests in main_test.go
func newHandler(notes Notes) http.Handler {
	return adaptor.FiberApp(newApp(notes))
}
