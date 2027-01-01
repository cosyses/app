package main

import (
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"time"

	"github.com/zeromicro/go-zero/core/conf"
	"github.com/zeromicro/go-zero/rest"
)

// newHandler passes the requests of the tests on to a server at a free port, go-zero 1.7 can not answer them without one
func newHandler(notes Notes) http.Handler {
	var config rest.RestConf
	if err := conf.FillDefault(&config); err != nil {
		panic(err)
	}
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		panic(err)
	}
	address := listener.Addr().(*net.TCPAddr)
	if err := listener.Close(); err != nil {
		panic(err)
	}
	config.Host = "127.0.0.1"
	config.Port = address.Port
	go newServer(config, notes).Start()
	for range 100 {
		connection, err := net.Dial("tcp", address.String())
		if err == nil {
			_ = connection.Close()
			return httputil.NewSingleHostReverseProxy(&url.URL{Scheme: "http", Host: address.String()})
		}
		time.Sleep(50 * time.Millisecond)
	}
	panic("the server did not start")
}
