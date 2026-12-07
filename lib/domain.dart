import 'dart:math' as math;

enum Sex {
  female('女性'),
  male('男性');

  const Sex(this.label);
  final String label;
}

enum MeasurementMethod {
  bia('家用體脂計 (BIA)', 3, 5),
  inbody('InBody', null, null),
  caliper('皮脂夾', null, null),
  dexa('DEXA', null, null);

  const MeasurementMethod(this.label, this.errorLow, this.errorHigh);

  final String label;
  final double? errorLow;
  final double? errorHigh;
}

enum TimePeriod {
  morning('早晨'),
  noon('中午'),
  evening('晚間'),
  other('其他');

  const TimePeriod(this.label);
  final String label;
}

enum ConditionStatus {
  matches('符合'),
  exception('有例外'),
  unknown('未記錄');

  const ConditionStatus(this.label);
  final String label;
}

class Profile {
  const Profile({
    required this.sex,
    required this.birthDate,
    required this.heightTenths,
    this.primaryMethod = MeasurementMethod.bia,
    this.primaryTimePeriod = TimePeriod.morning,
    this.preferredCondition = '',
  });

  final Sex sex;
  final DateTime birthDate;
  final int heightTenths;
  final MeasurementMethod primaryMethod;
  final TimePeriod primaryTimePeriod;
  final String preferredCondition;

  double get height => heightTenths / 10;

  Map<String, Object?> toJson() => {
    'sex': sex.name,
    'birthDate': dateKey(birthDate),
    'heightTenths': heightTenths,
    'primaryMethod': primaryMethod.name,
    'primaryTimePeriod': primaryTimePeriod.name,
    'preferredCondition': preferredCondition,
  };

  factory Profile.fromJson(Map<String, Object?> json) => Profile(
    sex: Sex.values.byName(json['sex']! as String),
    birthDate: parseDate(json['birthDate']! as String),
    heightTenths: json['heightTenths']! as int,
    primaryMethod: MeasurementMethod.values.byName(
      json['primaryMethod'] as String? ?? MeasurementMethod.bia.name,
    ),
    primaryTimePeriod: TimePeriod.values.byName(
      json['primaryTimePeriod'] as String? ?? TimePeriod.morning.name,
    ),
    preferredCondition: json['preferredCondition'] as String? ?? '',
  );
}

class Measurement {
  const Measurement({
    required this.id,
    required this.date,
    required this.bodyFatHundredths,
    required this.method,
    required this.timePeriod,
    required this.conditionStatus,
    this.weightTenths,
    this.waistTenths,
    this.conditionException = '',
    this.note = '',
  });

  final String id;
  final DateTime date;
  final int bodyFatHundredths;
  final int? weightTenths;
  final int? waistTenths;
  final MeasurementMethod method;
  final TimePeriod timePeriod;
  final ConditionStatus conditionStatus;
  final String conditionException;
  final String note;

  double get bodyFat => bodyFatHundredths / 100;
  double? get weight => weightTenths == null ? null : weightTenths! / 10;
  double? get waist => waistTenths == null ? null : waistTenths! / 10;

  Map<String, Object?> toJson() => {
    'id': id,
    'date': dateKey(date),
    'bodyFatHundredths': bodyFatHundredths,
    'weightTenths': weightTenths,
    'waistTenths': waistTenths,
    'method': method.name,
    'timePeriod': timePeriod.name,
    'conditionStatus': conditionStatus.name,
    'conditionException': conditionException,
    'note': note,
  };

  factory Measurement.fromJson(Map<String, Object?> json) => Measurement(
    id: json['id']! as String,
    date: parseDate(json['date']! as String),
    bodyFatHundredths:
        json['bodyFatHundredths'] as int? ??
        ((json['bodyFatPermille']! as int) * 10),
    weightTenths: json['weightTenths'] as int?,
    waistTenths: json['waistTenths'] as int?,
    method: MeasurementMethod.values.byName(json['method']! as String),
    timePeriod: TimePeriod.values.byName(json['timePeriod']! as String),
    conditionStatus: ConditionStatus.values.byName(
      json['conditionStatus']! as String,
    ),
    conditionException: json['conditionException'] as String? ?? '',
    note: json['note'] as String? ?? '',
  );
}

class Interpretation {
  const Interpretation({
    required this.age,
    required this.reference,
    required this.fatMass,
    required this.leanMass,
    required this.waistToHeight,
    required this.waistToHeightStatus,
    required this.waistStatus,
    required this.possibleRange,
    required this.lowBodyFat,
    required this.qualityMessage,
  });

  final int age;
  final String reference;
  final double? fatMass;
  final double? leanMass;
  final double? waistToHeight;
  final String waistToHeightStatus;
  final String waistStatus;
  final String possibleRange;
  final bool lowBodyFat;
  final String qualityMessage;
}

class DailyPoint {
  const DailyPoint({required this.date, this.bodyFat, this.weight, this.waist});

