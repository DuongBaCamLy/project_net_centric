import 'package:flutter/material.dart';
import '../models/manga.dart';

class MangaCard extends StatelessWidget {
  final Manga manga;
  final VoidCallback? onTap;

  // NEW
  final bool isFollowed;
  final VoidCallback? onFollow;

  const MangaCard({
    super.key,
    required this.manga,
    this.onTap,
    this.isFollowed = false,
    this.onFollow,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Placeholder thumbnail
            Container(
              width: 50,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.purple[100],
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    manga.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Author: ${manga.author}'),
                  Text('Status: ${manga.status}'),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onFollow,
              child: Text(isFollowed ? 'Following' : 'Follow'),
            ),
          ],
        ),
      ),
    );
  }
}
