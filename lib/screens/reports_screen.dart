import 'package:flutter/material.dart';
import '../models/day_record.dart';
import '../services/stats.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';

const _monthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

class ReportsScreen extends StatefulWidget {
  final StorageService storage;
  final DateTime today;
  const ReportsScreen({super.key, required this.storage, required this.today});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String scale = 'week'; // week | month | year

  @override
  Widget build(BuildContext context) {
    final all = widget.storage.getAllDays();
    final t = widget.today;

    late final List<DateTime> days;
    late final String rangeLabel;
    if (scale == 'week') {
      days = weekDates(t);
      rangeLabel =
          '${days.first.day} ${_monthsAr[days.first.month - 1]} - ${days.last.day} ${_monthsAr[days.last.month - 1]}';
    } else if (scale == 'month') {
      days = monthDates(t.year, t.month);
      rangeLabel = '${_monthsAr[t.month - 1]} ${t.year}';
    } else {
      days = yearDates(t.year);
      rangeLabel = '${t.year}';
    }
    final st = computeStats(days, all);

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        SegmentedButton<String>(
          segments: [
            ButtonSegment<String>(value: 'week', label: Text('أسبوعي')),
            ButtonSegment<String>(value: 'month', label: Text('شهري')),
            ButtonSegment<String>(value: 'year', label: Text('سنوي')),
          ],
          selected: {scale},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => scale = s.first),
        ),
        SizedBox(height: 14),
        AppCard(
          child: Row(
            children: [
              SizedBox(
                width: 90,
                height: 90,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 90,
                      height: 90,
                      child: CircularProgressIndicator(
                        value: st.pct / 100,
                        strokeWidth: 9,
                        backgroundColor: AppColors.line,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.green),
                      ),
                    ),
                    Text('${st.pct}%',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.ink)),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('نسبة الالتزام العامة',
                        style: TextStyle(color: AppColors.inkSoft, fontSize: 13)),
                    SizedBox(height: 4),
                    Text(rangeLabel,
                        style: TextStyle(
                            color: AppColors.ink, fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.1,
          children: [
            _statBox('${st.quranJuz}', 'أجزاء · القرآن'),
            _statBox('${st.prayDone} / ${st.prayTotal}', 'صلاة · الصلوات'),
            _statBox('${st.studyDays}', 'أيام · دراسة دينية'),
            _statBox('${st.sportDays}', 'أيام · الرياضة'),
            _statBox('${st.fastDays}', 'أيام · الصيام التطوعي'),
            _statBox('${st.goodDays}', 'أيام · عمل الخير'),
          ],
        ),
        SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(scale == 'year' ? 'الالتزام الشهري خلال السنة' : 'أداء الصلاة',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.ink)),
              SizedBox(height: 12),
              SizedBox(
                height: 150,
                child: scale == 'year' ? _yearBars(all, t.year) : _prayerBars(st, days.length),
              ),
              SizedBox(height: 10),
              if (scale != 'year')
                Wrap(
                  spacing: 12,
                  children: [
                    _Legend(color: AppColors.green, label: 'جماعة'),
                    _Legend(color: AppColors.blue, label: 'فردي'),
                    _Legend(color: AppColors.amber, label: 'قضاء'),
                    _Legend(color: AppColors.red, label: 'لم أصل'),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _prayerBars(PeriodStats st, int totalDays) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: kPrayers.map((p) {
        final c = st.prayerCounts[p.key]!;
        return Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _bar(c['jamaa']!, totalDays, AppColors.green),
              _bar(c['fardi']!, totalDays, AppColors.blue),
              _bar(c['qada']!, totalDays, AppColors.amber),
              _bar(c['lam']!, totalDays, AppColors.red),
              SizedBox(height: 6),
              Text(p.name, style: TextStyle(fontSize: 10, color: AppColors.muted)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _yearBars(Map<String, DayRecord> all, int year) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(12, (i) {
        final pct = computeStats(monthDates(year, i + 1), all).pct;
        final color = pct >= 70
            ? AppColors.green
            : pct >= 40
                ? AppColors.blue
                : (pct > 0 ? AppColors.amber : AppColors.line);
        return Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 14,
                height: (pct * 1.1).clamp(4, 110).toDouble(),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
              ),
              SizedBox(height: 6),
              Text(_monthsAr[i].substring(0, 3),
                  style: TextStyle(fontSize: 8.5, color: AppColors.muted)),
            ],
          ),
        );
      }),
    );
  }

  Widget _bar(int count, int total, Color color) {
    final h = (count == 0 || total == 0) ? 0.0 : (count / total) * 90 + 4;
    return Container(
      margin: EdgeInsets.symmetric(vertical: 1),
      width: 14,
      height: h,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
    );
  }

  Widget _statBox(String value, String label) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.ink)),
          SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 11, color: AppColors.inkSoft)),
      ],
    );
  }
}
