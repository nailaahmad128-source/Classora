import 'package:material_ui/material_ui.dart';

class FeatureDetailScreen extends StatefulWidget {
  const FeatureDetailScreen({super.key, required this.title, required this.description, this.icon = Icons.school_outlined});
  final String title;
  final String description;
  final IconData icon;

  @override
  State<FeatureDetailScreen> createState() => _FeatureDetailScreenState();
}

class _FeatureDetailScreenState extends State<FeatureDetailScreen> {
  final _controller = TextEditingController();
  final List<String> _items = [];

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  void _add() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    setState(() { _items.insert(0, value); _controller.clear(); });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added successfully')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        CircleAvatar(radius: 32, child: Icon(widget.icon, size: 32)),
        const SizedBox(height: 16),
        Text(widget.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(widget.description),
        const SizedBox(height: 24),
        TextField(controller: _controller, textInputAction: TextInputAction.done, onSubmitted: (_) => _add(), decoration: const InputDecoration(labelText: 'Add a note or item', prefixIcon: Icon(Icons.edit_outlined))),
        const SizedBox(height: 10),
        FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: const Text('Add')),
        const SizedBox(height: 20),
        if (_items.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Nothing here yet. Add your first item above.'))),
        ..._items.map((item) => Card(child: ListTile(title: Text(item), leading: const Icon(Icons.check_circle_outline), trailing: IconButton(tooltip: 'Delete', onPressed: () => setState(() => _items.remove(item)), icon: const Icon(Icons.delete_outline))))),
      ]),
    );
  }
}
