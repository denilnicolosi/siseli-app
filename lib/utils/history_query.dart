/// The history API rejects `count` above this (3000 -> code 20101).
const int historyMaxCount = 2000;

/// Longest span fetched in one history request: 5 days are about 1440
/// samples, well under [historyMaxCount].
const int historyChunkDays = 5;

/// End of a history request. The API rejects an end too far in the future
/// (code 20515 "Date range error"), so it never goes past [now]. Null when
/// the whole range is still to come and there is nothing to request.
DateTime? historyEnd(DateTime from, DateTime to, DateTime now) {
  if (from.isAfter(now)) return null;
  return to.isAfter(now) ? now : to;
}

/// ISO date-time with the explicit UTC offset the history API requires.
String historyTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final offset = d.timeZoneOffset;
  final minutes = offset.inMinutes.abs();
  return '${d.year}-${two(d.month)}-${two(d.day)}'
      'T${two(d.hour)}:${two(d.minute)}:${two(d.second)}'
      '${offset.isNegative ? '-' : '+'}${two(minutes ~/ 60)}:${two(minutes % 60)}';
}

/// The API sometimes reports an impossible `generationPower` next to a
/// telemetry hole (6056 W from 3 kWp while the battery took 370 W). Samples
/// above 1.3 x [pvCapacityW] become null, i.e. missing rather than 0 W.
/// Edits [data] in place and returns how many samples were dropped.
int dropImpossiblePv(Map<String, dynamic> data, double pvCapacityW) {
  if (pvCapacityW <= 0) return 0;
  final payload = data['payload'] ?? data;
  final fields = payload is Map ? payload['fields'] : null;
  final pv = fields is Map ? fields['generationPower'] : null; // kW
  if (pv is! List) return 0;
  final limitKw = pvCapacityW * 1.3 / 1000;
  var dropped = 0;
  for (var i = 0; i < pv.length; i++) {
    final v = pv[i];
    if (v is num && v > limitKw) {
      pv[i] = null;
      dropped++;
    }
  }
  return dropped;
}

/// Hours a sample stands for, from the time since the previous valid one.
/// A hole longer than 30 min counts as one 5-minute sample.
double historySampleHours(DateTime? previous, DateTime current) {
  final minutes = previous == null ? 0 : current.difference(previous).inMinutes;
  return (minutes <= 0 || minutes > 30 ? 5 : minutes) / 60.0;
}
