import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

late SharedPreferences prefs;

String newId() => DateTime.now().microsecondsSinceEpoch.toString();

// ---------- الألوان والخطوط ----------
const List<Color?> noteBgs = [
  null,
  Color(0xFFFFF9C4),
  Color(0xFFFFCDD2),
  Color(0xFFC8E6C9),
  Color(0xFFBBDEFB),
  Color(0xFFE1BEE7),
  Color(0xFFFFE0B2),
  Color(0xFFB2DFDB),
  Color(0xFF455A64),
  Color(0xFF212121),
];

const List<Color?> textColors = [
  null,
  Color(0xFF000000),
  Color(0xFFD32F2F),
  Color(0xFF1976D2),
  Color(0xFF388E3C),
  Color(0xFF7B1FA2),
  Color(0xFFF57C00),
  Color(0xFF00796B),
  Color(0xFF5D4037),
  Color(0xFFFFFFFF),
];

const List<Color?> pageBgs = [
  null,
  Color(0xFFFFFDE7),
  Color(0xFFE8F5E9),
  Color(0xFFE3F2FD),
  Color(0xFFFCE4EC),
  Color(0xFFF3E5F5),
  Color(0xFFECEFF1),
  Color(0xFF1A237E),
  Color(0xFF121212),
];

const List<Color> seeds = [
  Colors.teal,
  Colors.blue,
  Colors.indigo,
  Colors.purple,
  Colors.pink,
  Colors.red,
  Colors.orange,
  Colors.green,
  Colors.brown,
  Colors.blueGrey,
];

const List<String> fontNames = [
  'عادي',
  'سيريف',
  'أحادي',
  'يدوي',
  'مضغوط',
  'كاجوال',
];

const List<String> fontFamilies = [
  '',
  'serif',
  'monospace',
  'cursive',
  'sans-serif-condensed',
  'casual',
];

// ---------- الإعدادات ----------
late final ValueNotifier<int> modeN;
late final ValueNotifier<int> seedN;
late final ValueNotifier<int> pageN;
late final ValueNotifier<int> sizeN;

ValueNotifier<int> prefNotifier(String k, int d) {
  final n = ValueNotifier<int>(prefs.getInt(k) ?? d);
  n.addListener(() => prefs.setInt(k, n.value));
  return n;
}

// ---------- التخزين ----------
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

int gi(Map<String, dynamic> n, String k, int d) {
  final v = n[k];
  return v is int ? v : d;
}

TextStyle noteStyle(Map<String, dynamic> n) {
  final bg = noteBgs[gi(n, 'bg', 0)];
  Color? tc = textColors[gi(n, 'tc', 0)];
  if (tc == null && bg != null) {
    tc = bg.computeLuminance() > 0.5
        ? const Color(0xFF212121)
        : const Color(0xFFFFFFFF);
  }
  final fam = fontFamilies[gi(n, 'ff', 0)];
  return TextStyle(
    fontSize: gi(n, 'fs', sizeN.value).toDouble(),
    color: tc,
    fontFamily: fam.isEmpty ? null : fam,
    fontWeight: gi(n, 'b', 0) == 1 ? FontWeight.bold : FontWeight.normal,
    fontStyle: gi(n, 'i', 0) == 1 ? FontStyle.italic : FontStyle.normal,
  );
}

TextAlign noteAlign(Map<String, dynamic> n) {
  const list = [
    TextAlign.right,
    TextAlign.center,
    TextAlign.left,
    TextAlign.justify,
  ];
  return list[gi(n, 'al', 0)];
}

void removeItem(BuildContext context, Box box, String id) {
  final before = List<Map<String, dynamic>>.from(box.items.value);
  box.set(before.where((e) => '${e['id']}' != id).toList());
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: const Text('تم الحذف'),
      action: SnackBarAction(label: 'تراجع', onPressed: () => box.set(before)),
    ),
  );
}

Widget dot(Color? c, bool sel, VoidCallback onTap) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: 36,
      height: 36,
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c,
        shape: BoxShape.circle,
        border: Border.all(
          width: sel ? 3 : 1,
          color: sel ? Colors.blue : Colors.grey,
        ),
      ),
      child: c == null ? const Icon(Icons.block, size: 18) : null,
    ),
  );
}

