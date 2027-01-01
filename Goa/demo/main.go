package main

//go:generate go tool goa gen app/design

import (
	"context"
	"errors"
	"log"
	"net/http"
	"os"
	"time"

	goahttp "goa.design/goa/v3/http"

	"app/gen/http/notes/server"
	api "app/gen/notes"
)

// notesService has the methods described in design/design.go
type notesService struct {
	notes Notes
}

func (s *notesService) List(ctx context.Context) ([]*api.Note, error) {
	list, err := s.notes.List(ctx)
	if err != nil {
		log.Print(err)
		return nil, errors.New("the notes are not available")
	}
	result := make([]*api.Note, 0, len(list))
	for _, note := range list {
		result = append(result, &api.Note{ID: note.ID, Text: note.Text, Created: note.Created.Format(time.RFC3339)})
	}
	return result, nil
}

func (s *notesService) Add(ctx context.Context, payload *api.AddPayload) error {
	text, valid := noteText(payload.Text)
	if !valid {
		return api.MakeInvalid(errors.New(invalidNote))
	}
	if err := s.notes.Add(ctx, text); err != nil {
		log.Print(err)
		return errors.New("the note was not saved")
	}
	return nil
}

func newHandler(notes Notes) http.Handler {
	mux := goahttp.NewMuxer()
	mux.Handle(http.MethodGet, "/", showPage(notes, "Goa", moduleVersion("goa.design/goa/v3")))
	mux.Handle(http.MethodPost, "/notes", addNote(notes))
	endpoints := api.NewEndpoints(&notesService{notes})
	server.Mount(mux, server.New(endpoints, mux, goahttp.RequestDecoder, goahttp.ResponseEncoder, nil, nil))
	// Refuses forms and other changes sent by pages of other sites
	return http.NewCrossOriginProtection().Handler(mux)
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
