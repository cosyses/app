package main

import (
	"bytes"
	"context"
	"log"
	"net/http"
	"os"
	"runtime/debug"

	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
)

// chiVersion reads the version from the program, because Chi has no constant for it
func chiVersion() string {
	if info, ok := debug.ReadBuildInfo(); ok {
		for _, module := range info.Deps {
			if module.Path == "github.com/go-chi/chi/v5" {
				return module.Version
			}
		}
	}
	return "unknown"
}

func internalError(w http.ResponseWriter, err error) {
	log.Print(err)
	http.Error(w, http.StatusText(http.StatusInternalServerError), http.StatusInternalServerError)
}

func newHandler(notes Notes) http.Handler {
	router := chi.NewRouter()
	router.Use(middleware.Logger, middleware.Recoverer)
	// Refuses forms and other changes sent by pages of other sites
	router.Use(http.NewCrossOriginProtection().Handler)

	router.Get("/", func(w http.ResponseWriter, r *http.Request) {
		page, err := newPage(r.Context(), notes, "Chi", chiVersion())
		if err != nil {
			internalError(w, err)
			return
		}
		var content bytes.Buffer
		if err := templates.ExecuteTemplate(&content, "index.html", page); err != nil {
			internalError(w, err)
			return
		}
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		if _, err := content.WriteTo(w); err != nil {
			log.Print(err)
		}
	})

	router.Post("/notes", func(w http.ResponseWriter, r *http.Request) {
		text, valid := noteText(r.PostFormValue("text"))
		if !valid {
			http.Error(w, invalidNote, http.StatusUnprocessableEntity)
			return
		}
		if err := notes.Add(r.Context(), text); err != nil {
			internalError(w, err)
			return
		}
		http.Redirect(w, r, "/", http.StatusSeeOther)
	})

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
