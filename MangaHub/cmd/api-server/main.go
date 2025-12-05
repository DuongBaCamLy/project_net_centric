package main

import (
	"log"
	"net/http"

	"github.com/gin-gonic/gin"

	"mangahub/internal/auth"
	mangaHandler "mangahub/internal/manga"
	userHandler "mangahub/internal/user"
	"mangahub/pkg/database"
)

func main() {
	// 1. Init DB
	db, err := database.InitDB("mangahub.db")
	if err != nil {
		log.Fatalf("failed to init database: %v", err)
	}
	_ = db

	// 2. Router
	r := gin.Default()

	// Test route
	r.GET("/ping", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "mangahub alive"})
	})

	// 3. Auth routes
	auth.RegisterRoutes(r)

	// Manga routes
	mangaHandler.RegisterRoutes(r)

	// User library & progress routes (cần login)
	userHandler.RegisterRoutes(r)

	log.Println("MangaHub API server is running on http://localhost:8080")
	if err := r.Run(":8080"); err != nil {
		log.Fatalf("failed to run server: %v", err)
	}
}
