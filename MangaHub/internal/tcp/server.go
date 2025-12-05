package tcp

import (
	"bufio"
	"encoding/json"
	"log"
	"net"
	"sync"
)

type ProgressUpdate struct {
	UserID         string `json:"user_id"`
	MangaID        string `json:"manga_id"`
	CurrentChapter int    `json:"current_chapter"`
}

var (
	clients   = make(map[net.Conn]bool)
	clientsMu sync.Mutex
)

func broadcast(msg []byte) {
	clientsMu.Lock()
	defer clientsMu.Unlock()

	for conn := range clients {
		_, err := conn.Write(msg)
		if err != nil {
			conn.Close()
			delete(clients, conn)
		}
	}
}

func StartTCPServer(port string) {
	listener, err := net.Listen("tcp", ":"+port)
	if err != nil {
		log.Fatalf("Failed to start TCP server: %v", err)
	}

	log.Println("TCP Progress Sync Server running on port", port)

	for {
		conn, err := listener.Accept()
		if err != nil {
			continue
		}

		clientsMu.Lock()
		clients[conn] = true
		clientsMu.Unlock()

		go handleConnection(conn)
	}
}

func handleConnection(conn net.Conn) {
	defer func() {
		clientsMu.Lock()
		delete(clients, conn)
		clientsMu.Unlock()
		conn.Close()
	}()

	reader := bufio.NewReader(conn)

	for {
		line, err := reader.ReadBytes('\n')
		if err != nil {
			return
		}

		var update ProgressUpdate
		if err := json.Unmarshal(line, &update); err != nil {
			log.Println("Invalid JSON:", err)
			continue
		}

		// Format broadcast message
		event := map[string]interface{}{
			"event":           "progress_update",
			"user_id":         update.UserID,
			"manga_id":        update.MangaID,
			"current_chapter": update.CurrentChapter,
		}

		msg, _ := json.Marshal(event)
		msg = append(msg, '\n')

		broadcast(msg)
	}
}
