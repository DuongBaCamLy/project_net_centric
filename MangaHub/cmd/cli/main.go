package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	pb "mangahub/mangahub/proto"
	"net"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"

	"github.com/gorilla/websocket"
	"google.golang.org/grpc"
)

// ⚠ Nếu API server của em đang chạy ở port 8081 thì sửa lại dòng này
const apiBaseURL = "http://localhost:8080"

// Cấu trúc dùng trong CLI
type App struct {
	httpClient *http.Client
	token      string // JWT token sau khi login
	userID     string // ID thật trong DB, dùng cho gRPC
	grpcConn   *grpc.ClientConn
	grpcClient pb.MangaServiceClient
}

type loginRequest struct {
	Username string `json:"username"`
	Password string `json:"password"`
}

type loginResponse struct {
	Token string `json:"token"`
	User  struct {
		ID string `json:"id"`
	} `json:"user"`
}

type Manga struct {
	ID            string `json:"id"`
	Title         string `json:"title"`
	Author        string `json:"author"`
	Status        string `json:"status"`
	TotalChapters int    `json:"total_chapters"`
}

func main() {
	app := &App{
		httpClient: &http.Client{
			Timeout: 5 * time.Second,
		},
	}

	// Kết nối gRPC server
	conn, err := grpc.Dial("localhost:50051", grpc.WithInsecure())
	if err != nil {
		fmt.Println("❌ Không kết nối được gRPC server:", err)
		// Không return cũng được, nhưng tốt nhất là return
		return
	}
	app.grpcConn = conn
	app.grpcClient = pb.NewMangaServiceClient(conn)

	reader := bufio.NewReader(os.Stdin)

	for {
		fmt.Println("============== MangaHub CLI ==============")
		fmt.Println("1. Login")
		fmt.Println("2. List manga")
		fmt.Println("3. Search manga")
		fmt.Println("4. Update progress (gRPC)")
		fmt.Println("5. Sync progress (TCP)")
		fmt.Println("6. Listen for notifications (UDP)")
		fmt.Println("7. Chat (WebSocket)")
		fmt.Println("0. Exit")
		fmt.Print("Chọn chức năng: ")

		line, _ := reader.ReadString('\n')
		line = strings.TrimSpace(line)

		switch line {
		case "1":
			app.handleLogin(reader)
		case "2":
			app.handleListManga()
		case "3":
			app.handleSearchManga(reader)
		case "4":
			app.handleUpdateProgress(reader)
		case "5":
			app.handleTCPSync(reader)
		case "6":
			app.handleUDPListen()
		case "7":
			app.handleWebSocketChat(reader)
		case "0":
			fmt.Println("Bye bye!")
			return
		default:
			fmt.Println("❌ Lựa chọn không hợp lệ")
		}

		fmt.Println()
	}
}

// ================== LOGIN ==================

func (a *App) handleLogin(reader *bufio.Reader) {
	fmt.Print("Username: ")
	user, _ := reader.ReadString('\n')
	user = strings.TrimSpace(user)

	fmt.Print("Password: ")
	pass, _ := reader.ReadString('\n')
	pass = strings.TrimSpace(pass)

	reqBody := loginRequest{
		Username: user,
		Password: pass,
	}

	data, err := json.Marshal(reqBody)
	if err != nil {
		fmt.Println("❌ Lỗi marshal JSON:", err)
		return
	}

	url := apiBaseURL + "/auth/login"
	req, err := http.NewRequest(http.MethodPost, url, bytes.NewReader(data))
	if err != nil {
		fmt.Println("❌ Lỗi tạo request:", err)
		return
	}
	req.Header.Set("Content-Type", "application/json")

	resp, err := a.httpClient.Do(req)
	if err != nil {
		fmt.Println("❌ Lỗi gọi API:", err)
		return
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		fmt.Println("❌ Login failed, status:", resp.Status)
		return
	}

	var lr loginResponse
	if err := json.NewDecoder(resp.Body).Decode(&lr); err != nil {
		fmt.Println("❌ Lỗi decode JSON:", err)
		return
	}

	if lr.Token == "" {
		fmt.Println("❌ Login response không có token")
		return
	}

	a.token = lr.Token
	a.userID = lr.User.ID

	if a.userID == "" {
		fmt.Println("⚠️ Login OK nhưng không lấy được user_id từ response.")
	} else {
		fmt.Println("✅ Login thành công, đã lưu JWT token & userID:", a.userID)
	}
}

