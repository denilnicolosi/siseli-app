import 'package:flutter_test/flutter_test.dart';
import 'package:inverter_app/services/inverter_service.dart';
import 'package:inverter_app/utils/history_query.dart';

void main() {
  final now = DateTime(2026, 12, 19, 10, 20);

  test('a request never ends in the future', () {
    final today = DateTime(2026, 12, 19);
    expect(historyEnd(today, DateTime(2026, 12, 19, 23, 59, 59), now), now);
    final yesterdayEnd = DateTime(2026, 12, 18, 23, 59, 59);
    expect(historyEnd(DateTime(2026, 12, 18), yesterdayEnd, now), yesterdayEnd);
    expect(
        historyEnd(
            DateTime(2026, 12, 20), DateTime(2026, 12, 20, 23, 59, 59), now),
        isNull);
  });

  test('times carry the UTC offset the API requires', () {
    expect(historyTime(DateTime.utc(2026, 12, 9, 8, 5, 3)),
        '2026-12-09T08:05:03+00:00');
    expect(historyTime(now), matches(r'^2026-12-19T10:20:00[+-]\d\d:\d\d$'));
  });

  test('impossible PV becomes missing, plausible PV stays', () {
    final data = <String, dynamic>{
      'payload': {
        'fields': {
          'generationPower': [0.358, null, 6.056, 3.8, 0]
        }
      }
    };
    expect(dropImpossiblePv(data, 3000), 1);
    expect(data['payload']['fields']['generationPower'],
        [0.358, null, null, 3.8, 0]);
    expect(dropImpossiblePv(data, 0), 0); // capacity not set: no filter
  });

  // Real samples of 2026-12-15: 6056 W twice, next to missing ones.
  test('a dropped spike does not inflate the day nor count as 0 W', () {
    String at(int h, int m) =>
        DateTime(2026, 12, 15, h, m).toUtc().toIso8601String();
    final data = <String, dynamic>{
      'timeSeries': [
        at(8, 6), at(8, 11), at(8, 16), at(8, 28), //
        at(8, 34), at(8, 39), at(8, 45), at(8, 51),
      ],
      'fields': <String, dynamic>{
        'generationPower': [0.358, null, null, 6.056, 6.056, null, null, 0.741],
        'batteryVoltage': List<num>.filled(8, 53.4),
        'acOutputActivePower': List<num>.filled(8, 0.01),
      },
    };
    dropImpossiblePv(data, 3000);
    final pv = InverterService()
        .parseDailyEnergy(data, DateTime(2026, 12, 15), 1)['pv']!;
    // 45 min hole: both valid samples count as 5 minutes.
    expect(pv.single.y, closeTo((358 + 741) * 5 / 60, 0.1));
  });

  test('a short hole is covered by the next valid PV sample', () {
    String at(int m) => DateTime(2026, 12, 15, 9, m).toUtc().toIso8601String();
    final data = <String, dynamic>{
      'timeSeries': [at(0), at(5), at(10)],
      'fields': <String, dynamic>{
        'generationPower': [0.6, null, 0.6],
        'batteryVoltage': [53, 53, 53],
        'acOutputActivePower': [0.01, 0.01, 0.01],
      },
    };
    final pv = InverterService()
        .parseDailyEnergy(data, DateTime(2026, 12, 15), 1)['pv']!;
    expect(pv.single.y, closeTo(600 * 15 / 60, 0.1));
  });
}
