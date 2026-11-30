import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';

/// تبويب الأذكار: حالة الأذكار اليومية + قايمة أذكار مختصرة للمراجعة
class DuaScreen extends StatefulWidget {
  final StorageService storage;
  final DateTime today;
  const DuaScreen({super.key, required this.storage, required this.today});

  @override
  State<DuaScreen> createState() => _DuaScreenState();
}

class _DuaScreenState extends State<DuaScreen> {
  static const _items = <Map<String, String>>[
    {'title': 'أذكار الصباح', 'text': 'أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له.'},
    {'title': 'أذكار المساء', 'text': 'أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له.'},
    {'title': 'دعاء دخول الخلاء', 'text': 'اللهم إني أعوذ بك من الخبث والخبائث.'},
    {'title': 'دعاء الخروج من الخلاء', 'text': 'غفرانك.'},
    {'title': 'دعاء الوضوء', 'text': 'أشهد أن لا إله إلا الله وحده لا شريك له، وأشهد أن محمدًا عبده ورسوله.'},
    {'title': 'دعاء دخول المنزل', 'text': 'بسم الله ولجنا، وبسم الله خرجنا، وعلى الله ربنا توكلنا.'},
    {'title': 'دعاء الخروج من المنزل', 'text': 'بسم الله، توكلت على الله، ولا حول ولا قوة إلا بالله.'},
    {'title': 'دعاء النوم', 'text': 'باسمك اللهم أموت وأحيا.'},
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        AppCard(
          child: Text(
            'الأذكار اليومية (صباح ومساء) وتسجيلها بتتم من تبويب "اليوم". هنا مجموعة أذكار للمراجعة.',
            style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
          ),
        ),
        SizedBox(height: 14),
        ..._items.map((it) => Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(it['title']!,
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.ink)),
                    SizedBox(height: 6),
                    Text(it['text']!,
                        style: TextStyle(fontSize: 13, height: 1.6, color: AppColors.inkSoft)),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}
