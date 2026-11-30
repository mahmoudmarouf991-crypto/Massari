import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// شيت صغير لكتابة نص (اسم مادة، قسم دراسة، مناسبة...). بيرجّع النص أو null
Future<String?> showTextPrompt(
  BuildContext context, {
  required String title,
  String hint = '',
  String initial = '',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _TextPromptForm(title: title, hint: hint, initial: initial),
  );
}

class _TextPromptForm extends StatefulWidget {
  final String title;
  final String hint;
  final String initial;
  const _TextPromptForm({required this.title, required this.hint, required this.initial});

  @override
  State<_TextPromptForm> createState() => _TextPromptFormState();
}

class _TextPromptFormState extends State<_TextPromptForm> {
  late final TextEditingController ctrl;

  @override
  void initState() {
    super.initState();
    ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            18, 18, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(widget.title,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Spacer(),
                IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            SizedBox(height: 8),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: widget.hint,
                filled: true,
                fillColor: AppColors.surface2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.line),
                ),
              ),
              onSubmitted: (_) => Navigator.pop(context, ctrl.text.trim()),
            ),
            SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.pop(context, ctrl.text.trim()),
              child: Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}
