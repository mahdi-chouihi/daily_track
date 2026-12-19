import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../database/database_helper.dart';

Color activityColor(DbRow a) =>
    a['color_value'] != null ? Color(a['color_value'] as int) : Colors.green.shade700;

String gapText(int m) => 'Gap of ${m ~/ 60}h${m % 60 == 0 ? '' : ' ${m % 60}m'}';

class GapBox extends StatelessWidget {
  const GapBox(this.gap, {super.key, this.height = 36});
  final int gap;
  final double height;
  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _Dashes(),
        child: SizedBox(
          height: height,
          child: Center(child: Text(gapText(gap), style: const TextStyle(color: Colors.grey, fontSize: 12))),
        ),
      );
}

class _Dashes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade400
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

/// Days side by side, zoom buttons and PDF download.
class ScheduleView extends StatefulWidget {
  const ScheduleView({super.key, required this.dates, this.title});
  final List<String> dates; // oldest first
  final String? title;
  @override
  State<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends State<ScheduleView> {
  final _zoom = TransformationController();
  final Map<String, List<DbRow>> _days = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final d in widget.dates) {
      _days[d] = await DatabaseHelper.instance.getByDate(d);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _scale(double f) => _zoom.value = _zoom.value.multiplied(Matrix4.diagonal3Values(f, f, 1));

  String _header(String d) => DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(DateTime.parse(d));

  /// Gap (int) and activity (DbRow) entries for one day.
  List<Object> _entries(String date) {
    final out = <Object>[];
    var previousEnd = 480;
    for (final a in _days[date] ?? <DbRow>[]) {
      final gap = minutes(a['start_time'] as String) - previousEnd;
      if (gap >= 60) out.add(gap);
      out.add(a);
      previousEnd = minutes(a['end_time'] as String? ?? dbTime(DateTime.now()));
    }
    return out;
  }

  Widget _box(Color color, String text) => Container(
        width: 150,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
      );

  Future<void> _download() async {
    setState(() => _busy = true);
    try {
      final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
      final pdf = pw.Document(theme: pw.ThemeData.withFont(base: font, bold: font));
      final arabic = RegExp(r'[\u0600-\u06FF]');

      pw.Widget line(String text) => pw.Text(text,
          textDirection: arabic.hasMatch(text) ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          style: const pw.TextStyle(color: PdfColors.white, fontSize: 11));

      pw.Widget box(PdfColor color, List<String> lines) => pw.Container(
            width: 150,
            margin: const pw.EdgeInsets.only(bottom: 5),
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(color: color, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: lines.map(line).toList()),
          );

      pw.Widget entry(Object e) => e is int
          ? box(PdfColors.grey500, [gapText(e)])
          : box(PdfColor.fromInt(activityColor(e as DbRow).toARGB32()),
              [e['activity_name'] as String, '${e['start_time']} - ${e['end_time'] ?? '...'}']);

      pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => pw.FittedBox(
          fit: pw.BoxFit.contain,
          child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            for (final d in widget.dates)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 3),
                child: pw.Column(children: [
                  box(PdfColors.blueGrey900, [_header(d)]),
                  ..._entries(d).map(entry),
                ]),
              ),
          ]),
        ),
      ));
      await Printing.sharePdf(
          bytes: await pdf.save(),
          filename: 'emploi_du_temps_${DateTime.now().millisecondsSinceEpoch}.pdf');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? '', style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => _scale(1 / 1.3)),
          IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => _scale(1.3)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
        onPressed: _busy ? null : _download,
        icon: const Icon(Icons.download),
        label: Text(_busy ? 'Wait...' : 'Download PDF'),
      ),
      body: GestureDetector(
        onHorizontalDragUpdate: (_) {},
        child: InteractiveViewer(
          transformationController: _zoom,
          constrained: false,
          boundaryMargin: const EdgeInsets.all(80),
          minScale: 0.1,
          maxScale: 3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final d in widget.dates)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(children: [
                    _box(Colors.blueGrey.shade900, _header(d)),
                    for (final e in _entries(d))
                      if (e is int)
                        SizedBox(width: 150, child: Padding(padding: const EdgeInsets.only(bottom: 6), child: GapBox(e)))
                      else
                        _box(activityColor(e as DbRow),
                            '${e['activity_name']}\n${e['start_time']} - ${e['end_time'] ?? '...'}'),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
