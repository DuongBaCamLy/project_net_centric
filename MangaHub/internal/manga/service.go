package manga

import (
	"database/sql"
	"fmt"
	"strings"

	"mangahub/pkg/models"
)

type MangaService struct {
	DB *sql.DB
}

func NewMangaService(db *sql.DB) *MangaService {
	return &MangaService{DB: db}
}

// ListManga: lấy danh sách manga, có optional search theo title
func (s *MangaService) ListManga(query string) ([]models.Manga, error) {
	sqlStr := `SELECT id, title, author, genres, status, total_chapters, description FROM manga`
	var args []interface{}

	if query != "" {
		sqlStr += " WHERE LOWER(title) LIKE ?"
		args = append(args, "%"+strings.ToLower(query)+"%")
	}

	sqlStr += " ORDER BY title LIMIT 50"

	rows, err := s.DB.Query(sqlStr, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var list []models.Manga
	for rows.Next() {
		var m models.Manga
		if err := rows.Scan(&m.ID, &m.Title, &m.Author, &m.GenresJSON, &m.Status, &m.TotalChapters, &m.Description); err != nil {
			return nil, err
		}
		list = append(list, m)
	}
	return list, nil
}

// GetMangaByID: lấy chi tiết 1 manga
func (s *MangaService) GetMangaByID(id string) (*models.Manga, error) {
	var m models.Manga
	err := s.DB.QueryRow(
		`SELECT id, title, author, genres, status, total_chapters, description
		 FROM manga WHERE id = ?`,
		id,
	).Scan(&m.ID, &m.Title, &m.Author, &m.GenresJSON, &m.Status, &m.TotalChapters, &m.Description)

	if err != nil {
		if err == sql.ErrNoRows {
			return nil, fmt.Errorf("manga not found")
		}
		return nil, err
	}
	return &m, nil
}
