import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

class ClassroomScreen extends StatefulWidget {
  const ClassroomScreen({super.key});

  @override
  State<ClassroomScreen> createState() => _ClassroomScreenState();
}

class _ClassroomScreenState extends State<ClassroomScreen> {
  final List<PlatformFile> files = [];
  final List<_Stroke> strokes = [];
  _Stroke? activeStroke;
  String tool = 'Pen';

  Future<void> pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (!mounted || result == null || result.files.isEmpty) {
        return;
      }
      setState(() => files.add(result.files.first));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'PDF selected. Cloud upload and page viewing are not connected yet.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not select this PDF. Please try another file.'),
        ),
      );
    }
  }

  void eraseAt(Offset position) {
    setState(() {
      strokes.removeWhere(
        (stroke) =>
            stroke.points.any((point) => (point - position).distance < 18),
      );
    });
  }

  void startStroke(Offset position) {
    if (tool == 'Eraser') {
      eraseAt(position);
      return;
    }
    final isHighlighter = tool == 'Highlighter';
    setState(() {
      activeStroke = _Stroke(
        points: [position],
        color: isHighlighter
            ? const Color(0xFFFFD54F).withValues(alpha: 0.42)
            : const Color(0xFF3157D5),
        width: isHighlighter ? 13 : 3,
      );
    });
  }

  void updateStroke(Offset position) {
    if (tool == 'Eraser') {
      eraseAt(position);
      return;
    }
    if (activeStroke == null) {
      return;
    }
    setState(() => activeStroke!.points.add(position));
  }

  void finishStroke() {
    if (activeStroke == null) {
      return;
    }
    setState(() {
      strokes.add(activeStroke!);
      activeStroke = null;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Classroom'),
      actions: [
        IconButton(
          onPressed: pickPdf,
          tooltip: 'Select PDF',
          icon: const Icon(Icons.upload_file),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 760;
        final board = Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: const Color(0xFF172554),
              child: const Row(
                children: [
                  Icon(Icons.circle, color: Colors.greenAccent, size: 10),
                  SizedBox(width: 8),
                  Text(
                    'CLASSROOM • WHITEBOARD PREVIEW',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GestureDetector(
                onPanStart: (details) => startStroke(details.localPosition),
                onPanUpdate: (details) => updateStroke(details.localPosition),
                onPanEnd: (_) => finishStroke(),
                child: Container(
                  color: const Color(0xFFFFFEFA),
                  width: double.infinity,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _BoardPainter(strokes, activeStroke),
                        ),
                      ),
                      if (files.isEmpty)
                        const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.draw_outlined,
                                size: 52,
                                color: Colors.black26,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Shared whiteboard',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Draw here or select a PDF',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Wrap(
                spacing: 4,
                children: [
                  for (final value in ['Pen', 'Highlighter', 'Eraser'])
                    ChoiceChip(
                      label: Text(value),
                      selected: tool == value,
                      onSelected: (_) => setState(() => tool = value),
                    ),
                  IconButton(
                    tooltip: 'Undo last stroke',
                    onPressed: strokes.isEmpty
                        ? null
                        : () => setState(() => strokes.removeLast()),
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton(
                    tooltip: 'Clear board',
                    onPressed: strokes.isEmpty
                        ? null
                        : () => setState(strokes.clear),
                    icon: const Icon(Icons.delete_outline),
                  ),
                  IconButton(
                    tooltip: 'Select PDF',
                    onPressed: pickPdf,
                    icon: const Icon(Icons.picture_as_pdf),
                  ),
                ],
              ),
            ),
          ],
        );

        final side = Container(
          width: wide ? 270 : null,
          padding: const EdgeInsets.all(14),
          color: const Color(0xFFF1F3F9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Class tools',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: pickPdf,
                icon: const Icon(Icons.upload_file),
                label: const Text('Select PDF'),
              ),
              const SizedBox(height: 12),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.menu_book),
                title: Text('Quran & Qaida'),
                subtitle: Text(
                  'Verified library connection is a future milestone',
                ),
              ),
              const Divider(),
              const Text(
                'Selected files',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Expanded(
                child: files.isEmpty
                    ? const Center(
                        child: Text(
                          'No files selected',
                          style: TextStyle(color: Colors.black45),
                        ),
                      )
                    : ListView(
                        children: files
                            .map(
                              (file) => ListTile(
                                leading: const Icon(Icons.picture_as_pdf),
                                title: Text(
                                  file.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  file.size < 1024 * 1024
                                      ? '${(file.size / 1024).toStringAsFixed(1)} KB'
                                      : '${(file.size / (1024 * 1024)).toStringAsFixed(1)} MB',
                                ),
                              ),
                            )
                            .toList(),
                      ),
              ),
              const Text(
                'Preview only: PDF rendering, cloud sharing and live sync are not connected yet.',
                style: TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
        );

        if (wide) {
          return Row(
            children: [
              Expanded(child: board),
              side,
            ],
          );
        }
        return Column(
          children: [
            Expanded(child: board),
            SizedBox(height: 205, child: side),
          ],
        );
      },
    ),
  );
}

class _Stroke {
  _Stroke({required this.points, required this.color, required this.width});
  final List<Offset> points;
  final Color color;
  final double width;
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.strokes, this.activeStroke);
  final List<_Stroke> strokes;
  final _Stroke? activeStroke;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE9EDF5)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (final stroke in [
      ...strokes,
      if (activeStroke != null) activeStroke!,
    ]) {
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      for (var i = 1; i < stroke.points.length; i++) {
        canvas.drawLine(stroke.points[i - 1], stroke.points[i], paint);
      }
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          stroke.width / 2,
          paint..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) => true;
}
