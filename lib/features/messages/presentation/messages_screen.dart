import 'package:material_ui/material_ui.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  static const _conversations = [
    ('Ayesha Khan', 'The lesson is ready for today.', '10:42', 2),
    ('Quran Class Group', 'Teacher: Please review page 12.', '09:18', 4),
    ('Muhammad Ali', 'Thank you, I understood the lesson.', 'Yesterday', 0),
    ('English Academy', 'New class schedule shared.', 'Monday', 0),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.search_rounded)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.edit_square)),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _conversations.length,
        separatorBuilder: (_, index) => const Divider(height: 1, indent: 76),
        itemBuilder: (context, index) {
          final item = _conversations[index];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
            leading: CircleAvatar(
              radius: 25,
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
              child: Text(
                item.$1.substring(0, 1),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSecondaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            title: Text(item.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(item.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(item.$3, style: Theme.of(context).textTheme.labelSmall),
                if (item.$4 > 0) ...[
                  const SizedBox(height: 5),
                  CircleAvatar(
                    radius: 10,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Text(
                      '${item.$4}',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ],
              ],
            ),
            onTap: () {},
          );
        },
      ),
    );
  }
}
