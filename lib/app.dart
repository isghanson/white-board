import 'package:flutter/material.dart';
import 'package:whiteboard/screens/board_screen.dart';
import 'package:whiteboard/screens/settings_screen.dart';
import 'package:whiteboard/state/whiteboard_controller.dart';

class WhiteboardApp extends StatefulWidget {
  const WhiteboardApp({super.key});

  @override
  State<WhiteboardApp> createState() => _WhiteboardAppState();
}

class _WhiteboardAppState extends State<WhiteboardApp> {
  final WhiteboardController controller = WhiteboardController();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Whiteboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF80CBC4),
          secondary: Color(0xFFFFB74D),
          surface: Color(0xFF121212),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => SettingsScreen(controller: controller),
        '/board': (_) => BoardScreen(controller: controller),
      },
    );
  }
}
