import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phone = TextEditingController();
  final otp = TextEditingController();
  bool sent = false;
  bool busy = false;
  String? message;
  bool get configured => Supabase.instance.isInitialized;

  bool get validPhone {
    final value = phone.text.trim();
    return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(value);
  }

  Future<void> sendCode() async {
    if (!configured) {
      setState(
        () => message = 'Demo mode: configure Supabase URL, publishable key and an SMS provider to enable phone login.',
      );
      return;
    }
    if (!validPhone) {
      setState(
        () => message =
            'Enter your number in international format, e.g. +923001234567.',
      );
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithOtp(
        phone: phone.text.trim(),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        sent = true;
        message = 'Verification code requested. Check your SMS.';
      });
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => message = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message =
              'Could not send the code. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> verifyCode() async {
    if (!configured || otp.text.trim().length < 4) {
      setState(() => message = 'Enter the verification code from your SMS.');
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await Supabase.instance.client.auth.verifyOTP(
        phone: phone.text.trim(),
        token: otp.text.trim(),
        type: OtpType.sms,
      );
      // AppGate listens to Supabase auth state and opens the signed-in app.
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => message = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => message = 'Verification failed. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  void dispose() {
    phone.dispose();
    otp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Phone sign in')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: ListView(
          padding: const EdgeInsets.all(24),
          shrinkWrap: true,
          children: [
            const Icon(
              Icons.school_rounded,
              size: 58,
              color: Color(0xFF3157D5),
            ),
            const SizedBox(height: 16),
            const Text(
              'Welcome to Classora',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sign in with your mobile number.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() => message = null),
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '+923001234567',
                prefixIcon: Icon(Icons.phone),
              ),
            ),
            if (sent) ...[
              const SizedBox(height: 14),
              TextField(
                controller: otp,
                keyboardType: TextInputType.number,
                maxLength: 8,
                decoration: const InputDecoration(
                  labelText: 'SMS verification code',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : (sent ? verifyCode : sendCode),
              child: Text(
                busy
                    ? 'Please wait…'
                    : sent
                    ? 'Verify code'
                    : 'Send verification code',
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 18),
            const Text(
              'Phone login requires a Supabase project, Phone Auth and an SMS provider. Never place a service-role key in the app.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    ),
  );
}
