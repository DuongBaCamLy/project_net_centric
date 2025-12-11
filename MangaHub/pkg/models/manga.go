package models

// Manga tương ứng bảng manga
type Manga struct {
	ID            string `db:"id" json:"id"`
	Title         string `db:"title" json:"title"`
	Author        string `db:"author" json:"author"`
	GenresJSON    string `db:"genres" json:"genres"` // JSON array dạng string
	Status        string `db:"status" json:"status"`
	TotalChapters int    `db:"total_chapters" json:"total_chapters"`
	Description   string `db:"description" json:"description"`
}
