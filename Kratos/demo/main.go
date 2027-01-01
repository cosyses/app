package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"github.com/go-kratos/kratos/v3"
	"github.com/go-kratos/kratos/v3/errors"
	khttp "github.com/go-kratos/kratos/v3/transport/http"
)

type addRequest struct {
	Text string `json:"text"`
}

// standard uses a handler of the standard library for a route of Kratos
func standard(handler http.HandlerFunc) khttp.HandlerFunc {
	return func(ctx khttp.Context) error {
		handler(ctx.Response(), ctx.Request())
		return nil
	}
}

func newServer(address string, notes Notes) *khttp.Server {
	server := khttp.NewServer(
		khttp.Address(address),
		// Refuses forms and other changes sent by pages of other sites
		khttp.Filter(http.NewCrossOriginProtection().Handler),
	)

	route := server.Route("/")
	route.GET("/", standard(showPage(notes, "Kratos", kratos.Release)))
	route.POST("/notes", standard(addNote(notes)))

	route.GET("/api/notes", func(ctx khttp.Context) error {
		list, err := notes.List(ctx)
		if err != nil {
			log.Print(err)
			return errors.InternalServer("NOTES_NOT_AVAILABLE", "The notes are not available.")
		}
		return ctx.JSON(http.StatusOK, list)
	})

	route.POST("/api/notes", func(ctx khttp.Context) error {
		var request addRequest
		if err := ctx.Bind(&request); err != nil {
			return err
		}
		text, valid := noteText(request.Text)
		if !valid {
			return errors.BadRequest("INVALID_NOTE", invalidNote)
		}
		if err := notes.Add(ctx, text); err != nil {
			log.Print(err)
			return errors.InternalServer("NOTE_NOT_SAVED", "The note was not saved.")
		}
		ctx.Response().WriteHeader(http.StatusCreated)
		return nil
	})

	return server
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
	app := kratos.New(kratos.Name("notes"), kratos.Server(newServer(":"+port, notes)))
	if err := app.Run(); err != nil {
		log.Fatal(err)
	}
}
