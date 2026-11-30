import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notifications = NotificationService();
  await notifications.init();
  runApp(MasariApp(notifications: notifications));
}

class MasariApp extends StatefulWidget {
  final NotificationService notifications;
  const MasariApp({super.key, required this.notifications});

  @override
  State<MasariApp> createState() => _MasariAppState();
}

class _MasariAppState extends State<MasariApp> {
  ThemeMode themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مساري',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) {
        // نظبط الألوان الديناميكية حسب الوضع الحالي
        final isDark = Theme.of(context).brightness == Brightness.dark;
        AppColors.dark = isDark;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      home: _Bootstrap(
        notifications: widget.notifications,
        themeMode: themeMode,
        onThemeChanged: (m) => setState(() => themeMode = m),
      ),
    );
  }
}

class _Bootstrap extends StatefulWidget {
  final NotificationService notifications;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  const _Bootstrap({
    required this.notifications,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<StorageService> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<StorageService> _load() async {
    final storage = await StorageService.create();
    // إعادة جدولة كل التذكيرات ومواقيت الصلاة عند كل فتح للتطبيق
    await widget.notifications.rescheduleAll(storage.getReminders());
    await widget.notifications.schedulePrayerTimes(
        storage.getLocation(), storage.getPrayerReminders());
    return storage;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StorageService>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: AppColors.primary,
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }
        return HomeShell(
          storage: snapshot.data!,
          notifications: widget.notifications,
          themeMode: widget.themeMode,
          onThemeChanged: widget.onThemeChanged,
        );
      },
    );
  }
}
