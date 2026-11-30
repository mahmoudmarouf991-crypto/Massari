import 'package:flutter/material.dart';
import '../models/extras.dart';
import '../theme/app_theme.dart';

/// شيت إضافة قريب. بيرجّع {'relation':..., 'name':...} أو null
Future<Map<String, String>?> showRelativeSheet(BuildContext context) {
  return showModalBottomSheet<Map<String, String>>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _RelativeForm(),
  );
}

class _RelativeForm extends StatefulWidget {
  @override
  State<_RelativeForm> createState() => _RelativeFormState();
}

class _RelativeFormState extends State<_RelativeForm> {
  String relation = kRelations.first;
  final nameCtrl = TextEditingController();
  String? error;

  @override
  void dispose() {
    nameCtrl.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: AppColors.surface2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.line),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            18, 18, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('إضافة قريب',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Spacer(),
                  IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: relation,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: _dec('صلة القرابة'),
                items: kRelations
                    .map((r) => DropdownMenuItem<String>(value: r, child: Text('${relationEmoji(r)} $r')))
                    .toList(),
                onChanged: (v) => setState(() => relation = v ?? kRelations.first),
              ),
              SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: _dec('الاسم', hint: 'مثال: أحمد'),
              ),
              if (error != null) ...[
                SizedBox(height: 8),
                Text(error!, style: TextStyle(color: AppColors.red, fontSize: 12)),
              ],
              SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) {
                    setState(() => error = 'اكتب الاسم');
                    return;
                  }
                  Navigator.pop(context, {'relation': relation, 'name': name});
                },
                child: Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
