import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/section_heading.dart';
import '../../common/presentation/feature_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(
    BuildContext context,
    String title,
    String description,
    IconData icon,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FeatureDetailScreen(
          title: title,
          description: description,
          icon: icon,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.school_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Classora',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => _open(
              context,
              'Notifications',
              'Your alerts and reminders will appear here.',
              Icons.notifications_outlined,
            ),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(
              'Learn. Connect. Grow.',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Your learning space, all in one place.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 22),
            _WelcomeCard(
              onExplore: () => _open(
                context,
                'Explore classroom',
                'Create or join a learning room. Live sessions will be connected when the server and calling service are configured.',
                Icons.cast_for_education,
              ),
            ),
            const SizedBox(height: 28),
            const SectionHeading(title: 'Quick access'),
            const SizedBox(height: 12),
            _QuickAccessGrid(
              onOpen: (title, icon) => _open(
                context,
                title,
                title == 'Quran' ? 'Your Quran and Qaida learning resources.' : 'This section is ready for your learning activities. Add notes and items here while online services are being connected.',
                icon,
              ),
            ),
            const SizedBox(height: 28),
            const SectionHeading(title: 'Your learning space'),
            const SizedBox(height: 12),
            _FeatureTile(
              icon: Icons.menu_book_rounded,
              title: 'Quran & Qaida',
              subtitle: 'Read and learn with your teacher',
              onTap: () => _open(
                context,
                'Quran & Qaida',
                'Your Quran and Qaida learning resources.',
                Icons.menu_book_rounded,
              ),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.picture_as_pdf_outlined,
              title: 'PDF Classroom',
              subtitle: 'Study documents together',
              onTap: () => _open(
                context,
                'PDF Classroom',
                'Your shared study documents.',
                Icons.picture_as_pdf_outlined,
              ),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.draw_outlined,
              title: 'Shared whiteboard',
              subtitle: 'A collaborative learning canvas',
              onTap: () => _open(
                context,
                'Shared whiteboard',
                'Write and collect lesson notes. Live collaboration will be connected later.',
                Icons.draw_outlined,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.onExplore});
  final VoidCallback onExplore;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(colors: [colors.primary, colors.tertiary]),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'A better way to learn',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Connect with teachers and learn together.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: onExplore,
                  child: const Text('Explore classroom'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 64),
        ],
      ),
    );
  }
}

class _QuickAccessGrid extends StatelessWidget {
  const _QuickAccessGrid({required this.onOpen});
  final void Function(String, IconData) onOpen;
  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.chat_bubble_outline, 'Messages'),
      (Icons.video_call_outlined, 'Live class'),
      (Icons.menu_book_outlined, 'Quran'),
      (Icons.folder_open_outlined, 'My library'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.2,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onOpen(item.$2, item.$1),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.$1,
                        size: 22,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.$2,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        child: Icon(
          icon,
          color: Theme.of(context).colorScheme.onSecondaryContainer,
        ),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}
