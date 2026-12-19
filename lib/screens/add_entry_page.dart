import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../widgets/activity_dialog.dart';
import '../widgets/schedule_view.dart';

class AddEntryPage extends StatefulWidget {
  const AddEntryPage({super.key});
  @override
  State<AddEntryPage> createState() => _AddEntryPageState();
}

class _AddEntryPageState extends State<AddEntryPage> {
  final db = DatabaseHelper.instance;
  DateTime _date = DateTime.now();
  List<DbRow> _items = [];

  @override
  void initState() {
    super.initState();
    DatabaseHelper.optionsChanged.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    DatabaseHelper.optionsChanged.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final data = await db.getByDate(dbDate(_date));
    if (mounted) setState(() => _items = data);
  }

  Future<void> _then(Future<Object?> action) async {
    await action;
    await _load();
  }

  Future<void> _open({String? date, DbRow? existing}) => _then(showDialog(
      context: context, builder: (_) => ActivityDialog(date: date, existing: existing)));

  Future<void> _pickDate() async {
    final d = await showDatePicker(
        context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now());
    if (d == null) return;
    _date = d;
    await _load();
  }

  Widget _icon(IconData icon, VoidCallback onTap) => IconButton(
      visualDensity: VisualDensity.compact, icon: Icon(icon, color: Colors.white), onPressed: onTap);

  Widget _card(DbRow a) {
    final running = a['end_time'] == null;
    return Card(
      color: activityColor(a),
      child: ListTile(
        textColor: Colors.white,
        title: Text(a['activity_name'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${a['start_time']} - ${a['end_time'] ?? '--:--'}'),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          _icon(Icons.edit, () => _open(date: a['date'] as String, existing: a)),
          if (running) _icon(Icons.stop_circle, () => _then(db.stopCurrent())),
          _icon(Icons.delete_outline, () => _then(db.deleteActivity(a['id'] as int))),
        ]),
      ),
    );
  }

  Widget _button(IconData icon, String label, Color color, VoidCallback onTap) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: color,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: onTap,
            child: Column(children: [Icon(icon), Text(label)]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final today = dbDate(_date) == dbDate(DateTime.now());
    final children = <Widget>[];
    var previousEnd = 480; // gaps are counted from 08:00
    for (final a in _items) {
      final gap = minutes(a['start_time'] as String) - previousEnd;
      if (gap >= 60) children.add(GapBox(gap, height: 72));
      children.add(_card(a));
      previousEnd = minutes(a['end_time'] as String? ?? dbTime(DateTime.now()));
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today),
            label: Text(today ? 'Today' : DateFormat('dd MMMM yyyy', 'fr_FR').format(_date)),
          ),
          Text(DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(_date),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Expanded(
            child: children.isEmpty
                ? const Center(child: Text('No activities yet.'))
                : ListView(children: children),
          ),
          Row(children: [
            if (today) ...[
              _button(Icons.smartphone, 'Phone', Colors.red, () => _then(db.startActivity('Phone'))),
              _button(Icons.schedule, 'Now', Colors.blue, () => _open()),
            ],
            _button(Icons.history, 'Past', Colors.blueGrey, () => _open(date: dbDate(_date))),
          ]),
        ]),
      ),
    );
  }
}
