import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../widgets/schedule_view.dart';

/// The last 7 filled days.
class ExportPage extends StatelessWidget {
  const ExportPage({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
        future: DatabaseHelper.instance.getActiveDates(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          if (snap.data!.isEmpty) return const Center(child: Text('Nothing to export yet.'));
          return ScheduleView(dates: snap.data!.take(7).toList().reversed.toList());
        },
      );
}
