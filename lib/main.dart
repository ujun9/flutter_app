// lib/main.dart
// Gemini 코드 활용

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/main_screen.dart';

void main() {
  runApp(const EmptyRoomApp());
}

class EmptyRoomApp extends StatelessWidget {
  const EmptyRoomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '빈 강의실 찾기',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ko', 'KR')],
      locale: const Locale('ko', 'KR'),
      
      // ✨ [수정됨] 흰색 배경 + 네이비/개나리색 포인트 라이트 테마
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white, // 전체 배경 흰색
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF1B263B), // 짙은 네이비
          secondary: Color(0xFFFFD500), // 개나리색
          surface: Colors.white,
        ),
        fontFamily: 'Pretendard',
      ),
      home: const MainScreen(),
    );
  }
}