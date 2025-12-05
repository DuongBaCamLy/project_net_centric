package grpcserver

import (
	"context"
	"log"
	"net"

	"google.golang.org/grpc"

	"mangahub/internal/manga"
	"mangahub/internal/user"
	pb "mangahub/mangahub/proto"
	"mangahub/pkg/database"
)

type MangaGRPCServer struct {
	pb.UnimplementedMangaServiceServer
	mangaSvc *manga.MangaService
	userSvc  *user.UserService
}

func NewMangaGRPCServer() *MangaGRPCServer {
	db := database.GetDB()
	return &MangaGRPCServer{
		mangaSvc: manga.NewMangaService(db),
		userSvc:  user.NewUserService(db),
	}
}

func (s *MangaGRPCServer) GetManga(ctx context.Context, req *pb.GetMangaRequest) (*pb.GetMangaResponse, error) {
	m, err := s.mangaSvc.GetMangaByID(req.Id)
	if err != nil {
		return nil, err
	}

	return &pb.GetMangaResponse{
		Manga: &pb.Manga{
			Id:            m.ID,
			Title:         m.Title,
			Author:        m.Author,
			GenresJson:    m.GenresJSON,
			Status:        m.Status,
			TotalChapters: int32(m.TotalChapters),
			Description:   m.Description,
		},
	}, nil
}

func (s *MangaGRPCServer) SearchManga(ctx context.Context, req *pb.SearchMangaRequest) (*pb.SearchMangaResponse, error) {
	list, err := s.mangaSvc.ListManga(req.Query)
	if err != nil {
		return nil, err
	}

	resp := &pb.SearchMangaResponse{}
	for _, m := range list {
		resp.Manga = append(resp.Manga, &pb.Manga{
			Id:            m.ID,
			Title:         m.Title,
			Author:        m.Author,
			GenresJson:    m.GenresJSON,
			Status:        m.Status,
			TotalChapters: int32(m.TotalChapters),
			Description:   m.Description,
		})
	}
	return resp, nil
}

func (s *MangaGRPCServer) UpdateProgress(ctx context.Context, req *pb.UpdateProgressRequest) (*pb.UpdateProgressResponse, error) {
	err := s.userSvc.UpdateProgress(req.UserId, req.MangaId, int(req.CurrentChapter), req.Status)
	if err != nil {
		return &pb.UpdateProgressResponse{Success: false}, err
	}
	return &pb.UpdateProgressResponse{Success: true}, nil
}

func StartGRPCServer(port string) error {
	// đảm bảo DB đã init
	_, err := database.InitDB("mangahub.db")
	if err != nil {
		return err
	}

	lis, err := net.Listen("tcp", ":"+port)
	if err != nil {
		return err
	}

	grpcServer := grpc.NewServer()
	server := NewMangaGRPCServer()

	pb.RegisterMangaServiceServer(grpcServer, server)

	log.Println("gRPC MangaService running on port", port)
	return grpcServer.Serve(lis)
}
