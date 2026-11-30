import 'package:flutter/material.dart';
import '../services/hijri_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';

class SettingsScreen extends StatefulWidget {
  final StorageService storage;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onReset;
  const SettingsScreen({
    super.key,
    required this.storage,
    required this.themeMode,
    required this.onThemeChanged,
    required this.onReset,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int hijriAdjust;

  @override
  void initState() {
    super.initState();
    hijriAdjust = widget.storage.getHijriAdjust();
  }

  @override
  Widget build(BuildContext context) {
    final h = HijriService.fromGregorian(DateTime.now(), adjust: hijriAdjust);
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary,
                    child: Text('م', style: TextStyle(color: Colors.white, fontSize: 18)),
                  ),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مستخدم التطبيق',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.ink)),
                      Text('بالعلم والعمل نرتقي',
                          style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ],
              ),
              Divider(height: 28, color: AppColors.line),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Text('🌙', style: TextStyle(fontSize: 18)),
                title: Text('ضبط التاريخ الهجري'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.remove_circle_outline),
                      onPressed: () async {
                        setState(() => hijriAdjust = (hijriAdjust - 1).clamp(-2, 2).toInt());
                        await widget.storage.setHijriAdjust(hijriAdjust);
                      },
                    ),
                    Text('$hijriAdjust'),
                    IconButton(
                      icon: Icon(Icons.add_circle_outline),
                      onPressed: () async {
                        setState(() => hijriAdjust = (hijriAdjust + 1).clamp(-2, 2).toInt());
                        await widget.storage.setHijriAdjust(hijriAdjust);
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(right: 4),
                child: Text(
                  'التاريخ الهجري الحالي: ${h.day} ${kHijriMonths[h.month - 1]} ${h.year}هـ',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
              Divider(height: 28, color: AppColors.line),
              Text('المظهر', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.ink)),
              SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(value: ThemeMode.system, label: Text('تلقائي')),
                  ButtonSegment(value: ThemeMode.light, label: Text('فاتح')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('داكن')),
                ],
                selected: {widget.themeMode},
                showSelectedIcon: false,
                onSelectionChanged: (s) => widget.onThemeChanged(s.first),
              ),
              Divider(height: 28, color: AppColors.line),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.red,
                    side: BorderSide(color: AppColors.red),
                    padding: EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text('إعادة تعيين البيانات'),
                        content: Text('سيتم حذف سجلات الأيام. التذكيرات والمواد وصلة الرحم هتفضل. هل أنت متأكد؟'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء')),
                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('حذف')),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await widget.storage.resetAll();
                      widget.onReset();
                    }
                  },
                  child: Text('إعادة تعيين سجلات الأيام'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
