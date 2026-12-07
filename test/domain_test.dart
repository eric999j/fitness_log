import 'package:flutter_test/flutter_test.dart';
import 'package:fitness_log/domain.dart';

void main() {
  test('classifies adult body fat by sex and age band', () {
    expect(classifyAdultBodyFat(Sex.male, 39, 20), '稍微過量');
    expect(classifyAdultBodyFat(Sex.male, 40, 20), '健康');
    expect(classifyAdultBodyFat(Sex.female, 20, 33), '稍微過量');
    expect(classifyAdultBodyFat(Sex.female, 60, 42), '肥胖');
    expect(classifyAdultBodyFat(Sex.female, 17, 33), '此年齡尚無適用參考');
    expect(classifyAdultBodyFat(Sex.male, 80, 25), '此年齡尚無適用參考');
  });

  test('computes body composition and strict waist boundaries', () {
    final profile = Profile(
      sex: Sex.male,
      birthDate: DateTime(1996, 1, 1),
      heightTenths: 1750,
    );
    final result = interpret(
      profile: profile,
      date: DateTime(2026, 12, 7),
      bodyFat: 20,
      weight: 75,
      waist: 90,
      method: MeasurementMethod.bia,
      timePeriod: TimePeriod.morning,
      conditionStatus: ConditionStatus.matches,
    );

    expect(result.fatMass, 15);
    expect(result.leanMass, 60);
    expect(result.waistStatus, '偏高');
    expect(result.possibleRange, '15.0%–25.0%');
    expect(result.lowBodyFat, isFalse);
  });

  test('does not apply adult low-body-fat warnings to minors', () {
    final profile = Profile(
      sex: Sex.female,
      birthDate: DateTime(2009, 1, 1),
      heightTenths: 1600,
    );
    final result = interpret(
      profile: profile,
      date: DateTime(2026, 12, 7),
      bodyFat: 10,
      method: MeasurementMethod.bia,
      timePeriod: TimePeriod.morning,
      conditionStatus: ConditionStatus.matches,
    );

    expect(result.age, 17);
    expect(result.lowBodyFat, isFalse);
    expect(result.waistStatus, '—');
  });

  test('aggregates same-day body fat before comparing windows', () {
    final records = [
      _record(DateTime(2026, 12, 7), 2000),
      _record(DateTime(2026, 12, 7), 2200),
    ];

    final summary = summarizeTrend(records, MeasurementMethod.bia);

    expect(summary.dailyPoints.single.bodyFat, closeTo(21, 1e-9));
    expect(summary.recentCount, 1);
  });

  test('calculates the 28-day sequence and keeps method streams separate', () {
    final records = List.generate(9, (index) {
      return _record(
        DateTime(2026, 10, 12).add(Duration(days: 7 * index)),
        (2200 - index * 25),
        waistTenths: (880 - index * 4),
      );
    });
    records.add(
      _record(DateTime(2026, 12, 7), 1500, method: MeasurementMethod.dexa),
    );

    final summary = summarizeTrend(records, MeasurementMethod.bia);

    expect(summary.bodyFat.recent, closeTo(20.375, 1e-9));
    expect(summary.bodyFat.previous, closeTo(21.375, 1e-9));
    expect(summary.bodyFat.change, closeTo(-1, 1e-9));
    expect(summary.waist.recent, closeTo(85.4, 1e-9));
    expect(summary.waist.previous, closeTo(87, 1e-9));
    expect(summary.message, '變化在目前量測誤差內。');
  });
}

Measurement _record(
  DateTime date,
  int bodyFatHundredths, {
  int? waistTenths,
  MeasurementMethod method = MeasurementMethod.bia,
}) {
  return Measurement(
    id: '${date.millisecondsSinceEpoch}-$bodyFatHundredths-$method',
    date: date,
    bodyFatHundredths: bodyFatHundredths,
    waistTenths: waistTenths,
    method: method,
    timePeriod: TimePeriod.morning,
    conditionStatus: ConditionStatus.matches,
  );
}
