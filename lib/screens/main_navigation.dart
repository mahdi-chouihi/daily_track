import 'package:flutter/material.dart';
import '../widgets/add_option_dialog.dart';
import '../widgets/delete_option_dialog.dart';
import 'add_entry_page.dart';
import 'export_page.dart';
import 'history_page.dart';

class MainNavigationScreen extends StatelessWidget {
  const MainNavigationScreen({super.key});

  Widget _item(BuildContext context, IconData icon, String label, Color color, Widget dialog) => Card(
        color: color.withValues(alpha: 0.1),
        elevation: 0,
        child: ListTile(
          leading: Icon(icon, color: color),
          title: Text(label),
          onTap: () {
            final navigator = Navigator.of(context);
            navigator.pop();
            showDialog(context: navigator.context, builder: (_) => dialog);
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.add_circle_outline), text: 'Add Entry'),
            Tab(icon: Icon(Icons.picture_as_pdf), text: 'Export PDF'),
            Tab(icon: Icon(Icons.calendar_month), text: 'History'),
          ]),
        ),
        drawer: Builder(
          builder: (context) => Drawer(
            child: SafeArea(
              child: ListView(padding: const EdgeInsets.all(16), children: [
                _item(context, Icons.add_circle, 'Add to options', Colors.blue, const AddOptionDialog()),
                _item(context, Icons.delete_sweep, 'Delete options', Colors.red, const DeleteOptionDialog()),
              ]),
            ),
          ),
        ),
        body: const TabBarView(children: [AddEntryPage(), ExportPage(), HistoryPage()]),
      ),
    );
  }
}
