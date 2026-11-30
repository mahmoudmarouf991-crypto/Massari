/// حالة الصلاة الواحدة
enum PrayerStatus { jamaa, fardi, qada, lam }

extension PrayerStatusX on PrayerStatus {
  String get label {
    switch (this) {
      case PrayerStatus.jamaa:
        return 'جماعة';
      case PrayerStatus.fardi:
        return 'فردي';
      case PrayerStatus.qada:
        return 'قضاء';
      case PrayerStatus.lam:
        return 'لم أصل';
    }
  }

  static PrayerStatus? fromName(String? n) {
    if (n == null) return null;
    for (final v in PrayerStatus.values) {
      if (v.name == n) return v;
    }
    return null;
  }
}

enum QuranAmount { quarter, half, juz }

extension QuranAmountX on QuranAmount {
  double get juzValue {
    switch (this) {
      case QuranAmount.quarter:
        return 0.25;
      case QuranAmount.half:
        return 0.5;
      case QuranAmount.juz:
        return 1.0;
    }
  }

  static QuranAmount? fromName(String? n) {
    if (n == null) return null;
    for (final v in QuranAmount.values) {
      if (v.name == n) return v;
    }
    return null;
  }
}

/// الأذكار: صباح / مساء / أذكار أخرى
class AdhkarState {
  bool morning;
  bool evening;
  String? other; // sleep|wudu|home|other
  String otherNote;

  AdhkarState({this.morning = false, this.evening = false, this.other, this.otherNote = ''});

  Map<String, dynamic> toJson() =>
      {'morning': morning, 'evening': evening, 'other': other, 'otherNote': otherNote};

  factory AdhkarState.fromJson(Map<String, dynamic>? j) {
    if (j == null) return AdhkarState();
    return AdhkarState(
      morning: j['morning'] as bool? ?? false,
      evening: j['evening'] as bool? ?? false,
      other: j['other'] as String?,
      otherNote: j['otherNote'] as String? ?? '',
    );
  }
}

/// قراءة قرآن مسجلة بالسورة والآية
class QuranLogEntry {
  final int id;
  final String surah;
  final int from;
  final int to;
  QuranLogEntry({required this.id, required this.surah, required this.from, required this.to});

  Map<String, dynamic> toJson() => {'id': id, 'surah': surah, 'from': from, 'to': to};

  factory QuranLogEntry.fromJson(Map<String, dynamic> j) => QuranLogEntry(
        id: j['id'] as int,
        surah: j['surah'] as String? ?? '',
        from: j['from'] as int? ?? 1,
        to: j['to'] as int? ?? 1,
      );
}

/// متابعة رمضان
class RamadanState {
  String? fast; // fasted|excused|qada
  bool taraweeh;
  bool tahajjud;

  RamadanState({this.fast, this.taraweeh = false, this.tahajjud = false});

  Map<String, dynamic> toJson() => {'fast': fast, 'taraweeh': taraweeh, 'tahajjud': tahajjud};

  factory RamadanState.fromJson(Map<String, dynamic>? j) {
    if (j == null) return RamadanState();
    return RamadanState(
      fast: j['fast'] as String?,
      taraweeh: j['taraweeh'] as bool? ?? false,
      tahajjud: j['tahajjud'] as bool? ?? false,
    );
  }
}

/// سجل يوم واحد من المتابعة
class DayRecord {
  Map<String, PrayerStatus?> prayers;
  QuranAmount? quran;
  List<QuranLogEntry> quranLog;
  String? rstudy; // seerah|sahaba|fiqh|other
  String rstudyNote;
  int sport; // دقائق
  String? fasting; // monThu|whiteDays|other
  String? goodDeed; // help|sadaqa|zakat|other
  String goodDeedNote;
  AdhkarState adhkar;
  RamadanState ramadan;
  String notes;

