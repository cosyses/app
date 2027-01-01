package main

import (
	"context"
	"errors"
	"log"
	"net/http"
	"os"

	"github.com/zeromicro/go-zero/core/conf"
	"github.com/zeromicro/go-zero/rest"
	"github.com/zeromicro/go-zero/rest/httpx"
)

type addRequest struct {
	Text string `json:"text"`
}

func listNotes(notes Notes) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		list, err := notes.List(r.Context())
		if err != nil {
			internalError(w, err)
			return
		}
		httpx.OkJsonCtx(r.Context(), w, list)
	}
}

func addNoteWithAPI(notes Notes) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		var request addRequest
		if err := httpx.ParseJsonBody(r, &request); err != nil {
			httpx.ErrorCtx(r.Context(), w, err)
			return
		}
		text, valid := noteText(request.Text)
		if !valid {
			httpx.ErrorCtx(r.Context(), w, errors.New(invalidNote))
			return
		}
		if err := notes.Add(r.Context(), text); err != nil {
			internalError(w, err)
			return
		}
		w.WriteHeader(http.StatusCreated)
	}
}

func newServer(config rest.RestConf, notes Notes) *rest.Server {
	server := rest.MustNewServer(config)
	// Refuses forms and other changes sent by pages of other sites
	server.Use(rest.ToMiddleware(http.NewCrossOriginProtection().Handler))
	server.AddRoutes([]rest.Route{
		{Method: http.MethodGet, Path: "/", Handler: showPage(notes, "go-zero", moduleVersion("github.com/zeromicro/go-zero"))},
		{Method: http.MethodPost, Path: "/notes", Handler: addNote(notes)},
		{Method: http.MethodGet, Path: "/api/notes", Handler: listNotes(notes)},
		{Method: http.MethodPost, Path: "/api/notes", Handler: addNoteWithAPI(notes)},
	})
	return server
}

func main() {
	var config rest.RestConf
	conf.MustLoad("etc/app.yaml", &config, conf.UseEnv())
	notes, err := openNotes(context.Background(), os.Getenv("DATABASE_URL"))
	if err != nil {
		log.Fatal(err)
	}
	server := newServer(config, notes)
	defer server.Stop()
	server.Start()
}
