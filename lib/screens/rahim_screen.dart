import 'package:flutter/material.dart';
import '../models/extras.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/relative_sheet.dart';
import '../widgets/text_prompt.dart';

class RahimScreen extends StatefulWidget {
  final StorageService storage;
  final DateTime today;
  const RahimScreen({super.key, required this.storage, required this.today});

  @override
  State<RahimScreen> createState() => _RahimScreenState();
}

class _RahimScreenState extends State<RahimScreen> {
  late List<Relative> relatives;

  @override
  void initState() {
    super.initState();
    relatives = widget.storage.getRelatives();
  }

  Future<void> _save() async {
    await widget.storage.saveRelatives(relatives);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: Duration(milliseconds: 1000)),
    );
  }

  Future<void> _add() async {
    final res = await showRelativeSheet(context);
    if (res == null) return;
    setState(() => relatives.add(Relative(
          id: DateTime.now().millisecondsSinceEpoch,
          name: res['name'] ?? '',
          relation: res['relation'] ?? 'أخرى',
        )));
    await _save();
  }

  Future<void> _log(Relative r, String type) async {
    String occasion = '';
    if (type == 'occasion') {
      final text = await showTextPrompt(context,
          title: 'اذكر المناسبة', hint: 'مثال: عيد ميلاد، عزاء، زواج...');
      if (text == null || text.isEmpty) return;
      occasion = text;
    }
    final key = dateKey(widget.today);
    setState(() {
      r.contacts.removeWhere((c) => c.date == key && c.type == type);
      r.contacts.add(ContactLog(date: key, type: type, occasion: occasion));
    });
    await _save();
    _toast('تم تسجيل التواصل');
  }

  Future<void> _delete(Relative r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف'),
        content: Text('حذف "${r.name}" من القائمة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => relatives.removeWhere((x) => x.id == r.id));
    await _save();
  }

  String _ago(String key) {
    final d = DateTime.tryParse(key);
    if (d == null) return key;
    final t = widget.today;
    final diff = DateTime(t.year, t.month, t.day).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff <= 0) return 'اليوم';
    if (diff == 1) return 'أمس';
    return 'منذ $diff يوم';
  }

  @override
  Widget build(BuildContext context) {
    final key = dateKey(widget.today);
    final weekAgo = DateTime(widget.today.year, widget.today.month, widget.today.day - 6);
    int contactedThisWeek = 0;
    for (final r in relatives) {
      final recent = r.contacts.any((c) {
        final d = DateTime.tryParse(c.date);
        return d != null && !d.isBefore(weekAgo);
      });
      if (recent) contactedThisWeek++;
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        AppCard(
          child: Row(
            children: [
              Text('🤝', style: TextStyle(fontSize: 22)),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('صلة الرحم',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.ink)),
                    SizedBox(height: 2),
                    Text('تواصلت مع $contactedThisWeek من ${relatives.length} خلال آخر 7 أيام',
                        style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14),
        if (relatives.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text('أضف أول قريب لتتابع التواصل معه',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
            ),
          ),
        ...relatives.map((r) {
          final last = r.last;
          return Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.surface2,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(relationEmoji(r.relation), style: TextStyle(fontSize: 18)),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name,
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.ink)),
                            Text(r.relation,
                                style: TextStyle(fontSize: 12, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => _delete(r),
                        child: Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(Icons.close, size: 18, color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Text(
                    last == null
                        ? 'لم تتواصل بعد'
                        : 'آخر تواصل: ${kContactLabels[last.type] ?? ''} · ${_ago(last.date)}${last.occasion.isEmpty ? '' : ' (${last.occasion})'}',
                    style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: ['phone', 'visit', 'occasion'].map((type) {
                      final doneToday =
                          r.contacts.any((c) => c.date == key && c.type == type);
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _log(r, type),
                            child: Container(
                              alignment: Alignment.center,
                              padding: EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: doneToday ? AppColors.green : AppColors.surface2,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: doneToday ? AppColors.green : AppColors.line),
                              ),
                              child: Text(kContactLabels[type] ?? type,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: doneToday ? Colors.white : AppColors.inkSoft)),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        }),
        OutlinedButton.icon(
          onPressed: _add,
          icon: Icon(Icons.add),
          label: Text('إضافة قريب'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.ink,
            side: BorderSide(color: AppColors.line),
            padding: EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }
}
