import 'package:material_ui/material_ui.dart';

import '../home/home_page.dart';
import 'app_theme.dart';
import 'example_settings.dart';
import 'settings_scope.dart';

/// Root of the example app.
class ExampleApp extends StatefulWidget {
  const ExampleApp({this.initialSettings = const ExampleSettings(), super.key});

  final ExampleSettings initialSettings;

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  late final _settings = ValueNotifier(widget.initialSettings);

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SettingsScope(
    settings: _settings,
    child: ValueListenableBuilder<ExampleSettings>(
      valueListenable: _settings,
      builder: (context, settings, _) => MaterialApp(
        title: 'Card Scanner Kit',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: settings.themeMode,
        home: const HomePage(),
      ),
    ),
  );
}
