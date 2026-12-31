package main

import (
	"context"
	"embed"
	"html/template"
	"runtime"
	"strings"
	"unicode/utf8"
)

//go:embed templates
var templateFiles embed.FS

var templates = template.Must(template.ParseFS(templateFiles, "templates/*.html"))

// Page has the values of templates/index.html
type Page struct {
	Framework string
	Version   string
	Go        string
	Database  string
	Notes     []Note
}

func newPage(ctx context.Context, notes Notes, framework string, version string) (Page, error) {
	list, err := notes.List(ctx)
	return Page{
		Framework: framework,
		Version:   strings.TrimPrefix(version, "v"),
		Go:        strings.TrimPrefix(runtime.Version(), "go"),
		Database:  notes.Name(),
		Notes:     list,
	}, err
}

const invalidNote = "A note has 1 to 200 characters."

// noteText returns the text of a note without surrounding spaces and whether it is valid
func noteText(value string) (string, bool) {
	text := strings.TrimSpace(value)
	return text, text != "" && utf8.RuneCountInString(text) <= 200
}
