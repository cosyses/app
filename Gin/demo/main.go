package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"github.com/gin-gonic/gin"
)

func newHandler(notes Notes) http.Handler {
	router := gin.Default()
	// The address of a client is taken from the connection, not from headers anybody can send
	if err := router.SetTrustedProxies(nil); err != nil {
		log.Fatal(err)
	}
	router.SetHTMLTemplate(templates)

	router.GET("/", func(c *gin.Context) {
		page, err := newPage(c.Request.Context(), notes, "Gin", gin.Version)
		if err != nil {
			c.AbortWithError(http.StatusInternalServerError, err)
			return
		}
		c.HTML(http.StatusOK, "index.html", page)
	})

	router.POST("/notes", func(c *gin.Context) {
		text, valid := noteText(c.PostForm("text"))
		if !valid {
			c.String(http.StatusUnprocessableEntity, invalidNote)
			return
		}
		if err := notes.Add(c.Request.Context(), text); err != nil {
			c.AbortWithError(http.StatusInternalServerError, err)
			return
		}
		c.Redirect(http.StatusSeeOther, "/")
	})

	// Refuses forms and other changes sent by pages of other sites
	return http.NewCrossOriginProtection().Handler(router)
}

func main() {
	notes, err := openNotes(context.Background(), os.Getenv("DATABASE_URL"))
	if err != nil {
		log.Fatal(err)
	}
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Fatal(http.ListenAndServe(":"+port, newHandler(notes)))
}
