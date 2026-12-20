import 'reading.dart';

/// Measurements for one run: reliability (lost, duplicates) and latency.
class RunStats {
  final Set<int> seen = {}; // seq numbers received so far
  final List<int> latenciesMs = []; // one latency per unique reading
  int duplicates = 0;
  int maxSeq = -1;

  void reset() {
    seen.clear();
    latenciesMs.clear();
    duplicates = 0;
    maxSeq = -1;
  }

  /// Record one reading that arrived at [laptopNowMs] (laptop clock, already
  /// corrected with the clock offset). Return false if it is a DUPLICATE
  /// (its seq was seen before), true if it is new.
  bool record(Reading r, int laptopNowMs) {
    // TODO 2:
    //   - If r.seq was seen before: add 1 to duplicates and return false.
    //     (Tip: seen.add(x) returns false when x was already in the set.)
    //   - Otherwise: add the latency (laptopNowMs - r.tMs) to latenciesMs,
    //     update maxSeq if r.seq is larger, and return true.

    // Set.add returns false if the seq was already there -> a duplicate
    // (QoS 1 can deliver the same PUBLISH twice).
    if (!seen.add(r.seq)) {
      duplicates++;
      return false;
    }
    // End-to-end latency: both times are on the laptop clock.
    latenciesMs.add(laptopNowMs - r.tMs);
    if (r.seq > maxSeq) maxSeq = r.seq;
    return true;
  }

  int get unique => seen.length;

  /// Readings up to the highest seq so far that have not arrived (yet).
  int get missingSoFar => maxSeq + 1 - unique;

  /// p-th percentile of latency in ms (p50 = median).
  int percentile(double p) {
    if (latenciesMs.isEmpty) return 0;
    final s = [...latenciesMs]..sort();
    return s[(p / 100 * (s.length - 1)).round()];
  }

  int get maxLatency =>
      latenciesMs.isEmpty ? 0 : latenciesMs.reduce((a, b) => a > b ? a : b);
}
