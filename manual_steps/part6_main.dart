import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';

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
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: StudentsPage(),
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

  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final semesterCtrl = TextEditingController();

  String? editingId; // null = adding, otherwise = editing this document

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    semesterCtrl.dispose();
    super.dispose();
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------- CREATE ----------
  Future<void> addStudent() async {

    if (nameCtrl.text.trim().isEmpty) {
      showMessage('Name is required');
      return;
    }
    try {
      await students.add({
        'name': nameCtrl.text.trim(),
        'email': emailCtrl.text.trim(),
        'semester': int.tryParse(semesterCtrl.text),
        'createdAt': FieldValue.serverTimestamp(),
      });
      clearForm();
    } catch (e) {
      showMessage('Error: $e');
    }
  }

  // ---------- UPDATE ----------
  Future<void> updateStudent() async {
    try {
      await students.doc(editingId).update({
        'name': nameCtrl.text.trim(),
        'email': emailCtrl.text.trim(),
        'semester': int.tryParse(semesterCtrl.text),
      });
      clearForm();
    } catch (e) {
      showMessage('Error: $e');
    }
  }

  // ---------- DELETE ----------
  Future<void> deleteStudent(String id) async {
    try {
      await students.doc(id).delete();
    } catch (e) {
      showMessage('Error: $e');
    }
  }

  // ---------- Helpers ----------
  void startEdit(String id, Map<String, dynamic> s) {
    setState(() => editingId = id);
    nameCtrl.text = s['name'] ?? '';
    emailCtrl.text = s['email'] ?? '';
    semesterCtrl.text = s['semester']?.toString() ?? '';
  }

  void clearForm() {
    setState(() => editingId = null);
    nameCtrl.clear();
    emailCtrl.clear();
    semesterCtrl.clear();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Manager')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Email', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: semesterCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Semester', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton(
                  onPressed: editingId == null ? addStudent : updateStudent,
                  child: Text(editingId == null ? 'Add' : 'Update'),
                ),
                const SizedBox(width: 8),
                if (editingId != null)
                  OutlinedButton(
                    onPressed: clearForm,
                    child: const Text('Cancel'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: students.orderBy('name').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {

                    return const Center(child: Text('No students found'));
                  }
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final s = doc.data();
                      return Card(
                        child: ListTile(
                          title: Text(s['name'] ?? ''),
                          subtitle: Text(
                              '${s['email'] ?? ''} | Sem ${s['semester'] ?? '-'}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => startEdit(doc.id, s),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete,
                                    color: Colors.red),
                                onPressed: () => deleteStudent(doc.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
