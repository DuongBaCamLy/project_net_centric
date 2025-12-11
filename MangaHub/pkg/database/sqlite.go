package database

import (
	"database/sql"
	"log"
	"sync"
	"mangahub/pkg/models"

	_ "github.com/mattn/go-sqlite3"
)

var (
	db   *sql.DB
	once sync.Once
)

// InitDB mở kết nối tới SQLite và tạo bảng nếu chưa có.
// dbPath: tên file db, ví dụ "mangahub.db"
func InitDB(dbPath string) (*sql.DB, error) {
	var err error

	once.Do(func() {
		log.Printf("Opening SQLite database at %s\n", dbPath)

		db, err = sql.Open("sqlite3", dbPath)
		if err != nil {
			return
		}

		if err = db.Ping(); err != nil {
			return
		}

		// Tạo bảng nếu chưa có
		if err = createTables(db); err != nil {
			return
		}

		// Seed manga data (chèn manga mẫu lần đầu)
		if err = seedManga(db); err != nil {
			return
		}

		log.Println("SQLite database initialized successfully")
	})

	return db, err
}

// GetDB trả về *sql.DB đã được init
func GetDB() *sql.DB {
	if db == nil {
		log.Println("WARNING: GetDB() called before InitDB()")
	}
	return db
}

// createTables tạo 4 bảng: users, manga, user_progress, user_library
func createTables(db *sql.DB) error {
	createUsersTable := `
	CREATE TABLE IF NOT EXISTS users (
		id TEXT PRIMARY KEY,
		username TEXT UNIQUE,
		password_hash TEXT,
		created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
	);
	`

	createMangaTable := `
	CREATE TABLE IF NOT EXISTS manga (
		id TEXT PRIMARY KEY,
		title TEXT,
		author TEXT,
		genres TEXT,          -- JSON array dạng text
		status TEXT,
		total_chapters INTEGER,
		description TEXT
	);
	`

	createUserProgressTable := `
	CREATE TABLE IF NOT EXISTS user_progress (
		user_id TEXT,
		manga_id TEXT,
		current_chapter INTEGER,
		status TEXT,
		updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
		PRIMARY KEY (user_id, manga_id),
		FOREIGN KEY (user_id) REFERENCES users(id),
		FOREIGN KEY (manga_id) REFERENCES manga(id)
	);
	`

	// BẢNG MỚI: lưu manga mà user đã theo dõi (follow)
	createUserLibraryTable := `
	CREATE TABLE IF NOT EXISTS user_library (
		user_id TEXT,
		manga_id TEXT,
		created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
		PRIMARY KEY (user_id, manga_id),
		FOREIGN KEY (user_id) REFERENCES users(id),
		FOREIGN KEY (manga_id) REFERENCES manga(id)
	);
	`

	stmts := []string{
		createUsersTable,
		createMangaTable,
		createUserProgressTable,
		createUserLibraryTable,
	}

	for _, stmt := range stmts {
		if _, err := db.Exec(stmt); err != nil {
			return err
		}
	}

	return nil
}

func seedManga(db *sql.DB) error {
	var count int
	err := db.QueryRow(`SELECT COUNT(*) FROM manga`).Scan(&count)
	if err != nil {
		return err
	}
	if count > 0 {
		// Đã có manga rồi -> không insert nữa
		return nil
	}

	sample := []struct {
		id            string
		title         string
		author        string
		genresJSON    string
		status        string
		totalChapters int
		description   string
	}{
		{
			id:            "one-piece",
			title:         "One Piece",
			author:        "Oda Eiichiro",
			genresJSON:    `["Action","Adventure","Shounen"]`,
			status:        "ongoing",
			totalChapters: 1100,
			description:   "A young pirate sets sail to become the Pirate King.",
		},
		{
			id:            "naruto",
			title:         "Naruto",
			author:        "Kishimoto Masashi",
			genresJSON:    `["Action","Adventure","Shounen"]`,
			status:        "completed",
			totalChapters: 700,
			description:   "A ninja boy dreams of becoming Hokage.",
		},
		{
			id:            "death-note",
			title:         "Death Note",
			author:        "Ohba Tsugumi",
			genresJSON:    `["Mystery","Psychological","Shounen"]`,
			status:        "completed",
			totalChapters: 108,
			description:   "A notebook that can kill anyone whose name is written in it.",
		},
	}

	for _, m := range sample {
		_, err := db.Exec(
			`INSERT INTO manga (id, title, author, genres, status, total_chapters, description)
			 VALUES (?, ?, ?, ?, ?, ?, ?)`,
			m.id,
			m.title,
			m.author,
			m.genresJSON,
			m.status,
			m.totalChapters,
			m.description,
		)
		if err != nil {
			return err
		}
	}

	return nil	
}

func AddToLibrary(userID, mangaID string) error {
    _, err := db.Exec(`
        INSERT OR IGNORE INTO user_library (user_id, manga_id)
        VALUES (?, ?)
    `, userID, mangaID)
    return err
}

// Lấy danh sách manga mà user đã follow
func GetUserLibraryMangas(userID string) ([]models.Manga, error) {
    rows, err := db.Query(`
        SELECT m.id, m.title, m.author, m.genres, m.status, m.total_chapters, m.description
        FROM user_library ul
        JOIN manga m ON ul.manga_id = m.id
        WHERE ul.user_id = ?
        ORDER BY ul.created_at DESC
    `, userID)
    if err != nil {
        return nil, err
    }
    defer rows.Close()

    var result []models.Manga
    for rows.Next() {
        var m models.Manga
        // 👇 nhớ scan đúng thứ tự field trong struct Manga của bạn
        if err := rows.Scan(
            &m.ID,
            &m.Title,
            &m.Author,
            &m.GenresJSON,
            &m.Status,
            &m.TotalChapters,
            &m.Description,
        ); err != nil {
            return nil, err
        }
        result = append(result, m)
    }

    if err := rows.Err(); err != nil {
        return nil, err
    }

    return result, nil
}
