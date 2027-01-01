package main

import (
	"log"
	"net/http"
	"os"

	"github.com/go-kratos/kratos/v2"
	khttp "github.com/go-kratos/kratos/v2/transport/http"
)

func newServer(address string) *khttp.Server {
	server := khttp.NewServer(
		khttp.Address(address),
		// Refuses forms and other changes sent by pages of other sites
		khttp.Filter(http.NewCrossOriginProtection().Handler),
	)
	server.Route("/").GET("/", func(ctx khttp.Context) error {
		return ctx.JSON(http.StatusOK, map[string]string{"status": "ok"})
	})
	return server
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	app := kratos.New(kratos.Name("app"), kratos.Server(newServer(":"+port)))
	if err := app.Run(); err != nil {
		log.Fatal(err)
	}
}
