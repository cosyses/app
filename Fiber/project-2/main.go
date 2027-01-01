package main

import (
	"log"
	"net/http"
	"os"

	"github.com/gofiber/fiber/v2"
	"github.com/gofiber/fiber/v2/middleware/adaptor"
	"github.com/gofiber/fiber/v2/middleware/logger"
	"github.com/gofiber/fiber/v2/middleware/recover"
)

func newApp() *fiber.App {
	app := fiber.New()
	app.Use(logger.New(), recover.New())
	// Refuses forms and other changes sent by pages of other sites
	app.Use(adaptor.HTTPMiddleware(http.NewCrossOriginProtection().Handler))
	app.Get("/", func(c *fiber.Ctx) error {
		return c.JSON(fiber.Map{"fiber": fiber.Version})
	})
	return app
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Fatal(newApp().Listen(":" + port))
}
