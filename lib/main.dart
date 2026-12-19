import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'viewmodels/chat_viewmodel.dart';
import 'screens/home_screen.dart';
import 'services/hive_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ChatViewModel(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'P2P Link',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0F4C81),
            primary: const Color(0xFF0F4C81),
            secondary: const Color(0xFF1B3D5A),
          ),
          scaffoldBackgroundColor: const Color(0xFFF6F8FA),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}