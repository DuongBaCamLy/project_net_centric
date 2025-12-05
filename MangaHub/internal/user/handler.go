package user

import (
	"net/http"

	"mangahub/internal/auth"
	"mangahub/pkg/database"

	"github.com/gin-gonic/gin"
)

func RegisterRoutes(r *gin.Engine) {
	db := database.GetDB()
	svc := NewUserService(db)

	// Nhóm /users cần đăng nhập
	users := r.Group("/users")
	users.Use(auth.AuthMiddleware())

	// POST /users/library
	users.POST("/library", func(c *gin.Context) {
		var req struct {
			MangaID        string `json:"manga_id"`
			Status         string `json:"status"`
			CurrentChapter int    `json:"current_chapter"`
		}

		if err := c.BindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "invalid request body"})
			return
		}

		userID := c.GetString("user_id")
		if userID == "" {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "user not found in context"})
			return
		}

		if err := svc.AddToLibrary(userID, req.MangaID, req.Status, req.CurrentChapter); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to add to library"})
			return
		}

		c.JSON(http.StatusOK, gin.H{"message": "added to library"})
	})

	// GET /users/library
	users.GET("/library", func(c *gin.Context) {
		userID := c.GetString("user_id")
		if userID == "" {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "user not found in context"})
			return
		}

		list, err := svc.GetLibrary(userID)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to get library"})
			return
		}

		c.JSON(http.StatusOK, gin.H{"library": list})
	})

	// PUT /users/progress
	users.PUT("/progress", func(c *gin.Context) {
		var req struct {
			MangaID        string `json:"manga_id"`
			CurrentChapter int    `json:"current_chapter"`
			Status         string `json:"status"`
		}

		if err := c.BindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "invalid request body"})
			return
		}

		userID := c.GetString("user_id")
		if userID == "" {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "user not found in context"})
			return
		}

		if err := svc.UpdateProgress(userID, req.MangaID, req.CurrentChapter, req.Status); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to update progress"})
			return
		}

		c.JSON(http.StatusOK, gin.H{"message": "progress updated"})
	})
}
