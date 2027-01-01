package main

//go:generate go tool goa gen app/design

import (
	"context"
	"log"
	"net/http"
	"os"

	goahttp "goa.design/goa/v3/http"

	"app/gen/http/status/server"
	"app/gen/status"
)

type statusService struct{}

func (statusService) Show(context.Context) (*status.ShowResult, error) {
	return &status.ShowResult{Status: "ok"}, nil
}

func newHandler() http.Handler {
	mux := goahttp.NewMuxer()
	endpoints := status.NewEndpoints(statusService{})
	server.Mount(mux, server.New(endpoints, mux, goahttp.RequestDecoder, goahttp.ResponseEncoder, nil, nil))
	// Refuses forms and other changes sent by pages of other sites
	return http.NewCrossOriginProtection().Handler(mux)
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Fatal(http.ListenAndServe(":"+port, newHandler()))
}