// ================== LIST MANGA ==================

func (a *App) handleListManga() {
	url := apiBaseURL + "/manga"

	req, err := http.NewRequest(http.MethodGet, url, nil)
	if err != nil {
		fmt.Println("❌ Lỗi tạo request:", err)
		return
	}

	if a.token != "" {
		req.Header.Set("Authorization", "Bearer "+a.token)
	}

	resp, err := a.httpClient.Do(req)
	if err != nil {
		fmt.Println("❌ Lỗi gọi API:", err)
		return
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		fmt.Println("❌ Lỗi lấy danh sách manga, status:", resp.Status)
		return
	}

	// API trả dạng: { "manga": [...] }
	var respBody struct {
		Manga []Manga `json:"manga"`
	}

	if err := json.NewDecoder(resp.Body).Decode(&respBody); err != nil {
		fmt.Println("❌ Lỗi decode JSON:", err)
		return
	}

	list := respBody.Manga

	if len(list) == 0 {
		fmt.Println("📭 Không có manga nào.")
		return
	}

	fmt.Println("===== DANH SÁCH MANGA =====")
	for i, m := range list {
		fmt.Printf("%2d. [%s] %s (Author: %s, Status: %s, Chapters: %d)\n",
			i+1, m.ID, m.Title, m.Author, m.Status, m.TotalChapters)
	}
}

// ================== SEARCH MANGA ==================

