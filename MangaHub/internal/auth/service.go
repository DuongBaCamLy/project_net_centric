package auth

import (
	"database/sql"
	"errors"
	"time"

	"mangahub/pkg/models"

	"github.com/google/uuid"
	"golang.org/x/crypto/bcrypt"
)

type AuthService struct {
	DB *sql.DB
}

func NewAuthService(db *sql.DB) *AuthService {
	return &AuthService{DB: db}
}

// Register tạo user mới
func (s *AuthService) Register(username, password string) error {
	// Kiểm tra username đã tồn tại chưa
	var exists string
	err := s.DB.QueryRow("SELECT username FROM users WHERE username = ?", username).Scan(&exists)
	if err == nil {
		return errors.New("username already exists")
	}
	// err == sql.ErrNoRows thì nghĩa là chưa tồn tại -> OK

	// Hash password
	hash, hashErr := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if hashErr != nil {
		return hashErr
	}

	// Insert vào DB
	_, err = s.DB.Exec(
		"INSERT INTO users (id, username, password_hash, created_at) VALUES (?, ?, ?, ?)",
		uuid.New().String(),
		username,
		string(hash),
		time.Now(),
	)

	return err
}

// Login trả về user nếu username/password đúng
func (s *AuthService) Login(username, password string) (*models.User, error) {
	var user models.User

	err := s.DB.QueryRow(
		"SELECT id, username, password_hash, created_at FROM users WHERE username = ?",
		username,
	).Scan(&user.ID, &user.Username, &user.PasswordHash, &user.CreatedAt)

	if err != nil {
		return nil, errors.New("invalid username or password")
	}

	// So sánh password
	if bcrypt.CompareHashAndPassword([]byte(user.PasswordHash), []byte(password)) != nil {
		return nil, errors.New("invalid username or password")
	}

	return &user, nil
}
