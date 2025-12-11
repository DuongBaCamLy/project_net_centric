package models

import "time"

type UserLibrary struct {
    ID        int64     `json:"id"`
    UserID    int64     `json:"user_id"`
    MangaID   int64     `json:"manga_id"`
    CreatedAt time.Time `json:"created_at"`
}
