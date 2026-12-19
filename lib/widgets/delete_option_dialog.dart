import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import 'popup.dart';

class DeleteOptionDialog extends StatefulWidget {
  const DeleteOptionDialog({super.key});
  @override
  State<DeleteOptionDialog> createState() => _DeleteOptionDialogState();
}

class _DeleteOptionDialogState extends State<DeleteOptionDialog> {
  List<DbRow> _options = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await DatabaseHelper.instance.getOptions();
    if (mounted) setState(() => _options = data);
  }

  @override
  Widget build(BuildContext context) => popup(context, 'Delete options', [
        for (final o in _options)
          if (o['activity_name'] != 'Phone')
            Card(
              color: Color(o['color_value'] as int),
              child: ListTile(
                textColor: Colors.white,
                title: Text(o['activity_name'] as String),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.white),
                  onPressed: () async {
                    await DatabaseHelper.instance.deleteOption(o['id'] as int);
                    await _load();
                  },
                ),
              ),
            ),
      ]);
}
