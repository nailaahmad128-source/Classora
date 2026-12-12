import 'package:material_ui/material_ui.dart';

import '../core/theme/classora_theme.dart';
import '../features/home/presentation/app_shell.dart';

class ClassoraApp extends StatelessWidget {
  const ClassoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Classora',
      debugShowCheckedModeBanner: false,
      theme: ClassoraTheme.light(),
      darkTheme: ClassoraTheme.dark(),
      themeMode: ThemeMode.system,
      home: const AppShell(),
    );
  }
}
