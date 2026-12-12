import 'package:material_ui/material_ui.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 8),
          const Center(
            child: CircleAvatar(
              radius: 42,
              child: Icon(Icons.person_rounded, size: 42),
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'Classora member',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 5),
          Center(
            child: Text(
              'Demo profile · Account setup coming soon',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 24),
          const _ProfileOption(icon: Icons.badge_outlined, title: 'Account type', subtitle: 'Teacher / Student / Academy'),
          const SizedBox(height: 10),
          const _ProfileOption(icon: Icons.language_rounded, title: 'Language', subtitle: 'Choose your preferred language'),
          const SizedBox(height: 10),
          const _ProfileOption(icon: Icons.notifications_outlined, title: 'Notifications', subtitle: 'Manage alerts and reminders'),
          const SizedBox(height: 10),
          const _ProfileOption(icon: Icons.security_outlined, title: 'Privacy & safety', subtitle: 'Account, blocking and permissions'),
          const SizedBox(height: 10),
          const _ProfileOption(icon: Icons.help_outline_rounded, title: 'Help & support', subtitle: 'Get help using Classora'),
        ],
      ),
    );
  }
}

class _ProfileOption extends StatelessWidget {
  const _ProfileOption({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {},
      ),
    );
  }
}
