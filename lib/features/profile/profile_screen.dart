import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.backendConfigured = false});

  final bool backendConfigured;

  @override
  Widget build(BuildContext context) {
    final user = backendConfigured
        ? Supabase.instance.client.auth.currentUser
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(radius: 38, child: Icon(Icons.person, size: 40)),
          const SizedBox(height: 14),
          Center(
            child: Text(
              user?.phone ?? 'Classora member',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 20),
          const Card(
            child: ListTile(
              leading: Icon(Icons.school_outlined),
              title: Text('Account type'),
              subtitle: Text('Teacher / Student / Academy'),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.language),
              title: Text('Language'),
              subtitle: Text('Choose your preferred language'),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.security),
              title: Text('Privacy & safety'),
              subtitle: Text('Account, blocking and permissions'),
            ),
          ),
          if (backendConfigured)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
              ),
            ),
          if (!backendConfigured)
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Demo mode'),
                subtitle: Text(
                  'Connect your account to enable online services.',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
