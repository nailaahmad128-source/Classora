import 'package:material_ui/material_ui.dart';

import '../classroom/classroom_screen.dart';
import '../chat/chat_screen.dart';
import '../auth/login_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.school_rounded, color: Color(0xFF3157D5)),
            SizedBox(width: 9),
            Text('Classora', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sign in',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
            icon: const Icon(Icons.person_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF243E9B), Color(0xFF5478F0)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LEARN WITHOUT BORDERS',
                      style: TextStyle(
                        color: Colors.white70,
                        letterSpacing: 1.4,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Every class,\none place.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Connect. Teach. Learn. Anywhere.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Get started',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, c) {
                  final count = c.maxWidth > 650 ? 3 : 1;
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: count,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: count == 1 ? 3.1 : 1.45,
                    children: [
                      _ActionCard(
                        icon: Icons.video_call_rounded,
                        title: 'Start a class',
                        subtitle: 'Open the shared classroom',
                        color: const Color(0xFFEAF0FF),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ClassroomScreen(),
                          ),
                        ),
                      ),
                      _ActionCard(
                        icon: Icons.chat_bubble_outline,
                        title: 'Messages',
                        subtitle: 'Chat with learners',
                        color: const Color(0xFFE7F7F0),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ChatScreen()),
                        ),
                      ),
                      _ActionCard(
                        icon: Icons.phone_android,
                        title: 'Phone login',
                        subtitle: 'Sign in with a mobile number',
                        color: const Color(0xFFFFF2E3),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 22),
              const Text(
                'Your learning space',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const _FeatureRow(
                icon: Icons.menu_book_rounded,
                title: 'Quran & Qaida library',
                detail: 'A dedicated place for Quran, Qaida and learning materials.',
              ),
              const _FeatureRow(
                icon: Icons.picture_as_pdf_outlined,
                title: 'Bring your own documents',
                detail: 'Import PDFs and use them as class material.',
              ),
              const _FeatureRow(
                icon: Icons.draw_outlined,
                title: 'Shared whiteboard',
                detail: 'Teacher and student can work on the same board.',
              ),
              const _FeatureRow(
                icon: Icons.devices,
                title: 'Mobile and laptop',
                detail:
                    'Responsive layout designed for phones and larger screens.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Early build • Core interface preview',
                style: TextStyle(color: Colors.black45, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: const Color(0xFF3157D5)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFEAF0FF),
        child: Icon(icon, color: const Color(0xFF3157D5)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(detail),
    ),
  );
}
