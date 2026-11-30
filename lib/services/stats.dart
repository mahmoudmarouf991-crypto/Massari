import '../models/day_record.dart';
import 'storage_service.dart';

List<DateTime> weekDates(DateTime today) {
  final idx = (today.weekday % 7 + 1) % 7; // السبت = 0
  final sat = DateTime(today.year, today.month, today.day - idx);
  return List.generate(7, (i) => DateTime(sat.year, sat.month, sat.day + i));
}

List<DateTime> monthDates(int year, int month) {
  final dim = DateTime(year, month + 1, 0).day;
  return List.generate(dim, (i) => DateTime(year, month, i + 1));
}

List<DateTime> yearDates(int year) {
  final out = <DateTime>[];
  for (int m = 1; m <= 12; m++) {
    out.addAll(monthDates(year, m));
  }
  return out;
}

class PeriodStats {
  final int pct;
  final double quranJuz;
  final int prayDone;
  final int prayTotal;
  final int studyDays;
  final int sportDays;
  final int fastDays;
  final int goodDays;
  final Map<String, Map<String, int>> prayerCounts;
  const PeriodStats({
    required this.pct,
    required this.quranJuz,
    required this.prayDone,
    required this.prayTotal,
    required this.studyDays,
    required this.sportDays,
    required this.fastDays,
    required this.goodDays,
    required this.prayerCounts,
  });
}

PeriodStats computeStats(List<DateTime> days, Map<String, DayRecord> all) {
  double scoreSum = 0;
  int scoreCount = 0;
  double quranJuz = 0;
  int prayDone = 0;
  int studyDays = 0;
  int sportDays = 0;
  int fastDays = 0;
  int goodDays = 0;
  final prayerCounts = <String, Map<String, int>>{
    for (final p in kPrayers) p.key: {'jamaa': 0, 'fardi': 0, 'qada': 0, 'lam': 0}
  };
  for (final d in days) {
    final r = all[dateKey(d)];
    if (r == null) continue;
    final s = r.score;
    if (s != null) {
      scoreSum += s;
      scoreCount++;
    }
    prayDone += r.prayersDoneCount;
    if (r.quran != null) quranJuz += r.quran!.juzValue;
    if (r.rstudy != null) studyDays++;
    if (r.sport > 0) sportDays++;
    if (r.fasting != null) fastDays++;
    if (r.goodDeed != null) goodDays++;
    for (final p in kPrayers) {
      final st = r.prayers[p.key];
      if (st != null) {
        prayerCounts[p.key]![st.name] = (prayerCounts[p.key]![st.name] ?? 0) + 1;
      }
    }
  }
  final pct = scoreCount == 0 ? 0 : ((scoreSum / scoreCount) * 100).round();
  return PeriodStats(
    pct: pct,
    quranJuz: quranJuz,
    prayDone: prayDone,
    prayTotal: days.length * 5,
    studyDays: studyDays,
    sportDays: sportDays,
    fastDays: fastDays,
    goodDays: goodDays,
    prayerCounts: prayerCounts,
  );
}
