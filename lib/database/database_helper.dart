import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

typedef DbRow = Map<String, Object?>;

String two(int n) => n.toString().padLeft(2, '0');
String dbDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
String dbTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
int minutes(String t) => int.parse(t.substring(0, 2)) * 60 + int.parse(t.substring(3));

class DatabaseHelper {
  DatabaseHelper._();
  static final instance = DatabaseHelper._();
  static final optionsChanged = ValueNotifier<int>(0);
  Future<Database>? _db;
  Future<Database> get database => _db ??= _open();

  Future<Database> _open() async {
    return openDatabase(join(await getDatabasesPath(), 'daily_journal.db'),
        version: 1, onCreate: (db, v) async {
      await db.execute('CREATE TABLE options (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'activity_name TEXT UNIQUE NOT NULL, color_value INTEGER NOT NULL)');
      await db.execute('CREATE TABLE activities (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'activity_name TEXT NOT NULL, start_time TEXT NOT NULL, end_time TEXT, date TEXT NOT NULL)');
      await db.insert('options', {'activity_name': 'Phone', 'color_value': 0xFFD32F2F});
    });
  }

  Future<List<DbRow>> getOptions() async =>
      (await database).query('options', orderBy: 'activity_name');

  /// Returns an error message, or null on success.
  Future<String?> addOption(String name) async {
    const palette = [0xFF7B1FA2, 0xFF0097A7, 0xFFC2185B, 0xFF303F9F, 0xFF00796B, 0xFF5D4037,
      0xFF455A64, 0xFFE65100, 0xFF006064, 0xFF1976D2, 0xFF880E4F, 0xFF4A148C];
    final all = await getOptions();
    if (all.any((o) => (o['activity_name'] as String).toLowerCase() == name.toLowerCase())) {
      return 'This option already exists.';
    }
    if (all.length >= 12) return 'Limit reached: 12 options.';
    final used = all.map((o) => o['color_value']).toSet();
    final color = palette.firstWhere((c) => !used.contains(c));
    await (await database).insert('options', {'activity_name': name, 'color_value': color});
    optionsChanged.value++;
    return null;
  }

  Future<void> deleteOption(int id) async {
    await (await database).delete('options', where: 'id = ?', whereArgs: [id]);
    optionsChanged.value++;
  }

  Future<List<DbRow>> getByDate(String date) async => (await database).rawQuery(
      'SELECT a.*, o.color_value FROM activities a LEFT JOIN options o '
      'ON a.activity_name = o.activity_name WHERE a.date = ? ORDER BY a.start_time', [date]);

  Future<List<String>> getActiveDates() async {
    final rows = await (await database)
        .rawQuery('SELECT DISTINCT date FROM activities ORDER BY date DESC');
    return rows.map((r) => r['date'] as String).toList();
  }

  Future<void> stopCurrent() async {
    await (await database).update('activities', {'end_time': dbTime(DateTime.now())},
        where: 'end_time IS NULL');
  }

  Future<void> startActivity(String name) async {
    await stopCurrent();
    final now = DateTime.now();
    await (await database).insert('activities',
        {'activity_name': name, 'date': dbDate(now), 'start_time': dbTime(now)});
  }

  /// Adds (id == null) or edits an activity. end == null means still running.
  Future<String?> save({int? id, required String name, required String date,
      required String start, String? end}) async {
    final now = DateTime.now();
    final limit = date == dbDate(now) ? dbTime(now) : '24:00';
    if (end != null && start.compareTo(end) >= 0) return 'Start must be before end.';
    if (start.compareTo(limit) > 0 || (end ?? start).compareTo(limit) > 0) {
      return 'You cannot log time in the future.';
    }
    for (final a in await getByDate(date)) {
      if (a['id'] == id) continue;
      final s = a['start_time'] as String;
      final e = a['end_time'] as String? ?? limit;
      if (start.compareTo(e) < 0 && (end ?? limit).compareTo(s) > 0) {
        return 'Conflicts with ${a['activity_name']} ($s - ${a['end_time'] ?? 'now'})';
      }
    }
    final row = {'activity_name': name, 'date': date, 'start_time': start, 'end_time': end};
    final db = await database;
    if (id == null) {
      await db.insert('activities', row);
    } else {
      await db.update('activities', row, where: 'id = ?', whereArgs: [id]);
    }
    return null;
  }

  Future<void> deleteActivity(int id) async {
    await (await database).delete('activities', where: 'id = ?', whereArgs: [id]);
  }
}
