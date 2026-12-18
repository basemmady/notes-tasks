import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

late SharedPreferences prefs;

String newId() => DateTime.now().microsecondsSinceEpoch.toString();

class Box {
  final String key;
  final ValueNotifier<List<Map<String, dynamic>>> items = ValueNotifier([]);
  Box(this.key);

  void load() {
    final s = prefs.getString(key) ?? '[]';
    items.value = (jsonDecode(s) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  void set(List<Map<String, dynamic>> v) {
    items.value = v;
    prefs.setString(key, jsonEncode(v));
  }
}

final notes = Box('notes');
final tasks = Box('tasks');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  notes.load();
  tasks.load();
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
    builder: (c, child) =>
        Directionality(textDirection: TextDirection.rtl, child: child!),
    home: const Home(),
  ));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tab == 0 ? 'الملاحظات' : 'المهام')),
      body: tab == 0 ? const NotesPage() : const TasksPage(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (tab == 0) {
            editNote(context, null);
          } else {
            addTask(context);
          }
        },
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.note_alt_outlined), label: 'الملاحظات'),
          NavigationDestination(
              icon: Icon(Icons.check_circle_outline), label: 'المهام'),
        ],
      ),
    );
  }
}

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Map<String, dynamic>>>(
      valueListenable: notes.items,
      builder: (context, list, _) {
        if (list.isEmpty) {
          return const Center(child: Text('لا توجد ملاحظات بعد'));
        }
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, i) {
            final n = list[i];
            return Dismissible(
              key: ValueKey(n['id']),
              onDismissed: (_) => notes
                  .set(list.where((e) => e['id'] != n['id']).toList()),
              child: ListTile(
                title: Text('${n['title']}'),
                subtitle: Text('${n['body']}',
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () => editNote(context, n),
              ),
            );
          },
        );
      },
    );
  }
}

Future<void> editNote(BuildContext context, Map<String, dynamic>? n) async {
  final t = TextEditingController(text: n == null ? '' : '${n['title']}');
  final b = TextEditingController(text: n == null ? '' : '${n['body']}');
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (ctx) => Scaffold(
        appBar: AppBar(
          title: Text(n == null ? 'ملاحظة جديدة' : 'تعديل'),
          actions: [
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: () {
                final list =
                    List<Map<String, dynamic>>.from(notes.items.value);
                if (n == null) {
                  list.insert(
                      0, {'id': newId(), 'title': t.text, 'body': b.text});
                } else {
                  final i = list.indexWhere((e) => e['id'] == n['id']);
                  if (i >= 0) {
                    list[i] = {'id': n['id'], 'title': t.text, 'body': b.text};
                  }
                }
                notes.set(list);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                controller: t,
                decoration: const InputDecoration(hintText: 'العنوان'),
              ),
              Expanded(
                child: TextField(
                  controller: b,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(hintText: 'اكتب ملاحظتك'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Map<String, dynamic>>>(
      valueListenable: tasks.items,
      builder: (context, list, _) {
        if (list.isEmpty) {
          return const Center(child: Text('لا توجد مهام بعد'));
        }
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, i) {
            final t = list[i];
            final done = t['done'] == true;
            return Dismissible(
              key: ValueKey(t['id']),
              onDismissed: (_) => tasks
                  .set(list.where((e) => e['id'] != t['id']).toList()),
              child: CheckboxListTile(
                value: done,
                onChanged: (v) {
                  final copy = List<Map<String, dynamic>>.from(list);
                  copy[i] = {'id': t['id'], 'title': t['title'], 'done': v == true};
                  tasks.set(copy);
                },
                title: Text(
                  '${t['title']}',
                  style: TextStyle(
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

Future<void> addTask(BuildContext context) async {
  final c = TextEditingController();
  final text = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('مهمة جديدة'),
      content: TextField(controller: c, autofocus: true),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('إضافة')),
      ],
    ),
  );
  if (text != null && text.isNotEmpty) {
    final list = List<Map<String, dynamic>>.from(tasks.items.value);
    list.insert(0, {'id': newId(), 'title': text, 'done': false});
    tasks.set(list);
  }
}
