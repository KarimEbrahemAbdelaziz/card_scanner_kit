import 'package:flutter/material.dart';

import 'placeholder_page.dart';

void main() => runApp(const ExampleApp());

/// Root of the example app.
///
/// Milestone 0 only proves that the federated plugin builds and links on iOS
/// and Android. The full showcase (scanner, custom UI demo, debug overlay,
/// result card, settings) arrives in milestone 6.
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
      home: const PlaceholderPage(),
    );
  }
}
