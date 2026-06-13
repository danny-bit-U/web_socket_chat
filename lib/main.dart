import 'package:flutter/material.dart';
import 'package:flutter_socket/login_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WebSocket Demo',
      theme: ThemeData(primarySwatch: Colors.brown, useMaterial3: true),
      home: LoginScreen(),
    );
  }
}
