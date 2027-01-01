package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"github.com/danielgtaylor/huma/v2"
	"github.com/danielgtaylor/huma/v2/adapters/humago"
)

type listOutput struct {
	Body []Note
}

type addInput struct {
	Body struct {
		Text string `json:"text" minLength:"1" maxLength:"200" doc:"Text of the note"`
	}
}

func addAPI(mux *http.ServeMux, notes Notes) {
	// The documentation is at /docs, its description in the format OpenAPI at /openapi.json
	api := humago.New(mux, huma.DefaultConfig("Notes", "1.0.0"))

	huma.Get(api, "/api/notes", func(ctx context.Context, _ *struct{}) (*listOutput, error) {
		list, err := notes.List(ctx)
		if err != nil {
			log.Print(err)
			return nil, huma.Error500InternalServerError("The notes are not available.")
		}
		return &listOutput{Body: list}, nil
	})

	huma.Post(api, "/api/notes", func(ctx context.Context, input *addInput) (*struct{}, error) {
		text, valid := noteText(input.Body.Text)
		if !valid {
			return nil, huma.Error422UnprocessableEntity(invalidNote)
		}
		if err := notes.Add(ctx, text); err != nil {
			log.Print(err)
			return nil, huma.Error500InternalServerError("The note was not saved.")
		}
		return nil, nil
	}, func(operation *huma.Operation) {
		operation.DefaultStatus = http.StatusCreated
	})
}

func newHandler(notes Notes) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /{$}", showPage(notes, "Huma", moduleVersion("github.com/danielgtaylor/huma/v2")))
	mux.HandleFunc("POST /notes", addNote(notes))
	addAPI(mux, notes)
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
