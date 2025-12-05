import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/manga_list_screen.dart';
import 'screens/manga_detail_screen.dart';
import 'models/manga.dart';
import 'screens/notification_screen.dart';


void main() {
  runApp(const MangaHubApp());
}

class MangaHubApp extends StatelessWidget {
  const MangaHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MangaHub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF7ECFF),
        primaryColor: const Color(0xFFB57EDC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB57EDC),
          primary: const Color(0xFFB57EDC),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: UnderlineInputBorder(),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/home': (context) => const MangaListScreen(),
        '/notifications': (context) => const NotificationScreen(),

      },
      onGenerateRoute: (settings) {
        if (settings.name == MangaDetailScreen.routeName) {
          final manga = settings.arguments as Manga;
          return MaterialPageRoute(
            builder: (_) => MangaDetailScreen(manga: manga),
          );
        }
        return null;
      },
    );
  }
}
