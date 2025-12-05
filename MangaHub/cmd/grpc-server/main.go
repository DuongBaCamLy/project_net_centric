package main

import (
	"log"

	grpcserver "mangahub/internal/grpc"
)

func main() {
	if err := grpcserver.StartGRPCServer("50051"); err != nil {
		log.Fatalf("failed to start gRPC server: %v", err)
	}
}