  final DateTime date;
  final double? bodyFat;
  final double? weight;
  final double? waist;
}

class WindowMetric {
  const WindowMetric({this.recent, this.previous, this.recentDates = 0});

  final double? recent;
  final double? previous;
  final int recentDates;

  double? get change {
    if (recent == null || previous == null) return null;
    return recent! - previous!;
  }
}

class TrendSummary {
  const TrendSummary({
    required this.latestDate,
    required this.bodyFat,
    required this.weight,
    required this.waist,
    required this.dailyPoints,
    required this.conditionRate,
    required this.recentCount,
    required this.previousCount,
    required this.message,
  });

  final DateTime? latestDate;
  final WindowMetric bodyFat;
  final WindowMetric weight;
  final WindowMetric waist;
  final List<DailyPoint> dailyPoints;
  final double? conditionRate;
  final int recentCount;
  final int previousCount;
  final String message;
}

int ageOn(DateTime birthDate, DateTime date) {
  var age = date.year - birthDate.year;
  final beforeBirthday =
      date.month < birthDate.month ||
      (date.month == birthDate.month && date.day < birthDate.day);
  if (beforeBirthday) age--;
  return age;
}

String classifyAdultBodyFat(Sex sex, int age, double bodyFat) {
  if (age < 20 || age > 79) return '此年齡尚無適用參考';

  late final List<(double, String)> thresholds;
  if (sex == Sex.male) {
    if (age < 40) {
      thresholds = [(0, '過低'), (8, '健康'), (20, '稍微過量'), (25, '肥胖')];
    } else if (age < 60) {
      thresholds = [(0, '過低'), (11, '健康'), (22, '稍微過量'), (28, '肥胖')];
    } else {
      thresholds = [(0, '過低'), (13, '健康'), (25, '稍微過量'), (30, '肥胖')];
    }
  } else if (age < 40) {
    thresholds = [(0, '過低'), (21, '健康'), (33, '稍微過量'), (39, '肥胖')];
  } else if (age < 60) {
    thresholds = [(0, '過低'), (23, '健康'), (34, '稍微過量'), (40, '肥胖')];
  } else {
    thresholds = [(0, '過低'), (24, '健康'), (36, '稍微過量'), (42, '肥胖')];
  }

  var result = thresholds.first.$2;
  for (final threshold in thresholds) {
    if (bodyFat >= threshold.$1) result = threshold.$2;
  }
  return result;
}

Interpretation interpret({
  required Profile profile,
  required DateTime date,
  required double bodyFat,
  required MeasurementMethod method,
  required TimePeriod timePeriod,
  required ConditionStatus conditionStatus,
  double? weight,
  double? waist,
}) {
  final age = ageOn(profile.birthDate, date);
  final reference = classifyAdultBodyFat(profile.sex, age, bodyFat);
  final fatMass = weight == null ? null : weight * bodyFat / 100;
  final leanMass = weight == null || fatMass == null ? null : weight - fatMass;
  final waistToHeight = waist == null ? null : waist / profile.height;
  final adult = age >= 18;
  final waistRatioOk = waist != null && adult && waist < 0.5 * profile.height;
  final sexWaistLimit = profile.sex == Sex.female ? 80.0 : 90.0;
  final waistOk = waist != null && adult && waist < sexWaistLimit;
  final lowLimit = profile.sex == Sex.female ? 15.0 : 10.0;
  final error = method.errorHigh;
  final range = error == null
      ? '—'
      : '${math.max(0, bodyFat - error).toStringAsFixed(1)}%–'
            '${math.min(100, bodyFat + error).toStringAsFixed(1)}%';
  final differs =
      method != profile.primaryMethod ||
      timePeriod != profile.primaryTimePeriod ||
      conditionStatus == ConditionStatus.exception;

  return Interpretation(
    age: age,
    reference: reference,
    fatMass: fatMass,
    leanMass: leanMass,
    waistToHeight: waistToHeight,
    waistToHeightStatus: !adult || waist == null
        ? '—'
        : waistRatioOk
        ? '符合'
        : '偏高',
    waistStatus: !adult || waist == null
        ? '—'
        : waistOk
        ? '符合'
        : '偏高',
    possibleRange: range,
    lowBodyFat: adult && bodyFat < lowLimit,
    qualityMessage: differs ? '本筆與平常量測條件不同，長期比較請留意。' : '量測方式與時段符合預設條件。',
  );
}

