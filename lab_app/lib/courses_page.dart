// Task 6: a second collection, courses (title, creditHours), on its own screen.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'widgets.dart';

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  final courses = FirebaseFirestore.instance.collection('courses');
  late final stream = courses.orderBy('title').snapshots();

  Future<Map<String, dynamic>?> openForm([Map<String, dynamic>? current]) {
    return showRecordForm(
      context,
      title: current == null ? 'Create course' : 'Update course',
      action: current == null ? 'Create' : 'Update',
      current: current,
      fields: [
        const FormFieldSpec('title', 'Title', Icons.menu_book_outlined,
            validator: notEmpty),
        FormFieldSpec(
          'creditHours',
          'Credit hours',
          Icons.schedule,
          isNumber: true,
          validator: (v) => numberBetween(v, 1, 6),
        ),
      ],
    );
  }

  Future<void> createCourse() async {
    final data = await openForm();
    if (data == null) return;
    await run(() => courses.add(data), '${data['title']} created');
  }

  Future<void> updateCourse(String id, Map<String, dynamic> current) async {
    final data = await openForm(current);
    if (data == null) return;
    await run(() => courses.doc(id).update(data), '${data['title']} updated');
  }

  Future<void> deleteCourse(String id, String title) async {
    if (!await confirmDelete(context, title)) return;
    await run(() => courses.doc(id).delete(), '$title deleted');
  }

  Future<void> run(Future<void> Function() action, String success) async {
    String message = success;
    try {
      await action();
    } catch (e) {
      message = 'Error: $e';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        return Scaffold(
          appBar: AppBar(title: Text('Courses (${docs.length})')),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'createCourse',
            onPressed: createCourse,
            icon: const Icon(Icons.add),
            label: const Text('Create'),
          ),
          body: snapshot.hasError
              ? EmptyState(Icons.error_outline, 'Error: ${snapshot.error}')
              : !snapshot.hasData
                  ? const Center(child: CircularProgressIndicator())
                  : docs.isEmpty
                      ? const EmptyState(
                          Icons.menu_book_outlined, 'No courses yet')
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                          children: [
                            for (final doc in docs)
                              RecordCard(
                                badge: '${doc.data()['creditHours'] ?? '-'}',
                                title: '${doc.data()['title']}',
                                tags: [
                                  '${doc.data()['creditHours'] ?? '-'} credit hours'
                                ],
                                onUpdate: () =>
                                    updateCourse(doc.id, doc.data()),
                                onDelete: () => deleteCourse(
                                    doc.id, '${doc.data()['title']}'),
                              ),
                          ],
                        ),
        );
      },
    );
  }
}
