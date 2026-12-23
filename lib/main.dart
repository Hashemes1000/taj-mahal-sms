import 'package:flutter/material.dart';
import 'poster_maker.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TajMahalStudioApp());
}

class TajMahalStudioApp extends StatelessWidget {
  const TajMahalStudioApp({super.key});

  static const Color brand = Color(0xFF167C68);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TAJ MAHAL STUDIO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: brand),
        scaffoldBackgroundColor: const Color(0xFFF4F7F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF18332E),
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: StudioHomePage(),
      ),
    );
  }
}

class StudioHomePage extends StatelessWidget {
  const StudioHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TAJ MAHAL STUDIO',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5),
            ),
            Text(
              'استودیوی ساخت فایل و پوستر املاک',
              style: TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      ),
      body: const SafeArea(child: PosterMakerPage()),
    );
  }
}