TrendSummary summarizeTrend(
  List<Measurement> records,
  MeasurementMethod method, {
  int windowDays = 28,
}) {
  if (records.isEmpty) {
    return const TrendSummary(
      latestDate: null,
      bodyFat: WindowMetric(),
      weight: WindowMetric(),
      waist: WindowMetric(),
      dailyPoints: [],
      conditionRate: null,
      recentCount: 0,
      previousCount: 0,
      message: '尚無紀錄，新增第一筆後即可查看趨勢。',
    );
  }

  final latest = records
      .map((record) => record.date)
      .reduce((left, right) => left.isAfter(right) ? left : right);
  final recentStart = latest.subtract(Duration(days: windowDays));
  final previousStart = latest.subtract(Duration(days: windowDays * 2));
  final selected = records
      .where((record) => record.date.isAfter(previousStart))
      .toList();
  final recentRecords = selected.where(
    (record) => record.date.isAfter(recentStart),
  );
  final previousRecords = selected.where(
    (record) =>
        record.date.isAfter(previousStart) && !record.date.isAfter(recentStart),
  );
  final points = _dailyPoints(records, method);
  final recentFatDays = points
      .where(
        (point) =>
            point.date.isAfter(recentStart) &&
            point.date.isBefore(latest.add(const Duration(days: 1))) &&
            point.bodyFat != null,
      )
      .toList();
  final previousFatDays = points
      .where(
        (point) =>
            point.date.isAfter(previousStart) &&
            !point.date.isAfter(recentStart) &&
            point.bodyFat != null,
      )
      .toList();
  final weight = _metric(
    points,
    latest,
    recentStart,
    previousStart,
    (point) => point.weight,
  );
  final waist = _metric(
    points,
    latest,
    recentStart,
    previousStart,
    (point) => point.waist,
  );
  final bodyFat = WindowMetric(
    recent: _average(recentFatDays.map((point) => point.bodyFat!)),
    previous: _average(previousFatDays.map((point) => point.bodyFat!)),
    recentDates: recentFatDays.length,
  );
  final rated = recentRecords.where(
    (record) => record.conditionStatus != ConditionStatus.unknown,
  );
  final matching = rated
      .where((record) => record.conditionStatus == ConditionStatus.matches)
      .length;
  final conditionRate = rated.isEmpty ? null : matching / rated.length;
  final recentCount = _distinctDates(
    recentRecords.where((record) => record.method == method),
  ).length;
  final previousCount = _distinctDates(
    previousRecords.where((record) => record.method == method),
  ).length;

  String message;
  if (recentCount < 3 || previousCount < 3) {
    message = '近期資料不足，需持續追蹤。';
  } else if (bodyFat.change == null) {
    message = '此期間沒有可比較的主要量測方式紀錄。';
  } else if ((method.errorHigh ?? 0) > 0 &&
      bodyFat.change!.abs() <= method.errorHigh!) {
    message = '變化在目前量測誤差內。';
  } else if (bodyFat.change! < 0) {
    message = '近期平均較前期低。';
  } else if (bodyFat.change! > 0) {
    message = '近期平均較前期高。';
  } else {
    message = '近期平均與前期相同。';
  }

  return TrendSummary(
    latestDate: latest,
    bodyFat: bodyFat,
    weight: weight,
    waist: waist,
    dailyPoints: points,
    conditionRate: conditionRate,
    recentCount: recentCount,
    previousCount: previousCount,
    message: message,
  );
}

WindowMetric _metric(
  List<DailyPoint> points,
  DateTime latest,
  DateTime recentStart,
  DateTime previousStart,
  double? Function(DailyPoint) select,
) {
  final recent = points.where(
    (point) =>
        point.date.isAfter(recentStart) &&
        point.date.isBefore(latest.add(const Duration(days: 1))) &&
        select(point) != null,
  );
  final previous = points.where(
    (point) =>
        point.date.isAfter(previousStart) &&
        !point.date.isAfter(recentStart) &&
        select(point) != null,
  );
  return WindowMetric(
    recent: _average(recent.map((point) => select(point)!)),
    previous: _average(previous.map((point) => select(point)!)),
    recentDates: recent.length,
  );
}

List<DailyPoint> _dailyPoints(
  List<Measurement> records,
  MeasurementMethod method,
) {
  final grouped = <String, List<Measurement>>{};
  for (final record in records) {
    grouped.putIfAbsent(dateKey(record.date), () => []).add(record);
  }
  final points = grouped.entries.map((entry) {
    final date = parseDate(entry.key);
    final fatRecords = entry.value.where((record) => record.method == method);
    return DailyPoint(
      date: date,
      bodyFat: _average(fatRecords.map((record) => record.bodyFat)),
      weight: _average(
        entry.value
            .where((record) => record.weight != null)
            .map((record) => record.weight!),
      ),
      waist: _average(
        entry.value
            .where((record) => record.waist != null)
            .map((record) => record.waist!),
      ),
    );
  }).toList();
  points.sort((left, right) => left.date.compareTo(right.date));
  return points;
}

Set<String> _distinctDates(Iterable<Measurement> records) =>
    records.map((record) => dateKey(record.date)).toSet();

double? _average(Iterable<double> values) {
  final list = values.toList();
  if (list.isEmpty) return null;
  return list.reduce((left, right) => left + right) / list.length;
}

String formatDate(DateTime date) =>
    '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

DateTime parseDate(String value) {
  final parts = value.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}
