import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'courses_page.dart';
import 'firebase_options.dart';
import 'firestore_rest.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Manager',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomePage(),
    );
  }
}

/// Bottom navigation between the two collections: students and courses.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [StudentsPage(), CoursesPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Students',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Courses',
          ),
        ],
      ),
    );
  }
}

class StudentsPage extends StatefulWidget {
  const StudentsPage({super.key});

  @override
  State<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends State<StudentsPage> {
  final students = FirebaseFirestore.instance.collection('students');
  final searchCtrl = TextEditingController();

  int? semesterFilter; // null = all semesters
  late Stream<QuerySnapshot<Map<String, dynamic>>> stream = buildStream();

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  // ---------- READ ----------
  // With a semester chosen, Firestore does the filtering (Task 4).
  // The filtered query is sorted in Dart, so no composite index is needed.
  Stream<QuerySnapshot<Map<String, dynamic>>> buildStream() {
    final semester = semesterFilter;
    if (semester == null) return students.orderBy('name').snapshots();
    return students.where('semester', isEqualTo: semester).snapshots();
  }

  void chooseSemester(int? semester) {
    setState(() {
      semesterFilter = semester;
      stream = buildStream();
    });
  }

  // ---------- CREATE ----------
  Future<void> createStudent() async {
    final data = await showStudentForm(context);
    if (data == null) return;
    await run(
      () => students.add({...data, 'createdAt': FieldValue.serverTimestamp()}),
      '${data['name']} created',
    );
  }

  // ---------- UPDATE ----------
  Future<void> updateStudent(String id, Map<String, dynamic> current) async {
    final data = await showStudentForm(context, current: current);
    if (data == null) return;
    await run(() => students.doc(id).update(data), '${data['name']} updated');
  }

  // ---------- DELETE ----------
  Future<void> deleteStudent(String id, String name) async {
    if (!await confirmDelete(context, name)) return;
    await run(() => students.doc(id).delete(), '$name deleted');
  }

  // ---------- READ through the REST API (Part 8) ----------
  Future<void> readWithRest() async {
    try {
      final list = await getStudentsRest();
      debugPrint(list.toString());
      showMessage('REST returned ${list.length} students');
    } catch (e) {
      showMessage('REST error: $e');
    }
  }

  Future<void> run(Future<void> Function() action, String success) async {
    try {
      await action();
      showMessage(success);
    } catch (e) {
      showMessage('Error: $e');
    }
  }

  void showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final docs = [...?snapshot.data?.docs]..sort((a, b) =>
            '${a.data()['name']}'.toLowerCase().compareTo(
                '${b.data()['name']}'.toLowerCase()));
        final search = searchCtrl.text.trim().toLowerCase();
        final visible = docs
            .where((d) => '${d.data()['name']}'.toLowerCase().contains(search))
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text('Students (${visible.length})'),
            actions: [
              IconButton(
                tooltip: 'Read with the REST API',
                icon: const Icon(Icons.cloud_download_outlined),
                onPressed: readWithRest,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'createStudent',
            onPressed: createStudent,
            icon: const Icon(Icons.person_add),
            label: const Text('Create'),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  controller: searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search by name',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: search.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(searchCtrl.clear),
                          ),
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final s in <int?>[null, 1, 2, 3, 4, 5, 6, 7, 8])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(s == null ? 'All' : 'Sem $s'),
                          selected: semesterFilter == s,
                          onSelected: (_) => chooseSemester(s),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(child: buildList(snapshot, visible)),
            ],
          ),
        );
      },
    );
  }

  Widget buildList(
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> visible,
  ) {
    if (snapshot.hasError) {
      return EmptyState(Icons.error_outline, 'Error: ${snapshot.error}');
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (visible.isEmpty) {
      return const EmptyState(Icons.person_search, 'No students found');
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final doc = visible[index];
        final s = doc.data();
        final name = '${s['name'] ?? ''}';
        return RecordCard(
          badge: name.isEmpty ? '?' : name[0].toUpperCase(),
          title: name,
          subtitle: '${s['email'] ?? ''}',
          tags: [
            'Semester ${s['semester'] ?? '-'}',
            if ('${s['department'] ?? ''}'.isNotEmpty) '${s['department']}',
          ],
          onUpdate: () => updateStudent(doc.id, s),
          onDelete: () => deleteStudent(doc.id, name),
        );
      },
    );
  }
}

/// Opens the student form. Returns the entered fields, or null if cancelled.
Future<Map<String, dynamic>?> showStudentForm(
  BuildContext context, {
  Map<String, dynamic>? current,
}) {
  return showRecordForm(
    context,
    title: current == null ? 'Create student' : 'Update student',
    action: current == null ? 'Create' : 'Update',
    current: current,
    fields: [
      FormFieldSpec('name', 'Name', Icons.person_outline, validator: notEmpty),
      FormFieldSpec(
        'email',
        'Email',
        Icons.mail_outline,
        keyboard: TextInputType.emailAddress,
        validator: (v) =>
            RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)
                ? null
                : 'Enter a valid email',
      ),
      FormFieldSpec('department', 'Department', Icons.apartment,
          validator: notEmpty),
      FormFieldSpec(
        'semester',
        'Semester',
        Icons.calendar_today_outlined,
        isNumber: true,
        validator: (v) => numberBetween(v, 1, 8),
      ),
    ],
  );
}
