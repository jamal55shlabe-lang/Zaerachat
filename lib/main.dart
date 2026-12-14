import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

// غيّر رابط الخادم إلى عنوان السيرفر الفعلي عند النشر أو الاختبار على شبكة محلية
const String kBaseUrl = "http://192.168.1.25:8000";
const String kWsBaseUrl = "ws://192.168.1.25:8000";

void main() {
  runApp(const ZaerachatApp());
}

class ZaerachatApp extends StatelessWidget {
  const ZaerachatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zaerachat - دردشة وكنوز ووكالات',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        cardColor: const Color(0xFF1E293B),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeScreen(
        baseUrl: kBaseUrl,
        wsBaseUrl: kWsBaseUrl,
      ),
    );
  }
}
