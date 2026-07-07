import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'student.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseHelper.instance.database;

  runApp(const RecordsApp());
}

class RecordsApp extends StatelessWidget {
  const RecordsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Records',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color.fromARGB(255, 0, 96, 50),
        useMaterial3: true,
      ),
      home: const StudentListPage(),
    );
  }
}

class StudentListPage extends StatefulWidget {
  const StudentListPage({super.key});

  @override
  State<StudentListPage> createState() => _StudentListPageState();
}

class _StudentListPageState extends State<StudentListPage> {
  final _dbh = DatabaseHelper.instance;

  List<Student> _students = [];
  bool _loading = true;

  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  // ---------------- LOAD DATA ----------------
  Future<void> _refresh() async {
    final data = await _dbh.allStudents();
    if (!mounted) return;

    setState(() {
      _students = data;
      _loading = false;
    });
  }

  // ---------------- SEARCH ----------------
  Future<void> _search(String term) async {
    if (term.isEmpty) {
      _refresh();
      return;
    }

    final results = await _dbh.searchStudents(term);

    setState(() {
      _students = results;
    });
  }

  // ---------------- STATS ----------------
  Future<void> _showStats() async {
    final data = await _dbh.levelStats();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Students per Level"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: data.map((row) {
            return Text("Level ${row['level']} : ${row['n']}");
          }).toList(),
        ),
      ),
    );
  }

  // ---------------- FORM (ADD / EDIT) ----------------
  Future<void> _openForm({Student? existing}) async {
    final indexCtrl = TextEditingController(text: existing?.indexNo ?? '');
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final progCtrl = TextEditingController(text: existing?.programme ?? '');
    final levelCtrl = TextEditingController(
      text: existing?.level.toString() ?? '100',
    );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              existing == null ? 'Add Student' : 'Edit Student',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            TextField(
              controller: indexCtrl,
              decoration: const InputDecoration(labelText: 'Index number'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            TextField(
              controller: progCtrl,
              decoration: const InputDecoration(labelText: 'Programme'),
            ),
            TextField(
              controller: levelCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Level'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                final student = Student(
                  id: existing?.id,
                  indexNo: indexCtrl.text.trim(),
                  fullName: nameCtrl.text.trim(),
                  programme: progCtrl.text.trim(),
                  level: int.tryParse(levelCtrl.text) ?? 100,
                );

                if (existing == null) {
                  await _dbh.insertStudent(student);
                } else {
                  await _dbh.updateStudent(student);
                }

                if (ctx.mounted) Navigator.pop(ctx);
                _refresh();
              },
              child: Text(existing == null ? 'Save' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- DELETE ----------------
  Future<void> _confirmDelete(Student s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${s.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _dbh.deleteStudent(s.id!);
      _refresh();
    }
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Records'),
        actions: [
          IconButton(icon: const Icon(Icons.bar_chart), onPressed: _showStats),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Search students',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: _search,
                  ),
                ),
                Expanded(
                  child: _students.isEmpty
                      ? const Center(child: Text('No students yet — tap +'))
                      : ListView.builder(
                          itemCount: _students.length,
                          itemBuilder: (context, i) {
                            final s = _students[i];
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text('${s.level ~/ 100}'),
                              ),
                              title: Text(s.fullName),
                              subtitle: Text('${s.indexNo} · ${s.programme}'),
                              onTap: () => _openForm(existing: s),
                              onLongPress: () => _confirmDelete(s),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
