import 'package:material_ui/material_ui.dart';
import '../../home/presentation/app_shell.dart';

import '../data/auth_service.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;
  bool _authenticated = false;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final result = await AuthService.restoreSession();
    if (!mounted) return;
    setState(() {
      _authenticated = result;
      _loading = false;
    });
  }

  void _loggedIn() {
    setState(() => _authenticated = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_authenticated) {
      return LoginScreen(onAuthenticated: _loggedIn);
    }

    return const AppShell();
  }
}
