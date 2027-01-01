package main

import (
	"context"
	"io"
	"log"
	"net/http"
	"os"
	"strings"

	"github.com/gofiber/fiber/v2"
	"github.com/gofiber/fiber/v2/middleware/adaptor"
	"github.com/gofiber/fiber/v2/middleware/logger"
	"github.com/gofiber/fiber/v2/middleware/recover"
)

// views renders the embedded templates
type views struct{}

func (views) Load() error {
	return nil
}

func (views) Render(out io.Writer, name string, binding any, _ ...string) error {
	return templates.ExecuteTemplate(out, name, binding)
}

// internalError logs an error, because Fiber sends the text of other errors to the client
func internalError(err error) error {
	log.Print(err)
	return fiber.ErrInternalServerError
}

func newApp(notes Notes) *fiber.App {
	app := fiber.New(fiber.Config{Views: views{}})
	app.Use(logger.New(), recover.New())
	// Refuses forms and other changes sent by pages of other sites
	app.Use(adaptor.HTTPMiddleware(http.NewCrossOriginProtection().Handler))

	app.Get("/", func(c *fiber.Ctx) error {
		page, err := newPage(c.UserContext(), notes, "Fiber", fiber.Version)
		if err != nil {
			return internalError(err)
		}
		return c.Render("index.html", page)
	})

	app.Post("/notes", func(c *fiber.Ctx) error {
		// Values of a request are only valid until it is answered, a kept one has to be copied
		text, valid := noteText(strings.Clone(c.FormValue("text")))
		if !valid {
			return c.Status(fiber.StatusUnprocessableEntity).SendString(invalidNote)
		}
		if err := notes.Add(c.UserContext(), text); err != nil {
			return internalError(err)
		}
		return c.Redirect("/", fiber.StatusSeeOther)
	})

	return app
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
	log.Fatal(newApp(notes).Listen(":" + port))
}