func (a *App) handleSearchManga(reader *bufio.Reader) {
	fmt.Print("Nhập từ khóa tìm kiếm: ")
	q, _ := reader.ReadString('\n')
	q = strings.TrimSpace(q)

	if q == "" {
		fmt.Println("❌ Từ khóa rỗng.")
		return
	}

	url := apiBaseURL + "/manga?q=" + urlQueryEscape(q)

	req, err := http.NewRequest(http.MethodGet, url, nil)
	if err != nil {
		fmt.Println("❌ Lỗi tạo request:", err)
		return
	}

	if a.token != "" {
		req.Header.Set("Authorization", "Bearer "+a.token)
	}

	resp, err := a.httpClient.Do(req)
	if err != nil {
		fmt.Println("❌ Lỗi gọi API:", err)
		return
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		fmt.Println("❌ Lỗi search manga, status:", resp.Status)
		return
	}

	// API trả dạng: { "manga": [...] }
	var respBody struct {
		Manga []Manga `json:"manga"`
	}

	if err := json.NewDecoder(resp.Body).Decode(&respBody); err != nil {
		fmt.Println("❌ Lỗi decode JSON:", err)
		return
	}

	list := respBody.Manga

	if len(list) == 0 {
		fmt.Println("📭 Không tìm thấy manga nào.")
		return
	}

	fmt.Println("===== KẾT QUẢ TÌM KIẾM =====")
	for i, m := range list {
		fmt.Printf("%2d. [%s] %s (Author: %s, Status: %s, Chapters: %d)\n",
			i+1, m.ID, m.Title, m.Author, m.Status, m.TotalChapters)
	}
}
func (a *App) handleUpdateProgress(reader *bufio.Reader) {
	if a.userID == "" {
		fmt.Println("❌ Bạn phải login trước.")
		return
	}

	fmt.Print("Nhập manga ID: ")
	mangaID, _ := reader.ReadString('\n')
	mangaID = strings.TrimSpace(mangaID)

	chapter := readInt(reader, "Nhập chapter hiện tại: ")

	fmt.Print("Nhập status (reading/completed/on_hold): ")
	status, _ := reader.ReadString('\n')
	status = strings.TrimSpace(status)

	req := &pb.UpdateProgressRequest{
		UserId:         a.userID,
		MangaId:        mangaID,
		CurrentChapter: int32(chapter),
		Status:         status,
	}

	resp, err := a.grpcClient.UpdateProgress(context.Background(), req)
	if err != nil {
		fmt.Println("❌ Lỗi gọi RPC:", err)
		return
	}

	if resp.Success {
		fmt.Println("✅ Update progress thành công qua gRPC!")
	} else {
		fmt.Println("❌ Update progress thất bại.")
	}
}
func (a *App) handleTCPSync(reader *bufio.Reader) {
	if a.userID == "" {
		fmt.Println("❌ Bạn phải login trước.")
		return
	}

	fmt.Print("Nhập manga ID: ")
	mangaID, _ := reader.ReadString('\n')
	mangaID = strings.TrimSpace(mangaID)

	chapter := readInt(reader, "Nhập chapter cần sync: ")

	// kết nối TCP
	conn, err := net.Dial("tcp", "localhost:9090")
	if err != nil {
		fmt.Println("❌ Không kết nối được TCP server:", err)
		return
	}
	defer conn.Close()

	// JSON gửi đi
	msg := fmt.Sprintf(
		`{"user_id":"%s","manga_id":"%s","current_chapter":%d}`,
		a.userID, mangaID, chapter,
	)

	_, err = conn.Write([]byte(msg + "\n"))
	if err != nil {
		fmt.Println("❌ Lỗi gửi TCP:", err)
		return
	}

	// Đọc phản hồi từ TCP server
	buf := make([]byte, 1024)
	n, _ := conn.Read(buf)

	fmt.Println("📩 Phản hồi từ TCP server:", string(buf[:n]))
}
func (a *App) handleUDPListen() {
	fmt.Println("🔔 Đang chờ thông báo từ UDP server... (nhấn Ctrl+C để dừng)")

	// CLI mở UDP port bất kỳ (0 = OS tự chọn)
	addr := net.UDPAddr{
		IP:   net.IPv4(0, 0, 0, 0),
		Port: 0,
	}

	conn, err := net.ListenUDP("udp", &addr)
	if err != nil {
		fmt.Println("❌ Không mở được UDP port:", err)
		return
	}

	// Lấy port thực tế mà OS đã chọn
	localAddr := conn.LocalAddr().(*net.UDPAddr)
	fmt.Println("📡 CLI đang lắng nghe UDP trên port:", localAddr.Port)

	// Gửi đăng ký lên UDP server
	serverAddr := net.UDPAddr{
		IP:   net.ParseIP("127.0.0.1"),
		Port: 7070,
	}

	_, err = conn.WriteToUDP([]byte("register"), &serverAddr)
	if err != nil {
		fmt.Println("❌ Lỗi gửi lệnh register:", err)
		return
	}

	// Lắng nghe tin nhắn UDP liên tục
	buf := make([]byte, 2048)
	for {
		n, _, err := conn.ReadFromUDP(buf)
		if err != nil {
			fmt.Println("❌ Lỗi đọc UDP:", err)
			return
		}

		msg := string(buf[:n])
		fmt.Println("🔔 THÔNG BÁO:", msg)
	}
}
func (a *App) handleWebSocketChat(reader *bufio.Reader) {
	fmt.Println("💬 Connecting to WebSocket chat server...")

	// Kết nối tới WS server
	c, _, err := websocket.DefaultDialer.Dial("ws://localhost:8082/ws", nil)
	if err != nil {
		fmt.Println("❌ Không kết nối được WebSocket:", err)
		return
	}
	defer c.Close()

	fmt.Println("✅ Đã kết nối! Gõ tin nhắn và nhấn Enter để gửi.")
	fmt.Println("Nhấn Ctrl+C để thoát chat.")

	// Goroutine nhận tin nhắn từ server
	go func() {
		for {
			_, message, err := c.ReadMessage()
			if err != nil {
				fmt.Println("❌ Lỗi đọc message:", err)
				return
			}
			fmt.Println("👥 Tin nhắn:", string(message))
		}
	}()

	// Vòng lặp gửi tin nhắn
	for {
		text, _ := reader.ReadString('\n')
		text = strings.TrimSpace(text)

		if text == "" {
			continue
		}

		err := c.WriteMessage(websocket.TextMessage, []byte(text))
		if err != nil {
			fmt.Println("❌ Lỗi gửi message:", err)
			return
		}
	}
}

// Helper nhỏ để escape query (tránh phải import net/url dài dòng)
func urlQueryEscape(s string) string {
	// đơn giản: replace space bằng +, còn lại em không cần quá chuẩn cho lab
	s = strings.TrimSpace(s)
	s = strings.ReplaceAll(s, " ", "+")
	return s
}

// (option) nếu sau này em muốn nhập số an toàn
func readInt(reader *bufio.Reader, prompt string) int {
	for {
		fmt.Print(prompt)
		line, _ := reader.ReadString('\n')
		line = strings.TrimSpace(line)
		n, err := strconv.Atoi(line)
		if err != nil {
			fmt.Println("❌ Vui lòng nhập số.")
			continue
		}
		return n
	}
}