// ---------- التطبيق ----------
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  modeN = prefNotifier('s_mode', 0);
  seedN = prefNotifier('s_seed', 0);
  pageN = prefNotifier('s_page', 0);
  sizeN = prefNotifier('s_size', 18);
  notes.load();
  tasks.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([modeN, seedN, pageN, sizeN]),
      builder: (context, _) {
        final pageBg = pageBgs[pageN.value];
        ThemeMode tm;
        if (pageBg != null) {
          tm = pageBg.computeLuminance() > 0.5
              ? ThemeMode.light
              : ThemeMode.dark;
        } else {
          const modes = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];
          tm = modes[modeN.value];
        }
        ThemeData mk(Brightness b) {
          return ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seeds[seedN.value],
              brightness: b,
            ),
            scaffoldBackgroundColor: pageBg,
            appBarTheme: AppBarTheme(backgroundColor: pageBg),
            navigationBarTheme: NavigationBarThemeData(backgroundColor: pageBg),
          );
        }

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'ملاحظاتي ومهامي',
          theme: mk(Brightness.light),
          darkTheme: mk(Brightness.dark),
          themeMode: tm,
          builder: (c, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
          home: const Home(),
        );
      },
    );
  }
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
      appBar: AppBar(
        title: Text(tab == 0 ? 'الملاحظات' : 'المهام'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: tab == 0 ? const NotesPage() : const TasksPage(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (tab == 0) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NoteEditor()),
            );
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

// ---------- الملاحظات ----------
class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([notes.items, sizeN]),
      builder: (context, _) {
        final list = notes.items.value;
        if (list.isEmpty) {
          return const Center(
            child: Text('لا توجد ملاحظات بعد\nاضغط + للإضافة',
                textAlign: TextAlign.center),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: list.length,
          itemBuilder: (context, i) {
            final n = list[i];
            final bg = noteBgs[gi(n, 'bg', 0)];
            final st = noteStyle(n);
            final title = '${n['title']}';
            final body = '${n['body']}';
            return Dismissible(
              key: ValueKey(n['id']),
              onDismissed: (_) => removeItem(context, notes, '${n['id']}'),
              child: Card(
                color: bg,
                child: InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NoteEditor(note: n)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (title.isNotEmpty)
                          Text(
                            title,
                            textAlign: noteAlign(n),
                            style: st.copyWith(
                              fontSize: (st.fontSize ?? 18) + 2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        if (body.isNotEmpty)
                          Text(
                            body,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            textAlign: noteAlign(n),
                            style: st,
                          ),
                      ],
                    ),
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

class NoteEditor extends StatefulWidget {
  final Map<String, dynamic>? note;
  const NoteEditor({super.key, this.note});
  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late Map<String, dynamic> d;
  late TextEditingController t;
  late TextEditingController b;

  @override
  void initState() {
    super.initState();
    d = Map<String, dynamic>.from(
        widget.note ?? {'id': newId(), 'title': '', 'body': ''});
    t = TextEditingController(text: '${d['title']}');
    b = TextEditingController(text: '${d['body']}');
  }

  @override
  void dispose() {
    t.dispose();
    b.dispose();
    super.dispose();
  }

  void persist() {
    d['title'] = t.text;
    d['body'] = b.text;
    final list = List<Map<String, dynamic>>.from(notes.items.value);
    final i = list.indexWhere((e) => e['id'] == d['id']);
    final empty = t.text.trim().isEmpty && b.text.trim().isEmpty;
    if (i >= 0) {
      list[i] = Map<String, dynamic>.from(d);
    } else if (!empty) {
      list.insert(0, Map<String, dynamic>.from(d));
    } else {
      return;
    }
    notes.set(list);
  }

  void upd(String k, int v) {
    setState(() => d[k] = v);
    persist();
  }

  Widget toggle(IconData icon, bool sel, VoidCallback f) {
    return sel
        ? IconButton.filledTonal(icon: Icon(icon), onPressed: f)
        : IconButton(icon: Icon(icon), onPressed: f);
  }

  Widget colorRow(List<Color?> colors, String key) {
    final cur = gi(d, key, 0);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < colors.length; i++)
            dot(colors[i], cur == i, () => upd(key, i)),
        ],
      ),
    );
  }

  Widget toolbar() {
    final fs = gi(d, 'fs', sizeN.value).clamp(12, 40);
    final al = gi(d, 'al', 0);
    return Material(
      elevation: 8,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 260),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    toggle(Icons.format_bold, gi(d, 'b', 0) == 1,
                        () => upd('b', gi(d, 'b', 0) == 1 ? 0 : 1)),
                    toggle(Icons.format_italic, gi(d, 'i', 0) == 1,
                        () => upd('i', gi(d, 'i', 0) == 1 ? 0 : 1)),
                    const SizedBox(width: 8),
                    toggle(Icons.format_align_right, al == 0,
                        () => upd('al', 0)),
                    toggle(Icons.format_align_center, al == 1,
                        () => upd('al', 1)),
                    toggle(Icons.format_align_left, al == 2,
                        () => upd('al', 2)),
                    toggle(Icons.format_align_justify, al == 3,
                        () => upd('al', 3)),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.format_size),
                    Expanded(
                      child: Slider(
                        min: 12,
                        max: 40,
                        divisions: 28,
                        value: fs.toDouble(),
                        label: '$fs',
                        onChanged: (v) => upd('fs', v.round()),
                      ),
                    ),
                    Text('$fs'),
                  ],
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < fontNames.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            label: Text(fontNames[i]),
                            selected: gi(d, 'ff', 0) == i,
                            onSelected: (_) => upd('ff', i),
                          ),
                        ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 8, right: 4),
                  child: Text('لون الخط'),
                ),
                colorRow(textColors, 'tc'),
                const Padding(
                  padding: EdgeInsets.only(top: 4, right: 4),
                  child: Text('لون الخلفية'),
                ),
                colorRow(noteBgs, 'bg'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = noteBgs[gi(d, 'bg', 0)];
    final st = noteStyle(d);
    final al = noteAlign(d);
    Color? fg;
    if (bg != null) {
      fg = bg.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;
    }
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: fg,
        title: Text(widget.note == null ? 'ملاحظة جديدة' : 'تعديل الملاحظة'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  TextField(
                    controller: t,
                    onChanged: (_) => persist(),
                    textAlign: al,
                    style: st.copyWith(
                      fontSize: (st.fontSize ?? 18) + 4,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'العنوان',
                      border: InputBorder.none,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: b,
                      onChanged: (_) => persist(),
                      textAlign: al,
                      style: st,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: const InputDecoration(
                        hintText: 'اكتب ملاحظتك...',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          toolbar(),
        ],
      ),
    );
  }
}

