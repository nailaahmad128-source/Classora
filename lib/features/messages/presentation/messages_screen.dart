import 'package:material_ui/material_ui.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final List<_Conversation> _conversations = [
    _Conversation('Ayesha Khan', 'The lesson is ready for today.', '10:42', 2),
    _Conversation('Quran Class Group', 'Teacher: Please review page 12.', '09:18', 4),
    _Conversation('Muhammad Ali', 'Thank you, I understood the lesson.', 'Yesterday', 0),
    _Conversation('English Academy', 'New class schedule shared.', 'Monday', 0),
  ];
  Future<void> _newChat() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (context) => AlertDialog(title: const Text('New conversation'), content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'Person or group name')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Create'))]));
    controller.dispose();
    if (name != null && name.isNotEmpty && mounted) { setState(() => _conversations.insert(0, _Conversation(name, 'Start a conversation', 'Now', 0))); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.w800)), actions: [IconButton(tooltip: 'Search', onPressed: () async { final c = TextEditingController(); await showDialog<void>(context: context, builder: (context) => AlertDialog(title: const Text('Search conversations'), content: TextField(controller: c, decoration: const InputDecoration(hintText: 'Enter a name')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))])); c.dispose(); }, icon: const Icon(Icons.search_rounded)), IconButton(tooltip: 'New conversation', onPressed: _newChat, icon: const Icon(Icons.edit_square))]), body: ListView.separated(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), itemCount: _conversations.length, separatorBuilder: (_, index) => const Divider(height: 1, indent: 76), itemBuilder: (context, index) { final item = _conversations[index]; return ListTile(contentPadding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4), leading: CircleAvatar(radius: 25, child: Text(item.name.substring(0, 1))), title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(item.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis), trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(item.time, style: Theme.of(context).textTheme.labelSmall), if (item.unread > 0) ...[const SizedBox(height: 5), CircleAvatar(radius: 10, backgroundColor: Theme.of(context).colorScheme.primary, child: Text('${item.unread}', style: const TextStyle(color: Colors.white, fontSize: 10)))]]), onTap: () async { await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _ChatDetail(name: item.name))); if (mounted) { setState(() { item.unread = 0; }); } }); }));
}

class _Conversation { _Conversation(this.name, this.lastMessage, this.time, this.unread); final String name; String lastMessage; final String time; int unread; }

class _ChatDetail extends StatefulWidget {
  const _ChatDetail({required this.name}); final String name;
  @override
  State<_ChatDetail> createState() => _ChatDetailState();
}
class _ChatDetailState extends State<_ChatDetail> {
  final _controller = TextEditingController();
  final List<String> _messages = ['Assalamu alaikum.', 'Wa alaikum assalam. How can I help you?'];
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  void _send() { final value = _controller.text.trim(); if (value.isEmpty) { return; } setState(() { _messages.add(value); _controller.clear(); }); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.name)), body: Column(children: [Expanded(child: ListView.builder(reverse: false, padding: const EdgeInsets.all(16), itemCount: _messages.length, itemBuilder: (context, i) => Align(alignment: i.isEven ? Alignment.centerLeft : Alignment.centerRight, child: Container(margin: const EdgeInsets.symmetric(vertical: 5), padding: const EdgeInsets.all(12), constraints: const BoxConstraints(maxWidth: 280), decoration: BoxDecoration(color: i.isEven ? Theme.of(context).colorScheme.surfaceContainerHighest : Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(16)), child: Text(_messages[i]))))), SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [Expanded(child: TextField(controller: _controller, textInputAction: TextInputAction.send, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Write a message', prefixIcon: Icon(Icons.message_outlined)))), const SizedBox(width: 8), IconButton.filled(onPressed: _send, icon: const Icon(Icons.send))])))]));
}
