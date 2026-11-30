/// مادة دراسية (دراستي) بمستوى تقدم من 0 لـ 5
class Subject {
  final int id;
  String name;
  int level;
  Subject({required this.id, required this.name, this.level = 0});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'level': level};

  factory Subject.fromJson(Map<String, dynamic> j) => Subject(
        id: j['id'] as int,
        name: j['name'] as String? ?? '',
        level: j['level'] as int? ?? 0,
      );
}

/// تواصل مع قريب: هاتف / زيارة / مناسبة
class ContactLog {
  final String date; // yyyy-MM-dd
  final String type; // phone|visit|occasion
  final String occasion;
  ContactLog({required this.date, required this.type, this.occasion = ''});

  Map<String, dynamic> toJson() => {'date': date, 'type': type, 'occasion': occasion};

  factory ContactLog.fromJson(Map<String, dynamic> j) => ContactLog(
        date: j['date'] as String? ?? '',
        type: j['type'] as String? ?? 'phone',
        occasion: j['occasion'] as String? ?? '',
      );
}

class Relative {
  final int id;
  String name;
  String relation;
  List<ContactLog> contacts;
  Relative({required this.id, required this.name, required this.relation, List<ContactLog>? contacts})
      : contacts = contacts ?? [];

  ContactLog? get last => contacts.isEmpty ? null : contacts.last;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'relation': relation,
        'contacts': contacts.map((c) => c.toJson()).toList(),
      };

  factory Relative.fromJson(Map<String, dynamic> j) => Relative(
        id: j['id'] as int,
        name: j['name'] as String? ?? '',
        relation: j['relation'] as String? ?? 'أخرى',
        contacts: ((j['contacts'] as List?) ?? const [])
            .map((e) => ContactLog.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

const List<String> kRelations = [
  'الأب', 'الأم', 'الأخ', 'الأخت', 'الجد', 'الجدة', 'العم', 'العمة', 'الخال', 'الخالة',
  'ابن العم', 'ابن الخال', 'بنت العم', 'بنت الخال', 'صهر', 'كنّة', 'أخرى',
];

const Map<String, String> kContactLabels = {
  'phone': '📞 هاتف',
  'visit': '🚶 زيارة',
  'occasion': '🎉 مناسبة',
};

String relationEmoji(String r) {
  switch (r) {
    case 'الأب':
    case 'الجد':
      return '👨';
    case 'الأم':
    case 'الجدة':
      return '👩';
    case 'الأخ':
      return '🧑';
    case 'الأخت':
      return '👧';
    default:
      return '🤝';
  }
}
