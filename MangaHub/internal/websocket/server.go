package websocket

import (
	"encoding/json"
	"log"
	"net/http"
	"sync"

	"github.com/gorilla/websocket"
)

type Client struct {
	conn     *websocket.Conn
	send     chan []byte
	username string // ✅ để route direct
}

type Hub struct {
	clients       map[*Client]bool
	clientsByName map[string]*Client // ✅ username -> client
	register      chan *Client
	unregister    chan *Client
	mu            sync.Mutex
}

var hub = &Hub{
	clients:       make(map[*Client]bool),
	clientsByName: make(map[string]*Client),
	register:      make(chan *Client),
	unregister:    make(chan *Client),
}

var upgrader = websocket.Upgrader{
	CheckOrigin: func(r *http.Request) bool { return true },
}

func StartHub() {
	go func() {
		for {
			select {
			case client := <-hub.register:
				hub.mu.Lock()
				hub.clients[client] = true
				hub.mu.Unlock()
				log.Println("Client connected")

			case client := <-hub.unregister:
				hub.mu.Lock()
				if _, ok := hub.clients[client]; ok {
					delete(hub.clients, client)

					// ✅ xóa mapping username nếu có
					if client.username != "" {
						cur := hub.clientsByName[client.username]
						if cur == client {
							delete(hub.clientsByName, client.username)
						}
					}

					close(client.send)
				}
				hub.mu.Unlock()
			}
		}
	}()
}

func HandleWS(w http.ResponseWriter, r *http.Request) {
	conn, err := upgrader.Upgrade(w, r, nil)
	if err != nil {
		log.Println("Upgrade error:", err)
		return
	}

	client := &Client{
		conn: conn,
		send: make(chan []byte, 256),
	}

	hub.register <- client

	go client.readPump()
	go client.writePump()
}

// ===== Helpers =====

func sendJSONToClient(c *Client, payload any) {
	b, _ := json.Marshal(payload)
	// gửi qua send để writePump ghi (an toàn)
	select {
	case c.send <- b:
	default:
		// nếu client kẹt, bỏ qua để tránh deadlock
	}
}

func (c *Client) readPump() {
	defer func() {
		hub.unregister <- c
		c.conn.Close()
	}()

	for {
		_, raw, err := c.conn.ReadMessage()
		if err != nil {
			break
		}

		// Client luôn gửi JSON
		var msg map[string]any
		if err := json.Unmarshal(raw, &msg); err != nil {
			continue
		}

		msgType, _ := msg["type"].(string)

		switch msgType {

		// ✅ 1) Identify: {"type":"identify","username":"Bảo"}
		case "identify":
			username, _ := msg["username"].(string)
			if username == "" {
				continue
			}
			hub.mu.Lock()
			c.username = username
			hub.clientsByName[username] = c
			hub.mu.Unlock()

			sendJSONToClient(c, map[string]any{
				"type":    "ack",
				"message": "identified as " + username,
			})

		// ✅ 2) Chat với server: {"type":"server","from":"Bảo","content":"..."}
		case "server":
			from, _ := msg["from"].(string)

			// Server trả lời cố định (không có "you said")
			sendJSONToClient(c, map[string]any{
				"type":    "server_reply",
				"from":    "SERVER",
				"to":      from,
				"content": "Hello " + from + ", I am server",
			})

		// ✅ 3) Chat riêng: {"type":"direct","from":"Bảo","to":"Ly","content":"..."}
		case "direct":
			from, _ := msg["from"].(string)
			to, _ := msg["to"].(string)
			content, _ := msg["content"].(string)
			if to == "" || from == "" || content == "" {
				continue
			}

			// tìm client đích theo username
			hub.mu.Lock()
			target := hub.clientsByName[to]
			hub.mu.Unlock()

			if target == nil {
				// báo người gửi biết user chưa online
				sendJSONToClient(c, map[string]any{
					"type":    "system",
					"room":    "direct",
					"content": "User '" + to + "' is not online",
				})
				continue
			}

			// gửi cho người nhận
			sendJSONToClient(target, map[string]any{
				"type":    "direct",
				"from":    from,
				"to":      to,
				"content": content,
			})

			// (tuỳ chọn) ack cho người gửi
			sendJSONToClient(c, map[string]any{
				"type":    "ack",
				"room":    "direct",
				"message": "sent to " + to,
			})
		}
	}
}

func (c *Client) writePump() {
	defer c.conn.Close()

	for msg := range c.send {
		if err := c.conn.WriteMessage(websocket.TextMessage, msg); err != nil {
			break
		}
	}
}
