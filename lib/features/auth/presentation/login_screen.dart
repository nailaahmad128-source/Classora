import 'package:material_ui/material_ui.dart';
import '../data/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onAuthenticated});

  final VoidCallback onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _otp = TextEditingController();

  String _role = 'student';
  bool _otpStep = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    final number = _phone.text.trim();
    if (!RegExp(r'^(03\d{9}|\+923\d{9}|923\d{9})$').hasMatch(number)) {
      setState(() => _error = 'Enter a valid Pakistani mobile number.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await AuthService.requestOtp(
        phone: number,
        role: _role,
        displayName: _name.text.trim(),
      );
      if (!mounted) {
      return;
    }
      setState(() => _otpStep = true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otp.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = 'Enter the 6-digit verification code.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await AuthService.verifyOtp(
        phone: _phone.text.trim(),
        code: code,
        role: _role,
        displayName: _name.text.trim(),
      );
      if (mounted) {
      widget.onAuthenticated();
    }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 28),
                  Center(
                    child: Container(
                      height: 82,
                      width: 82,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: const Icon(Icons.school_rounded,
                          color: Colors.white, size: 46),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Welcome to Classora',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _otpStep
                        ? 'Verify your phone number to continue'
                        : 'Learn. Connect. Grow.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 34),
                  if (!_otpStep) ...[
                    const Text('Your name'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(
                        hintText: 'Enter your name',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('Account type'),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _role,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'student', child: Text('Student')),
                        DropdownMenuItem(value: 'teacher', child: Text('Teacher')),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) {
                              if (value != null) setState(() => _role = value);
                            },
                    ),
                    const SizedBox(height: 18),
                    const Text('Mobile number'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        hintText: '03XX XXXXXXX',
                        prefixIcon: Icon(Icons.phone_android),
                        prefixText: '+92 ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ] else ...[
                    const Text('Enter the 6-digit code'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _otp,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 25, letterSpacing: 12, fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        hintText: '••••••',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _otpStep = false;
                                _error = null;
                              }),
                      child: const Text('Change phone number'),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!, style: TextStyle(color: colors.error)),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : (_otpStep ? _verifyOtp : _requestOtp),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                    ),
                    child: _busy
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_otpStep ? 'Verify & Continue' : 'Continue'),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Your account is protected. Phone verification is required to use Classora.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
