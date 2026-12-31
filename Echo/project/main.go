package main

import (
	"log"
	"net/http"
	"os"

	"github.com/labstack/echo/v5"
	"github.com/labstack/echo/v5/middleware"
)

func newHandler() http.Handler {
	e := echo.New()
	// The address of a client is taken from the connection, not from headers anybody can send
	e.IPExtractor = echo.ExtractIPDirect()
	e.Use(middleware.RequestLogger(), middleware.Recover())
	e.GET("/", func(c *echo.Context) error {
		return c.JSON(http.StatusOK, map[string]string{"echo": echo.Version})
	})
	// Refuses forms and other changes sent by pages of other sites
	return http.NewCrossOriginProtection().Handler(e)
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Fatal(http.ListenAndServe(":"+port, newHandler()))
}
