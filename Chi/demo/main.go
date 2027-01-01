package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
)

func newHandler(notes Notes) http.Handler {
	router := chi.NewRouter()
	router.Use(middleware.Logger, middleware.Recoverer)
	// Refuses forms and other changes sent by pages of other sites
	router.Use(http.NewCrossOriginProtection().Handler)

	router.Get("/", showPage(notes, "Chi", moduleVersion("github.com/go-chi/chi/v5")))
	router.Post("/notes", addNote(notes))

	return router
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
