package main

import (
	"log"
	"net/http"
	"os"

	"github.com/gin-gonic/gin"
)

func newHandler() http.Handler {
	router := gin.Default()
	// The address of a client is taken from the connection, not from headers anybody can send
	if err := router.SetTrustedProxies(nil); err != nil {
		log.Fatal(err)
	}
	router.GET("/", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"gin": gin.Version})
	})
	// Refuses forms and other changes sent by pages of other sites
	return http.NewCrossOriginProtection().Handler(router)
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Fatal(http.ListenAndServe(":"+port, newHandler()))
}
