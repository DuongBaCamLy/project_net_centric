package user

import (
	"database/sql"
)

type UserService struct {
	DB *sql.DB
}

func NewUserService(db *sql.DB) *UserService {
	return &UserService{DB: db}
}

// AddToLibrary: thêm hoặc cập nhật dòng trong user_progress
func (s *UserService) AddToLibrary(userID, mangaID, status string, currentChapter int) error {
	// INSERT OR REPLACE -> nếu đã có thì update
	_, err := s.DB.Exec(`
		INSERT INTO user_progress (user_id, manga_id, current_chapter, status)
		VALUES (?, ?, ?, ?)
		ON CONFLICT(user_id, manga_id) DO UPDATE SET
			current_chapter = excluded.current_chapter,
			status = excluded.status,
			updated_at = CURRENT_TIMESTAMP
	`, userID, mangaID, currentChapter, status)
	return err
}

// UserLibraryItem dùng để trả JSON
type UserLibraryItem struct {
	MangaID        string `json:"manga_id"`
	Title          string `json:"title"`
	Author         string `json:"author"`
	CurrentChapter int    `json:"current_chapter"`
	Status         string `json:"status"`
}

// GetLibrary: join user_progress + manga
func (s *UserService) GetLibrary(userID string) ([]UserLibraryItem, error) {
	rows, err := s.DB.Query(`
		SELECT up.manga_id, m.title, m.author, up.current_chapter, up.status
		FROM user_progress up
		JOIN manga m ON m.id = up.manga_id
		WHERE up.user_id = ?
		ORDER BY m.title
	`, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var result []UserLibraryItem
	for rows.Next() {
		var item UserLibraryItem
		if err := rows.Scan(&item.MangaID, &item.Title, &item.Author, &item.CurrentChapter, &item.Status); err != nil {
			return nil, err
		}
		result = append(result, item)
	}
	return result, nil
}

// UpdateProgress: chỉ cập nhật chapter + status
func (s *UserService) UpdateProgress(userID, mangaID string, currentChapter int, status string) error {
	_, err := s.DB.Exec(`
		UPDATE user_progress
		SET current_chapter = ?, status = ?, updated_at = CURRENT_TIMESTAMP
		WHERE user_id = ? AND manga_id = ?
	`, currentChapter, status, userID, mangaID)
	return err
}
