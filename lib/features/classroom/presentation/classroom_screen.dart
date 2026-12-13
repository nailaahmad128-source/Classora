import 'package:material_ui/material_ui.dart';

class ClassroomScreen extends StatefulWidget {
  const ClassroomScreen({super.key});

  @override
  State<ClassroomScreen> createState() => _ClassroomScreenState();
}

class _ClassroomScreenState extends State<ClassroomScreen> {
  final List<String> _classes = ['Quran Memorization', 'Spoken English'];

  Future<void> _createClass() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreateClassroomDialog(),
    );

    if (name != null && name.isNotEmpty && mounted) {
      setState(() => _classes.insert(0, name));
    }
  }

  void _info(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Classroom',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Calendar',
            onPressed: () => _info(
              'Schedule',
              'Your upcoming class schedule will appear here.',
            ),
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Learn together, from anywhere.',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text('Create a learning room or open one of your classes.'),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.video_call_rounded,
                    size: 38,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Start a learning session',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Create a classroom and manage your learning activities.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _createClass,
                    icon: const Icon(Icons.add),
                    label: const Text('Create classroom'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          ..._classes.map(
            (name) => Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.menu_book_outlined),
                ),
                title: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Demo classroom · Tap to open'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => _ClassDetail(name: name),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateClassroomDialog extends StatefulWidget {
  const _CreateClassroomDialog();

  @override
  State<_CreateClassroomDialog> createState() => _CreateClassroomDialogState();
}

class _CreateClassroomDialogState extends State<_CreateClassroomDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create classroom'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Class name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _ClassDetail extends StatelessWidget {
  const _ClassDetail({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final sections = [
      ('Lessons', Icons.menu_book_outlined),
      ('Attendance', Icons.fact_check_outlined),
      ('Assignments', Icons.assignment_outlined),
      ('Class members', Icons.people_outline),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final item in sections)
            Card(
              child: ListTile(
                leading: Icon(item.$2),
                title: Text(item.$1),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => _ClassSection(title: item.$1),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ClassSection extends StatelessWidget {
  const _ClassSection({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '$title will be available when the Classora backend is connected.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
