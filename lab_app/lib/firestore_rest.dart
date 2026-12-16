// lib/firestore_rest.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

const projectId = 'mobile-lab-9b5a9';

final _base =
    'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/students';

final _headers = {'Content-Type': 'application/json'};

// READ (GET)
Future<List<Map<String, dynamic>>> getStudentsRest() async {
  final res = await http.get(Uri.parse(_base));
  if (res.statusCode != 200) throw Exception(res.body);
  final body = jsonDecode(res.body);
  final docs = (body['documents'] ?? []) as List;
  return docs.map<Map<String, dynamic>>((d) {
    final f = d['fields'] as Map<String, dynamic>;
    return {
      'id': (d['name'] as String).split('/').last,
      'name': f['name']?['stringValue'] ?? '',
      'email': f['email']?['stringValue'] ?? '',
      'semester': f['semester']?['integerValue'] ?? '-',
    };
  }).toList();
}

// CREATE (POST)
Future<void> createStudentRest(String name, String email, int semester) async {
  final res = await http.post(
    Uri.parse(_base),
    headers: _headers,
    body: jsonEncode({
      'fields': {
        'name': {'stringValue': name},
        'email': {'stringValue': email},
        'semester': {'integerValue': '$semester'},
      }
    }),
  );
  if (res.statusCode != 200) throw Exception(res.body);
}

// UPDATE (PATCH)
Future<void> updateSemesterRest(String id, int semester) async {

  final res = await http.patch(
    Uri.parse('$_base/$id?updateMask.fieldPaths=semester'),
    headers: _headers,
    body: jsonEncode({
      'fields': {
        'semester': {'integerValue': '$semester'},
      }
    }),
  );
  if (res.statusCode != 200) throw Exception(res.body);
}

// DELETE (DELETE)
Future<void> deleteStudentRest(String id) async {
  final res = await http.delete(Uri.parse('$_base/$id'));
  if (res.statusCode != 200) throw Exception(res.body);
}
