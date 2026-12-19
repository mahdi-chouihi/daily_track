import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import 'popup.dart';

class AddOptionDialog extends StatefulWidget {
  const AddOptionDialog({super.key});
  @override
  State<AddOptionDialog> createState() => _AddOptionDialogState();
}

class _AddOptionDialogState extends State<AddOptionDialog> {
  final _name = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final error = await DatabaseHelper.instance.addOption(name);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => popup(context, 'New Option', [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: 'e.g. Reading', errorText: _error),
        ),
        const SizedBox(height: 20),
        Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: _add, child: const Text('Add'))),
      ]);
}
