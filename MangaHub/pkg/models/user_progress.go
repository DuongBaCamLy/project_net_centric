package models

import "time"

// UserProgress tương ứng bảng user_progress
type UserProgress struct {
	UserID         string    `db:"user_id"`
	MangaID        string    `db:"manga_id"`
	CurrentChapter int       `db:"current_chapter"`
	Status         string    `db:"status"`
	UpdatedAt      time.Time `db:"updated_at"`
}
