package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"github.com/labstack/echo/v5"
	"github.com/labstack/echo/v5/middleware"
)

func newHandler(notes Notes) http.Handler {
	e := echo.New()
	// The address of a client is taken from the connection, not from headers anybody can send
	e.IPExtractor = echo.ExtractIPDirect()
	e.Renderer = &echo.TemplateRenderer{Template: templates}
	e.Use(middleware.RequestLogger(), middleware.Recover())

	e.GET("/", func(c *echo.Context) error {
		page, err := newPage(c.Request().Context(), notes, "Echo", echo.Version)
		if err != nil {
			return err
		}
		return c.Render(http.StatusOK, "index.html", page)
	})

	e.POST("/notes", func(c *echo.Context) error {
		text, valid := noteText(c.FormValue("text"))
		if !valid {
			return c.String(http.StatusUnprocessableEntity, invalidNote)
		}
		if err := notes.Add(c.Request().Context(), text); err != nil {
			return err
		}
		return c.Redirect(http.StatusSeeOther, "/")
	})

	// Refuses forms and other changes sent by pages of other sites
	return http.NewCrossOriginProtection().Handler(e)
}

func main() {
	notes, err := openNotes(context.Background(), os.Getenv("DATABASE_URL"))
	if err != nil {
		log.Fatal(err)
	}
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Fatal(http.ListenAndServe(":"+port, newHandler(notes)))
}
