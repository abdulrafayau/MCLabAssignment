// Theme and widgets shared by the students and courses screens.
import 'package:flutter/material.dart';

const _seed = Color(0xFF0F5C6E);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: _seed, primary: _seed);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF4F7F8),
    appBarTheme: const AppBarTheme(
      backgroundColor: _seed,
      foregroundColor: Colors.white,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: _seed,
      foregroundColor: Colors.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// One record in a list, with its own Update and Delete buttons.
class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.badge,
    required this.title,
    this.subtitle = '',
    this.tags = const [],
    required this.onUpdate,
    required this.onDelete,
  });

  final String badge;
  final String title;
  final String subtitle;
  final List<String> tags;
  final VoidCallback onUpdate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Text(badge, style: text.titleMedium),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleMedium),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: text.bodyMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final tag in tags)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(tag, style: text.labelMedium),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onUpdate,
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Update'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                      side: BorderSide(color: colors.error),
                    ),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.message, {super.key});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: color),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// Asks before deleting (Task 5). Returns true only if Delete is tapped.
Future<bool> confirmDelete(BuildContext context, String name) async {
  final colors = Theme.of(context).colorScheme;
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: colors.error),
      title: const Text('Delete record?'),
      content: Text('"$name" will be permanently removed from Firestore.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return answer ?? false;
}

String? notEmpty(String value) => value.isEmpty ? 'This is required' : null;

String? numberBetween(String value, int min, int max) {
  final n = int.tryParse(value);
  return n == null || n < min || n > max
      ? 'Enter a number from $min to $max'
      : null;
}

class FormFieldSpec {
  const FormFieldSpec(
    this.key,
    this.label,
    this.icon, {
    this.isNumber = false,
    this.keyboard,
    required this.validator,
  });

  final String key; // field name in the Firestore document
  final String label;
  final IconData icon;
  final bool isNumber;
  final TextInputType? keyboard;
  final String? Function(String) validator;
}

/// Bottom-sheet form used for both Create and Update.
Future<Map<String, dynamic>?> showRecordForm(
  BuildContext context, {
  required String title,
  required String action,
  required List<FormFieldSpec> fields,
  Map<String, dynamic>? current,
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (_) => _RecordForm(title, action, fields, current ?? const {}),
  );
}

class _RecordForm extends StatefulWidget {
  const _RecordForm(this.title, this.action, this.fields, this.current);

  final String title;
  final String action;
  final List<FormFieldSpec> fields;
  final Map<String, dynamic> current;

  @override
  State<_RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<_RecordForm> {
  final formKey = GlobalKey<FormState>();
  var autovalidate = AutovalidateMode.disabled;
  late final controllers = {
    for (final f in widget.fields)
      f.key: TextEditingController(text: '${widget.current[f.key] ?? ''}'),
  };

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void submit() {
    if (!formKey.currentState!.validate()) {
      // From now on each message clears as soon as its field is corrected.
      setState(() => autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    Navigator.pop(context, {
      for (final f in widget.fields)
        f.key: f.isNumber
            ? int.parse(controllers[f.key]!.text.trim())
            : controllers[f.key]!.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: formKey,
        autovalidateMode: autovalidate,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            for (final f in widget.fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  controller: controllers[f.key],
                  keyboardType: f.isNumber ? TextInputType.number : f.keyboard,
                  textInputAction: TextInputAction.next,
                  validator: (v) => f.validator((v ?? '').trim()),
                  decoration: InputDecoration(
                    labelText: f.label,
                    prefixIcon: Icon(f.icon),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: submit,
                    child: Text(widget.action),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
