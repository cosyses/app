package main

import (
	"bytes"
	"log"
	"net/http"
	"runtime/debug"
)

// moduleVersion reads the version of a module from the program
func moduleVersion(path string) string {
	if info, ok := debug.ReadBuildInfo(); ok {
		for _, module := range info.Deps {
			if module.Path == path {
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

// showPage answers with the page and the latest notes
func showPage(notes Notes, framework string, version string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		page, err := newPage(r.Context(), notes, framework, version)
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
	}
}

// addNote adds the note of the form and returns to the page
func addNote(notes Notes) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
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
	}
}