  DayRecord({
    Map<String, PrayerStatus?>? prayers,
    this.quran,
    List<QuranLogEntry>? quranLog,
    this.rstudy,
    this.rstudyNote = '',
    this.sport = 0,
    this.fasting,
    this.goodDeed,
    this.goodDeedNote = '',
    AdhkarState? adhkar,
    RamadanState? ramadan,
    this.notes = '',
  })  : prayers = prayers ??
            {
              'fajr': null,
              'dhuhr': null,
              'asr': null,
              'maghrib': null,
              'isha': null,
            },
        quranLog = quranLog ?? [],
        adhkar = adhkar ?? AdhkarState(),
        ramadan = ramadan ?? RamadanState();

  /// عدد الصلوات المؤداة (جماعة أو فردي)
  int get prayersDoneCount =>
      prayers.values.where((v) => v == PrayerStatus.jamaa || v == PrayerStatus.fardi).length;

  bool get quranDone => quran != null || quranLog.isNotEmpty;

  bool get isEmpty =>
      prayers.values.every((v) => v == null) &&
      !quranDone &&
      rstudy == null &&
      sport == 0 &&
      fasting == null &&
      goodDeed == null;

  /// نسبة التزام اليوم (0..1) أو null لو مفيش بيانات
  double? get score {
    if (isEmpty) return null;
    double s = (prayersDoneCount / 5) * 0.4;
    if (quranDone) s += 0.15;
    if (rstudy != null) s += 0.15;
    if (sport > 0) s += 0.1;
    if (fasting != null) s += 0.1;
    if (goodDeed != null) s += 0.1;
    return s.clamp(0, 1).toDouble();
  }

  Map<String, dynamic> toJson() => {
        'prayers': prayers.map((k, v) => MapEntry(k, v?.name)),
        'quran': quran?.name,
        'quranLog': quranLog.map((e) => e.toJson()).toList(),
        'rstudy': rstudy,
        'rstudyNote': rstudyNote,
        'sport': sport,
        'fasting': fasting,
        'goodDeed': goodDeed,
        'goodDeedNote': goodDeedNote,
        'adhkar': adhkar.toJson(),
        'ramadan': ramadan.toJson(),
        'notes': notes,
      };

  factory DayRecord.fromJson(Map<String, dynamic> j) {
    final prayersJson = (j['prayers'] as Map?)?.cast<String, dynamic>() ?? {};
    final logs = (j['quranLog'] as List?) ?? const [];
    return DayRecord(
      prayers: {
        'fajr': PrayerStatusX.fromName(prayersJson['fajr'] as String?),
        'dhuhr': PrayerStatusX.fromName(prayersJson['dhuhr'] as String?),
        'asr': PrayerStatusX.fromName(prayersJson['asr'] as String?),
        'maghrib': PrayerStatusX.fromName(prayersJson['maghrib'] as String?),
        'isha': PrayerStatusX.fromName(prayersJson['isha'] as String?),
      },
      quran: QuranAmountX.fromName(j['quran'] as String?),
      quranLog: logs.map((e) => QuranLogEntry.fromJson(e as Map<String, dynamic>)).toList(),
      rstudy: j['rstudy'] as String?,
      rstudyNote: j['rstudyNote'] as String? ?? '',
      sport: j['sport'] as int? ?? 0,
      fasting: j['fasting'] as String?,
      goodDeed: j['goodDeed'] as String?,
      goodDeedNote: j['goodDeedNote'] as String? ?? '',
      adhkar: AdhkarState.fromJson(j['adhkar'] as Map<String, dynamic>?),
      ramadan: RamadanState.fromJson(j['ramadan'] as Map<String, dynamic>?),
      notes: j['notes'] as String? ?? '',
    );
  }
}

class PrayerInfo {
  final String key;
  final String name;
  const PrayerInfo(this.key, this.name);
}

const List<PrayerInfo> kPrayers = [
  PrayerInfo('fajr', 'الفجر'),
  PrayerInfo('dhuhr', 'الظهر'),
  PrayerInfo('asr', 'العصر'),
  PrayerInfo('maghrib', 'المغرب'),
  PrayerInfo('isha', 'العشاء'),
];
