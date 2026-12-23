package main

import (
	"context"
	"embed"
	"html/template"
	"log"
	"net/http"
	"os"
	"runtime"
	"strings"
	"unicode/utf8"

	"github.com/gin-gonic/gin"
)

//go:embed templates
var templates embed.FS

func newHandler(notes Notes) http.Handler {
	router := gin.Default()
	// The address of a client is taken from the connection, not from headers anybody can send
	if err := router.SetTrustedProxies(nil); err != nil {
		log.Fatal(err)
	}
	router.SetHTMLTemplate(template.Must(template.ParseFS(templates, "templates/*.html")))

	router.GET("/", func(c *gin.Context) {
		list, err := notes.List(c.Request.Context())
		if err != nil {
			c.AbortWithError(http.StatusInternalServerError, err)
			return
		}
		c.HTML(http.StatusOK, "index.html", gin.H{
			"gin":      strings.TrimPrefix(gin.Version, "v"),
			"go":       strings.TrimPrefix(runtime.Version(), "go"),
			"database": notes.Name(),
			"notes":    list,
		})
	})

	router.POST("/notes", func(c *gin.Context) {
		text := strings.TrimSpace(c.PostForm("text"))
		if text == "" || utf8.RuneCountInString(text) > 200 {
			c.String(http.StatusUnprocessableEntity, "A note has 1 to 200 characters.")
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
