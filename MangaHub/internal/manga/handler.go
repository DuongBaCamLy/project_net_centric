package manga

import (
	"net/http"

	"mangahub/pkg/database"

	"github.com/gin-gonic/gin"
)

func RegisterRoutes(r *gin.Engine) {
	db := database.GetDB()
	svc := NewMangaService(db)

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
}
