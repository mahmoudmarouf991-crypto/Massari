import '../models/day_record.dart';
import 'prayer_times_service.dart';

class NextPrayer {
  final PrayerInfo info;
  final PrayerTime time;
  final bool tomorrow;
  const NextPrayer(this.info, this.time, this.tomorrow);
}

/// الصلاة القادمة بالنسبة لوقت دلوقتي (لو اليوم خلص بترجّع فجر بكرة)
NextPrayer? nextPrayer(DayPrayerTimes? times, DateTime now) {
  if (times == null) return null;
  final nowH = now.hour + now.minute / 60.0;
  final map = times.asMap;
  for (final p in kPrayers) {
    final t = map[p.key];
    if (t != null && t.asDouble >= nowH) return NextPrayer(p, t, false);
  }
  final f = times.fajr;
  if (f == null) return null;
  return NextPrayer(kPrayers.first, f, true);
}
