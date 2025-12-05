package main

import (
	"log"
	"net/http"

	ws "mangahub/internal/websocket"
)

func main() {
	ws.StartHub()

	http.HandleFunc("/ws", ws.HandleWS)

	log.Println("WebSocket Chat Server running on :8082, endpoint /ws")
	if err := http.ListenAndServe(":8082", nil); err != nil {
		log.Fatal(err)
	}
}
