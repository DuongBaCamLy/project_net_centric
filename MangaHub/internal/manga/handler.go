package manga

import (
	"net/http"
	"fmt"

	"mangahub/internal/auth"
	"mangahub/pkg/database"

	"github.com/gin-gonic/gin"
)

func RegisterRoutes(r *gin.Engine) {
	db := database.GetDB()
	svc := NewMangaService(db)

	// --------- PUBLIC ROUTES (không cần login) ----------

	// GET /manga?q=one
	r.GET("/manga", func(c *gin.Context) {
		q := c.Query("q")
		list, err := svc.ListManga(q)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch manga"})
			return
		}
		c.JSON(http.StatusOK, gin.H{"manga": list})
	})

	// GET /manga/:id
	r.GET("/manga/:id", func(c *gin.Context) {
		id := c.Param("id")
		m, err := svc.GetMangaByID(id)
		if err != nil {
			c.JSON(http.StatusNotFound, gin.H{"error": "manga not found"})
			return
		}
		c.JSON(http.StatusOK, m)
	})

	// --------- PROTECTED ROUTES (yêu cầu JWT) ----------

	authMW := auth.AuthMiddleware() // 👈 dùng middleware của bạn

	// GET /library  -> trả về danh sách manga mà user đã follow
	r.GET("/library", authMW, func(c *gin.Context) {
		// Lấy userID từ context – phải trùng key "user_id" trong middleware
		uidVal, ok := c.Get("user_id")
		if !ok {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
			return
		}

		userID, ok := uidVal.(string)
		if !ok {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "invalid user id"})
			return
		}

		mangas, err := svc.GetUserLibrary(userID)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to fetch library"})
			return
		}

		c.JSON(http.StatusOK, gin.H{
			"items": mangas,
		})
	})

	// POST /library/follow  -> body: { "manga_id": "..." } hoặc { "manga_id": 1 }
	r.POST("/library/follow", authMW, func(c *gin.Context) {
		uidVal, ok := c.Get("user_id")
		if !ok {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
			return
		}
		userID, ok := uidVal.(string)
		if !ok {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "invalid user id"})
			return
		}

		// Đọc body dạng map để chấp nhận cả string và number
		var raw map[string]interface{}
		if err := c.ShouldBindJSON(&raw); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			return
		}

		val, ok := raw["manga_id"]
		if !ok {
			c.JSON(http.StatusBadRequest, gin.H{"error": "manga_id is required"})
			return
		}

		// ép sang string, bất kể là số hay chuỗi
		mangaID := ""
		switch v := val.(type) {
		case string:
			mangaID = v
		default:
			mangaID = fmt.Sprint(v)
		}

		if mangaID == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "manga_id is empty"})
			return
		}

		if err := svc.FollowManga(userID, mangaID); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to follow manga"})
			return
		}

		c.JSON(http.StatusOK, gin.H{"status": "ok"})
	})
}
