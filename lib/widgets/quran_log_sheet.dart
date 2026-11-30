import 'package:flutter/material.dart';
import '../data/surahs.dart';
import '../models/day_record.dart';
import '../theme/app_theme.dart';

/// شيت تسجيل قراءة قرآن بالسورة والآية
Future<QuranLogEntry?> showQuranLogSheet(BuildContext context) {
  return showModalBottomSheet<QuranLogEntry>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _QuranLogForm(),
  );
}

class _QuranLogForm extends StatefulWidget {
  @override
  State<_QuranLogForm> createState() => _QuranLogFormState();
}

class _QuranLogFormState extends State<_QuranLogForm> {
  int surahNo = 1;
  final fromCtrl = TextEditingController();
  final toCtrl = TextEditingController();
  String? error;

  @override
  void dispose() {
    fromCtrl.dispose();
    toCtrl.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surface2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.line),
        ),
      );

  void _save() {
    final from = int.tryParse(fromCtrl.text.trim());
    int? to = int.tryParse(toCtrl.text.trim());
    if (from == null || from < 1) {
      setState(() => error = 'اكتب رقم الآية');
      return;
    }
    to ??= from;
    if (to < from) to = from;
    Navigator.pop(
      context,
      QuranLogEntry(
        id: DateTime.now().millisecondsSinceEpoch,
        surah: kSurahs[surahNo - 1],
        from: from,
        to: to,
      ),
    );
  }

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
                  Text('تسجيل قراءة',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Spacer(),
                  IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: surahNo,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: _dec('السورة'),
                items: List.generate(
                  kSurahs.length,
                  (i) => DropdownMenuItem<int>(value: i + 1, child: Text('${i + 1}. ${kSurahs[i]}')),
                ),
                onChanged: (v) => setState(() => surahNo = v ?? 1),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: fromCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _dec('من آية'),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: toCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _dec('إلى آية'),
                    ),
                  ),
                ],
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
                onPressed: _save,
                child: Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
