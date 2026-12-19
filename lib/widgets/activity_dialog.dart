import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../database/database_helper.dart';
import 'popup.dart';

/// date == null: "Now". date set: "Past". existing set: edit.
class ActivityDialog extends StatefulWidget {
  const ActivityDialog({super.key, this.date, this.existing});
  final String? date;
  final DbRow? existing;
  @override
  State<ActivityDialog> createState() => _ActivityDialogState();
}

class _ActivityDialogState extends State<ActivityDialog> {
  final _name = TextEditingController();
  final _start = TextEditingController(text: '00:00');
  final _end = TextEditingController(text: '00:00');
  List<String> _options = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e['activity_name'] as String;
      _start.text = e['start_time'] as String;
      _end.text = e['end_time'] as String? ?? '00:00';
    }
    DatabaseHelper.instance.getOptions().then((rows) {
      if (mounted) setState(() => _options = rows.map((r) => r['activity_name'] as String).toList());
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _error = 'Enter an activity.');
    String? error;
    if (widget.date == null) {
      await DatabaseHelper.instance.startActivity(name);
    } else {
      final valid = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
      if (!valid.hasMatch(_start.text) || !valid.hasMatch(_end.text)) {
        return setState(() => _error = 'Invalid time (24h).');
      }
      final running = widget.existing != null && widget.existing!['end_time'] == null;
      error = await DatabaseHelper.instance.save(
        id: widget.existing?['id'] as int?,
        name: name,
        date: widget.date!,
        start: _start.text,
        end: running && _end.text == '00:00' ? null : _end.text,
      );
    }
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => _error = error);
    }
  }

  Widget _time(String label, TextEditingController c) => Expanded(
        child: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          inputFormatters: [TimeMask()],
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final title = widget.existing != null ? 'Update Activity' : widget.date == null ? 'Start Now' : 'Past Activity';
    return popup(context, title, [
      DropdownMenu<String>(
        controller: _name,
        expandedInsets: EdgeInsets.zero,
        requestFocusOnTap: true,
        enableFilter: true,
        menuHeight: 200,
        hintText: 'Select or type...',
        dropdownMenuEntries: [for (final o in _options) DropdownMenuEntry(value: o, label: o)],
      ),
      if (widget.date != null) ...[
        const SizedBox(height: 16),
        Row(children: [_time('Start', _start), const SizedBox(width: 12), _time('End', _end)]),
      ],
      if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
      const SizedBox(height: 20),
      Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: _save, child: const Text('Save'))),
    ]);
  }
}

/// Digits push in from the right: 00:00 -> 00:01 -> 00:10 -> 01:00 -> 10:00
class TimeMask extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 4) d = d.substring(d.length - 4);
    d = d.padLeft(4, '0');
    return TextEditingValue(
      text: '${d.substring(0, 2)}:${d.substring(2)}',
      selection: const TextSelection.collapsed(offset: 5),
    );
  }
}
