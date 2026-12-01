import 'package:flutter/material.dart';

import 'home_page.dart';

void main() => runApp(const ExampleApp());

/// Root of the example app.
///
/// Opens the library's scanner and a debug live scan. The full showcase
/// (custom UI demo, photo scanning, settings) arrives in milestone 6.
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Card Scanner Plus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF4F46E5)),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF4F46E5),
        brightness: Brightness.dark,
      ),
      home: const HomePage(),
    );
  }
}
