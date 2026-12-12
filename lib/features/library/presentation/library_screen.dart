import 'package:material_ui/material_ui.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Library', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.search_rounded)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Your learning materials',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text('Keep your study resources together.'),
          const SizedBox(height: 20),
          const _LibraryItem(
            icon: Icons.menu_book_rounded,
            title: 'Quran & Qaida',
            subtitle: 'Quran and Noorani Qaida resources',
          ),
          const SizedBox(height: 10),
          const _LibraryItem(
            icon: Icons.picture_as_pdf_rounded,
            title: 'PDF documents',
            subtitle: 'Open and study your PDF files',
          ),
          const SizedBox(height: 10),
          const _LibraryItem(
            icon: Icons.folder_copy_outlined,
            title: 'Shared materials',
            subtitle: 'Documents shared by your teachers',
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.upload_file_rounded),
            label: const Text('Add a document'),
          ),
          const SizedBox(height: 12),
          Text(
            'Document reading and annotation engines are planned integrations; this screen is currently a UI foundation.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _LibraryItem extends StatelessWidget {
  const _LibraryItem({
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
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          radius: 24,
          child: Icon(icon),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {},
      ),
    );
  }
}
