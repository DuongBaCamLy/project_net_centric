package models

// Manga tương ứng bảng manga
type Manga struct {
	ID            string `db:"id"`
	Title         string `db:"title"`
	Author        string `db:"author"`
	GenresJSON    string `db:"genres"` // JSON array dạng string
	Status        string `db:"status"`
	TotalChapters int    `db:"total_chapters"`
	Description   string `db:"description"`
}
