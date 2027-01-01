package main

import (
	"net/http"

	"github.com/zeromicro/go-zero/core/conf"
	"github.com/zeromicro/go-zero/rest"
)

// newHandler answers requests of the tests without a port
func newHandler(notes Notes) http.Handler {
	var config rest.RestConf
	if err := conf.FillDefault(&config); err != nil {
		panic(err)
	}
	server, err := rest.NewServerless(newServer(config, notes))
	if err != nil {
		panic(err)
	}
	return http.HandlerFunc(server.Serve)
}
