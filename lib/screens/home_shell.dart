import 'package:flutter/material.dart';
import '../models/extras.dart';
import '../services/hijri_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'calendar_screen.dart';
import 'dua_screen.dart';
import 'meds_screen.dart';
import 'rahim_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'today_screen.dart';

const _weekdaysAr = ['السبت', 'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة'];
const _monthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

class HomeShell extends StatefulWidget {
  final StorageService storage;
  final NotificationService notifications;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  const HomeShell({
    super.key,
    required this.storage,
    required this.notifications,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tabIndex = 0;
  int rebuildKey = 0;
  final today = DateTime.now();

  String get _gregLabel {
    final idx = (today.weekday % 7 + 1) % 7; // السبت = 0
    return '${_weekdaysAr[idx]}، ${today.day} ${_monthsAr[today.month - 1]} ${today.year}م';
  }

  String get _hijriLabel {
    final h = HijriService.fromGregorian(today, adjust: widget.storage.getHijriAdjust());
    return '${h.day} ${kHijriMonths[h.month - 1]} ${h.year}هـ';
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      TodayScreen(
        key: ValueKey('today$rebuildKey'),
        storage: widget.storage,
        notifications: widget.notifications,
        today: today,
        onLocationChanged: (_) {},
      ),
      MedsScreen(
        key: ValueKey('meds$rebuildKey'),
        storage: widget.storage,
        notifications: widget.notifications,
        today: today,
      ),
      RahimScreen(key: ValueKey('rahim$rebuildKey'), storage: widget.storage, today: today),
      ReportsScreen(key: ValueKey('reports$rebuildKey'), storage: widget.storage, today: today),
      CalendarScreen(key: ValueKey('cal$rebuildKey'), storage: widget.storage, today: today),
      DuaScreen(key: ValueKey('dua$rebuildKey'), storage: widget.storage, today: today),
      SettingsScreen(
        key: ValueKey('settings$rebuildKey'),
        storage: widget.storage,
        themeMode: widget.themeMode,
        onThemeChanged: widget.onThemeChanged,
        onReset: () => setState(() => rebuildKey++),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 84,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.green, Color(0xFF137A4E)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('🕌', style: TextStyle(fontSize: 17)),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('مساري',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  Text(_gregLabel,
                      style: TextStyle(fontSize: 11.5, color: Color(0xFFDBE2F7))),
                  Text(_hijriLabel,
                      style: TextStyle(
                          fontSize: 11, color: AppColors.gold, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(index: tabIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: (i) => setState(() => tabIndex = i),
        destinations: [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'اليوم'),
          NavigationDestination(icon: Icon(Icons.medication_outlined), selectedIcon: Icon(Icons.medication), label: 'الأدوية'),
          NavigationDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: 'الرحم'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'التقارير'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'التقويم'),
          NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories), label: 'الأذكار'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'الإعدادات'),
        ],
      ),
    );
  }
}
