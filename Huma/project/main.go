package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"github.com/danielgtaylor/huma/v2"
	"github.com/danielgtaylor/huma/v2/adapters/humago"
)

type statusOutput struct {
	Body struct {
		Status string `json:"status" example:"ok" doc:"State of the application"`
	}
}

func newHandler() http.Handler {
	mux := http.NewServeMux()
	// The documentation is at /docs, its description in the format OpenAPI at /openapi.json
	api := humago.New(mux, huma.DefaultConfig("App", "1.0.0"))
	huma.Get(api, "/{$}", func(context.Context, *struct{}) (*statusOutput, error) {
		output := &statusOutput{}
		output.Body.Status = "ok"
		return output, nil
	})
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
