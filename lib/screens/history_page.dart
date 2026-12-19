import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../widgets/schedule_view.dart';

/// Gallery: one card per block of 7 filled days, newest first.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  String _range(List<String> week) {
    final first = DateFormat('d MMM', 'fr_FR').format(DateTime.parse(week.last));
    final last = DateFormat('d MMM yyyy', 'fr_FR').format(DateTime.parse(week.first));
    return week.length == 1 ? last : '$first - $last';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
        future: DatabaseHelper.instance.getActiveDates(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final dates = snap.data!;
          if (dates.isEmpty) return const Center(child: Text('No history logged yet.'));
          return GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.all(12),
            children: [
              for (var i = 0; i < dates.length; i += 7)
                _tile(context, dates.skip(i).take(7).toList()),
            ],
          );
        },
      );

  Widget _tile(BuildContext context, List<String> week) => Card(
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ScheduleView(dates: week.reversed.toList(), title: _range(week)),
            ),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.calendar_month, size: 40, color: Colors.blue),
            const SizedBox(height: 12),
            Text(_range(week), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${week.length} days'),
          ]),
        ),
      );
}
