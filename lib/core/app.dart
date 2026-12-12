import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/login_screen.dart';
import 'app_shell.dart';

class ClassoraApp extends StatelessWidget {
  const ClassoraApp({super.key, this.supabaseConfigured = false});

  final bool supabaseConfigured;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Classora',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3157D5)),
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
        appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
      ),
      home: AppGate(supabaseConfigured: supabaseConfigured),
    );
  }
}

class AppGate extends StatelessWidget {
  const AppGate({super.key, required this.supabaseConfigured});

  final bool supabaseConfigured;

  @override
  Widget build(BuildContext context) {
    // Demo mode never accesses Supabase.
    if (!supabaseConfigured) {
      return const AppShell();
    }

    // This line is reached only after successful initialization.
    final client = Supabase.instance.client;

    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            client.auth.currentSession == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (client.auth.currentSession == null) {
          return const LoginScreen(backendConfigured: true);
        }

        return const AppShell(supabaseConfigured: true);
      },
    );
  }
}
