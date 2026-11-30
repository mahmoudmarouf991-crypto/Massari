import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../data/locations.dart';
import '../models/day_record.dart';
import '../models/extras.dart';
import '../services/hijri_service.dart';
import '../services/next_prayer.dart';
import '../services/notification_service.dart';
import '../services/prayer_times_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/choice_row.dart';
import '../widgets/prayer_sheet.dart';
import '../widgets/quran_log_sheet.dart';
import '../widgets/section_card.dart';
import '../widgets/text_prompt.dart';

class TodayScreen extends StatefulWidget {
  final StorageService storage;
  final NotificationService notifications;
  final DateTime today;
  final ValueChanged<SelectedLocation?> onLocationChanged;
  const TodayScreen({
    super.key,
    required this.storage,
    required this.notifications,
    required this.today,
    required this.onLocationChanged,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late DayRecord record;
  late List<Subject> subjects;
  SelectedLocation? location;
  DayPrayerTimes? times;
  Country? selectedCountry;
  Region? selectedRegion;
  bool prayerReminders = false;
  bool isRamadan = false;
  final notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    record = widget.storage.getDay(widget.today);
    subjects = widget.storage.getSubjects();
    notesCtrl.text = record.notes;
    location = widget.storage.getLocation();
    prayerReminders = widget.storage.getPrayerReminders();
    final h = HijriService.fromGregorian(widget.today, adjust: widget.storage.getHijriAdjust());
    isRamadan = HijriService.isRamadan(h);
    _restoreSelection();
    _recomputeTimes();
  }

  @override
  void dispose() {
    notesCtrl.dispose();
    super.dispose();
  }

  void _restoreSelection() {
    final loc = location;
    if (loc == null || loc.country == null) return;
    for (final c in kCountries) {
      if (c.name == loc.country) {
        selectedCountry = c;
        for (final r in c.regions) {
          if (r.name == loc.region) selectedRegion = r;
        }
      }
    }
  }

  void _recomputeTimes() {
    final loc = location;
    times = loc == null
        ? null
        : PrayerTimesService.compute(widget.today, loc.lat, loc.lng, loc.tzFor(widget.today));
  }

  Future<void> _save() async {
    await widget.storage.saveDay(widget.today, record);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: Duration(milliseconds: 1000)),
    );
  }

  Future<void> _saved() async {
    await _save();
    _toast('تم الحفظ');
  }

  // ---------------- الموقع ----------------
  Future<void> _applyLocation(SelectedLocation loc) async {
    await widget.storage.saveLocation(loc);
    setState(() {
      location = loc;
      _recomputeTimes();
    });
    widget.onLocationChanged(loc);
    if (prayerReminders) {
      await widget.notifications.schedulePrayerTimes(loc, true);
    }
  }

  Future<void> _useGps() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        _toast('فعّل خدمة الموقع (GPS) من إعدادات الجهاز');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        _toast('تعذّر الوصول للموقع، اختر الدولة والمحافظة يدويًا');
        return;
      }
      _toast('جارٍ تحديد موقعك...');
      final pos = await Geolocator.getCurrentPosition();
      final loc = SelectedLocation(
        label: 'موقعي الحالي',
        lat: pos.latitude,
        lng: pos.longitude,
        tz: widget.today.timeZoneOffset.inMinutes / 60.0,
        gps: true,
      );
      setState(() {
        selectedCountry = null;
        selectedRegion = null;
      });
      await _applyLocation(loc);
      _toast('تم تحديد موقعك الحالي');
    } catch (e) {
      _toast('تعذّر تحديد الموقع، اختر الدولة والمحافظة يدويًا');
    }
  }

  Future<void> _togglePrayerReminders(bool v) async {
    if (v) await widget.notifications.requestPermissions();
    setState(() => prayerReminders = v);
    await widget.storage.setPrayerReminders(v);
    await widget.notifications.schedulePrayerTimes(location, v);
    if (v && location == null) {
      _toast('حدد موقعك الأول عشان التذكير يشتغل');
    } else {
      _toast(v ? 'تم تفعيل تذكير الصلاة' : 'تم إيقاف تذكير الصلاة');
    }
  }

  // ---------------- الصلاة ----------------
  Future<void> _pickPrayer(PrayerInfo p) async {
    final result = await showPrayerSheet(context,
        prayerName: p.name, current: record.prayers[p.key]);
    if (result != record.prayers[p.key]) {
      setState(() => record.prayers[p.key] = result);
      await _saved();
    }
  }

  // ---------------- اختيار مع خانة "أخرى" بنص حر ----------------
  Future<void> _selectWithOther({
    required String? picked,
    required String title,
    required String hint,
    required String initialNote,
    required void Function(String? value, String note) apply,
  }) async {
    if (picked == 'other') {
      final text = await showTextPrompt(context, title: title, hint: hint, initial: initialNote);
      if (text == null || text.isEmpty) return;
      setState(() => apply('other', text));
    } else {
      setState(() => apply(picked, ''));
    }
    await _saved();
  }

  // ---------------- دراستي ----------------
  Future<void> _addSubject() async {
    final text = await showTextPrompt(context,
        title: 'اسم المادة الجديدة', hint: 'مثال: تجويد، نحو، برمجة...');
    if (text == null || text.isEmpty) return;
    setState(() => subjects.add(Subject(id: DateTime.now().millisecondsSinceEpoch, name: text)));
    await widget.storage.saveSubjects(subjects);
    _toast('تمت إضافة المادة');
  }

  Future<void> _deleteSubject(Subject s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف المادة'),
        content: Text('حذف مادة "${s.name}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => subjects.removeWhere((x) => x.id == s.id));
    await widget.storage.saveSubjects(subjects);
  }

  Future<void> _setLevel(Subject s, int level) async {
    setState(() => s.level = level);
    await widget.storage.saveSubjects(subjects);
  }

  // ---------------- القرآن ----------------
  Future<void> _addQuranLog() async {
    final e = await showQuranLogSheet(context);
    if (e == null) return;
    setState(() => record.quranLog.add(e));
    await _saved();
  }

  int? _quranGapDays() {
    if (record.quranDone) return null;
    final all = widget.storage.getAllDays();
    for (int i = 1; i <= 60; i++) {
      final d = DateTime(widget.today.year, widget.today.month, widget.today.day - i);
      final r = all[dateKey(d)];
      if (r != null && r.quranDone) {
        return (i - 1) >= 2 ? i - 1 : null;
      }
    }
    return null;
  }

  // =====================================================================
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _buildPrayerTimesCard(),
        SizedBox(height: 14),
        _buildPrayersCard(),
        SizedBox(height: 14),
        _buildAdhkarCard(),
        SizedBox(height: 14),
        _buildReligiousStudyCard(),
        SizedBox(height: 14),
        _buildSubjectsCard(),
        SizedBox(height: 14),
        _buildQuranCard(),
        if (isRamadan) ...[
          SizedBox(height: 14),
          _buildRamadanCard(),
        ],
        SizedBox(height: 14),
        _buildFastingCard(),
        SizedBox(height: 14),
        _buildGoodDeedCard(),
        SizedBox(height: 14),
        _buildSportCard(),
        SizedBox(height: 14),
        _buildNotesCard(),
      ],
    );
  }

  // ---------------- مواقيت الصلاة ----------------
  Widget _buildPrayerTimesCard() {
    final next = nextPrayer(times, DateTime.now());
    return SectionCard(
      icon: '🧭',
      title: 'مواقيت الصلاة',
      subtitle: location?.label ?? 'حدد موقعك',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: kPrayers.map((p) {
              final t = times?.asMap[p.key];
              final isNext = next != null && !next.tomorrow && next.info.key == p.key;
              return Expanded(
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: 3),
                  padding: EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isNext ? AppColors.greenSoft : AppColors.surface2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isNext ? AppColors.green : AppColors.line),
                  ),
                  child: Column(
                    children: [
                      Text(p.name,
                          style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.muted,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text(t?.formatted ?? '--:--',
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<Country>(
                  value: selectedCountry,
                  isExpanded: true,
                  decoration: _ddDecoration('الدولة'),
                  items: kCountries
                      .map((c) => DropdownMenuItem<Country>(value: c, child: Text(c.name)))
                      .toList(),
                  onChanged: (c) => setState(() {
                    selectedCountry = c;
                    selectedRegion = null;
                  }),
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<Region>(
                  key: ValueKey('region-${selectedCountry?.name}'),
                  value: selectedRegion,
                  isExpanded: true,
                  decoration: _ddDecoration('المحافظة'),
                  items: (selectedCountry?.regions ?? <Region>[])
                      .map((r) => DropdownMenuItem<Region>(value: r, child: Text(r.name)))
                      .toList(),
                  onChanged: (r) async {
                    final c = selectedCountry;
                    if (r == null || c == null) return;
                    setState(() => selectedRegion = r);
                    await _applyLocation(SelectedLocation(
                      label: '${r.name}، ${c.name}',
                      lat: r.lat,
                      lng: r.lng,
                      tz: c.tz.toDouble(),
                      country: c.name,
                      region: r.name,
                    ));
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _useGps,
            icon: Icon(Icons.my_location, size: 18),
            label: Text('استخدم موقعي الحالي'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: BorderSide(color: AppColors.line),
              padding: EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          Divider(height: 24, color: AppColors.line),
          Row(
            children: [
              Expanded(
                child: Text('تذكير عند دخول الوقت',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.inkSoft)),
              ),
              Switch(
                value: prayerReminders,
                activeTrackColor: AppColors.green,
                onChanged: _togglePrayerReminders,
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _ddDecoration(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surface2,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11), borderSide: BorderSide.none),
      );

  // ---------------- الصلاة ----------------
  Widget _buildPrayersCard() {
    return SectionCard(
      icon: '🕋',
      title: 'الصلاة',
      subtitle: 'اضغط على كل صلاة لتحديدها',
      child: Row(
        children: kPrayers.map((p) {
          final status = record.prayers[p.key];
          Color bg = AppColors.surface;
          Color fg = AppColors.inkSoft;
          Color border = AppColors.line;
          if (status == PrayerStatus.jamaa || status == PrayerStatus.fardi) {
            bg = AppColors.green;
            fg = Colors.white;
            border = AppColors.green;
          } else if (status == PrayerStatus.qada) {
            bg = AppColors.amber;
            fg = Colors.white;
            border = AppColors.amber;
          } else if (status == PrayerStatus.lam) {
            bg = AppColors.red;
            fg = Colors.white;
            border = AppColors.red;
          }
          return Expanded(
            child: GestureDetector(
              onTap: () => _pickPrayer(p),
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 3),
                padding: EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    Text(p.name,
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink)),
                    SizedBox(height: 6),
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bg,
                        shape: BoxShape.circle,
                        border: Border.all(color: border, width: 2),
                      ),
                      child: status == null ? null : Icon(Icons.check, size: 14, color: fg),
                    ),
                    SizedBox(height: 4),
                    Text(status?.label ?? '',
                        style: TextStyle(fontSize: 9.5, color: AppColors.muted)),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ---------------- الأذكار ----------------
  Widget _buildAdhkarCard() {
    final a = record.adhkar;
    return SectionCard(
      icon: '🕊️',
      title: 'الأذكار',
      subtitle: 'صباح، مساء، وأذكار أخرى',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ToggleChip(
                  label: '🌅 أذكار الصباح',
                  on: a.morning,
                  onTap: () async {
                    setState(() => a.morning = !a.morning);
                    await _saved();
                  },
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: ToggleChip(
                  label: '🌇 أذكار المساء',
                  on: a.evening,
                  onTap: () async {
                    setState(() => a.evening = !a.evening);
                    await _saved();
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          ChoiceRow(
            options: [
              ChoiceOption('sleep', 'النوم'),
              ChoiceOption('wudu', 'الوضوء'),
              ChoiceOption('home', 'دخول/خروج المنزل'),
              ChoiceOption('other', 'أخرى'),
            ],
            selected: a.other,
            onChanged: (v) => _selectWithOther(
              picked: v,
              title: 'أي ذكر آخر؟',
              hint: 'مثال: أذكار الاستيقاظ، بعد الصلاة...',
              initialNote: a.otherNote,
              apply: (value, note) {
                a.other = value;
                a.otherNote = note;
              },
            ),
          ),
          if (a.other == 'other' && a.otherNote.isNotEmpty) _noteBox(a.otherNote),
        ],
      ),
    );
  }

  Widget _noteBox(String text) {
    return Container(
      margin: EdgeInsets.only(top: 9),
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Text('📌 $text', style: TextStyle(fontSize: 12, color: AppColors.inkSoft)),
    );
  }

  // ---------------- الدراسة الدينية ----------------
  Widget _buildReligiousStudyCard() {
    return SectionCard(
      icon: '📗',
      title: 'الدراسة الدينية',
      subtitle: 'ماذا درست اليوم؟',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChoiceRow(
            options: [
              ChoiceOption('seerah', 'سيرة نبوية'),
              ChoiceOption('sahaba', 'سير الصحابة'),
              ChoiceOption('fiqh', 'فقه'),
              ChoiceOption('other', 'أخرى'),
            ],
            selected: record.rstudy,
            onChanged: (v) => _selectWithOther(
              picked: v,
              title: 'ما القسم الذي تدرس فيه؟',
              hint: 'مثال: أصول الفقه، علم الحديث...',
              initialNote: record.rstudyNote,
              apply: (value, note) {
                record.rstudy = value;
                record.rstudyNote = note;
              },
            ),
          ),
          if (record.rstudy == 'other' && record.rstudyNote.isNotEmpty)
            _noteBox(record.rstudyNote),
        ],
      ),
    );
  }

  // ---------------- دراستي ----------------
  Widget _buildSubjectsCard() {
    return SectionCard(
      icon: '📚',
      title: 'دراستي',
      subtitle: 'مواد ودورات تتابع تقدمك فيها',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (subjects.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: Text('لا توجد مواد بعد، أضف أول مادة تذاكرها',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
              ),
            ),
          ...subjects.map(_subjectTile),
          _dashedButton('+ إضافة مادة جديدة', _addSubject),
        ],
      ),
    );
  }

  Widget _subjectTile(Subject s) {
    return Container(
      margin: EdgeInsets.only(bottom: 9),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.purple,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(s.name.trim().isEmpty ? '📘' : s.name.trim().substring(0, 1),
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(s.name,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.ink)),
              ),
              InkWell(
                onTap: () => _deleteSubject(s),
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 16, color: AppColors.muted),
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          Row(
            children: [
              ...List.generate(5, (i) {
                final n = i + 1;
                final filled = n <= s.level;
                return GestureDetector(
                  onTap: () => _setLevel(s, s.level == n ? n - 1 : n),
                  child: Container(
                    margin: EdgeInsets.only(left: 6),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: filled ? AppColors.purple : AppColors.surface,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: filled ? AppColors.purple : AppColors.line),
                    ),
                  ),
                );
              }),
              Spacer(),
              Text('${s.level} / 5',
                  style: TextStyle(
                      fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dashedButton(String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line, width: 1.5),
        ),
        child: Text(label,
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.inkSoft)),
      ),
    );
  }

  // ---------------- القرآن ----------------
  Widget _buildQuranCard() {
    final gap = _quranGapDays();
    return SectionCard(
      icon: '📖',
      title: 'القرآن',
      subtitle: 'ما الذي قرأته اليوم؟',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (gap != null)
            Container(
              margin: EdgeInsets.only(bottom: 10),
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.amber),
              ),
              child: Text('⏰ لم تقرأ القرآن منذ $gap يوم، حافظ على وردك اليومي!',
                  style: TextStyle(fontSize: 12, color: AppColors.amber)),
            ),
          ChoiceRow(
            options: [
              ChoiceOption('quarter', 'ربع'),
              ChoiceOption('half', 'نصف'),
              ChoiceOption('juz', 'جزء'),
            ],
            selected: record.quran?.name,
            onChanged: (v) async {
              setState(() => record.quran = QuranAmountX.fromName(v));
              await _saved();
            },
          ),
          ...record.quranLog.map((l) {
            final range = (l.to != l.from) ? '${l.from} - ${l.to}' : '${l.from}';
            return Padding(
              padding: EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text('سورة ${l.surah} · آية $range',
                        style: TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                  ),
                  InkWell(
                    onTap: () async {
                      setState(() => record.quranLog.removeWhere((x) => x.id == l.id));
                      await _save();
                    },
                    child: Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.close, size: 16, color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            );
          }),
          SizedBox(height: 10),
          _dashedButton('+ سجل قراءة بالسورة والآية', _addQuranLog),
        ],
      ),
    );
  }

  // ---------------- رمضان ----------------
  Widget _buildRamadanCard() {
    final r = record.ramadan;
    return SectionCard(
      icon: '🌙',
      title: 'متابعة رمضان',
      subtitle: 'الصيام والنوافل',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChoiceRow(
            activeColor: AppColors.gold,
            options: [
              ChoiceOption('fasted', 'صمت'),
              ChoiceOption('excused', 'لم أصم (عذر)'),
              ChoiceOption('qada', 'قضاء يوم سابق'),
            ],
            selected: r.fast,
            onChanged: (v) async {
              setState(() => r.fast = v);
              await _saved();
            },
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ToggleChip(
                  label: '🕌 التراويح',
                  on: r.taraweeh,
                  onTap: () async {
                    setState(() => r.taraweeh = !r.taraweeh);
                    await _saved();
                  },
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: ToggleChip(
                  label: '🌌 التهجد',
                  on: r.tahajjud,
                  onTap: () async {
                    setState(() => r.tahajjud = !r.tahajjud);
                    await _saved();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- الصيام التطوعي ----------------
  Widget _buildFastingCard() {
    return SectionCard(
      icon: '🌙',
      title: 'الصيام التطوعي',
      subtitle: 'هل صمت اليوم؟',
      child: ChoiceRow(
        activeColor: AppColors.gold,
        options: [
          ChoiceOption('monThu', 'الاثنين/الخميس'),
          ChoiceOption('whiteDays', 'الأيام البيض'),
          ChoiceOption('other', 'تطوع آخر'),
        ],
        selected: record.fasting,
        onChanged: (v) async {
          setState(() => record.fasting = v);
          await _saved();
        },
      ),
    );
  }

  // ---------------- عمل الخير ----------------
  Widget _buildGoodDeedCard() {
    return SectionCard(
      icon: '💚',
      title: 'عمل الخير',
      subtitle: 'هل قمت بعمل خير اليوم؟',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChoiceRow(
            options: [
              ChoiceOption('help', 'مساعدة الغير'),
              ChoiceOption('sadaqa', 'الصدقة'),
              ChoiceOption('zakat', 'الزكاة'),
              ChoiceOption('other', 'أخرى'),
            ],
            selected: record.goodDeed,
            onChanged: (v) => _selectWithOther(
              picked: v,
              title: 'ما عمل الخير الذي قمت به؟',
              hint: 'مثال: تبرعت بملابس، ساعدت جارًا...',
              initialNote: record.goodDeedNote,
              apply: (value, note) {
                record.goodDeed = value;
                record.goodDeedNote = note;
              },
            ),
          ),
          if (record.goodDeed == 'other' && record.goodDeedNote.isNotEmpty)
            _noteBox(record.goodDeedNote),
        ],
      ),
    );
  }

  // ---------------- الرياضة ----------------
  Widget _buildSportCard() {
    return SectionCard(
      icon: '🏃',
      title: 'الرياضة',
      subtitle: 'هل مارست الرياضة اليوم؟',
      child: Row(
        children: [
          Switch(
            value: record.sport > 0,
            activeTrackColor: AppColors.green,
            onChanged: (v) async {
              setState(() => record.sport = v ? 15 : 0);
              await _save();
            },
          ),
          Spacer(),
          IconButton(
            onPressed: () async {
              setState(() => record.sport = (record.sport - 5).clamp(0, 300).toInt());
              await _save();
            },
            icon: Icon(Icons.remove_circle_outline),
          ),
          Text('${record.sport} دقيقة',
              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.ink)),
          IconButton(
            onPressed: () async {
              setState(() => record.sport = (record.sport + 5).clamp(0, 300).toInt());
              await _save();
            },
            icon: Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }

  // ---------------- ملاحظات ----------------
  Widget _buildNotesCard() {
    return SectionCard(
      icon: '✏️',
      title: 'ملاحظات اليوم',
      subtitle: 'اختياري',
      child: TextField(
        controller: notesCtrl,
        maxLines: 3,
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.surface2,
          hintText: 'اكتب ما تود...',
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.line)),
        ),
        onChanged: (v) {
          record.notes = v;
          _save();
        },
      ),
    );
  }
}