// ---------- المهام ----------
class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([tasks.items, sizeN]),
      builder: (context, _) {
        final list = tasks.items.value;
        if (list.isEmpty) {
          return const Center(
            child: Text('لا توجد مهام بعد\nاضغط + للإضافة',
                textAlign: TextAlign.center),
          );
        }
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, i) {
            final t = list[i];
            final done = t['done'] == true;
            return Dismissible(
              key: ValueKey(t['id']),
              onDismissed: (_) => removeItem(context, tasks, '${t['id']}'),
              child: CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                value: done,
                onChanged: (v) {
                  final copy = List<Map<String, dynamic>>.from(list);
                  copy[i] = {
                    'id': t['id'],
                    'title': t['title'],
                    'done': v == true,
                  };
                  tasks.set(copy);
                },
                title: Text(
                  '${t['title']}',
                  style: TextStyle(
                    fontSize: sizeN.value.toDouble(),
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

// ---------- الإعدادات ----------
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  void setN(ValueNotifier<int> n, int v) {
    n.value = v;
    setState(() {});
  }

  Widget section(String t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(
        t,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    );
  }

  Widget colors(List<Color?> list, ValueNotifier<int> n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Wrap(
        children: [
          for (var i = 0; i < list.length; i++)
            dot(list[i], n.value == i, () => setN(n, i)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        children: [
          section('المظهر'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment<int>(value: 0, label: Text('تلقائي')),
                ButtonSegment<int>(value: 1, label: Text('فاتح')),
                ButtonSegment<int>(value: 2, label: Text('داكن')),
              ],
              selected: {modeN.value},
              onSelectionChanged: (s) => setN(modeN, s.first),
            ),
          ),
          section('لون التطبيق'),
          colors(seeds, seedN),
          section('خلفية التطبيق'),
          colors(pageBgs, pageN),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Text(
              'اختيار خلفية يغيّر المظهر (فاتح/داكن) تلقائيًا حسب لونها.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          section('حجم الخط الافتراضي'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Slider(
                    min: 12,
                    max: 32,
                    divisions: 20,
                    value: sizeN.value.toDouble().clamp(12, 32),
                    label: '${sizeN.value}',
                    onChanged: (v) => setN(sizeN, v.round()),
                  ),
                ),
                Text('${sizeN.value}'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'معاينة حجم الخط',
              style: TextStyle(fontSize: sizeN.value.toDouble()),
            ),
          ),
        ],
      ),
    );
  }
}
