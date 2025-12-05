package udp

import (
	"log"
	"net"
	"sync"
)

var (
	subscribers   = make(map[string]*net.UDPAddr) // key = address string
	subscribersMu sync.Mutex
)

func StartUDPServer(port string) {
	addr, err := net.ResolveUDPAddr("udp", ":"+port)
	if err != nil {
		log.Fatalf("Failed to resolve UDP addr: %v", err)
	}

	conn, err := net.ListenUDP("udp", addr)
	if err != nil {
		log.Fatalf("Failed to start UDP server: %v", err)
	}
	defer conn.Close()

	log.Println("UDP Notification Server running on port", port)

	buf := make([]byte, 1024)

	for {
		n, clientAddr, err := conn.ReadFromUDP(buf)
		if err != nil {
			continue
		}

		msg := string(buf[:n])

		if msg == "register" {
			subscribersMu.Lock()
			subscribers[clientAddr.String()] = clientAddr
			subscribersMu.Unlock()

			log.Println("Client registered:", clientAddr)
			continue
		}

		// Admin sends a broadcast message
		if msg != "" {
			broadcastMessage(conn, msg)
		}
	}
}

func broadcastMessage(conn *net.UDPConn, msg string) {
	subscribersMu.Lock()
	defer subscribersMu.Unlock()

	log.Println("Broadcasting to", len(subscribers), "subscribers")

	for _, addr := range subscribers {
		conn.WriteToUDP([]byte(msg), addr)
	}
}
