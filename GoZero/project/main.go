package main

import (
	"net/http"

	"github.com/zeromicro/go-zero/core/conf"
	"github.com/zeromicro/go-zero/rest"
	"github.com/zeromicro/go-zero/rest/httpx"
)

func newServer(config rest.RestConf) *rest.Server {
	server := rest.MustNewServer(config)
	// Refuses forms and other changes sent by pages of other sites
	server.Use(rest.ToMiddleware(http.NewCrossOriginProtection().Handler))
	server.AddRoute(rest.Route{
		Method: http.MethodGet,
		Path:   "/",
		Handler: func(w http.ResponseWriter, r *http.Request) {
			httpx.OkJsonCtx(r.Context(), w, map[string]string{"status": "ok"})
		},
	})
	return server
}

func main() {
	var config rest.RestConf
	conf.MustLoad("etc/app.yaml", &config, conf.UseEnv())
	server := newServer(config)
	defer server.Stop()
	server.Start()
}
