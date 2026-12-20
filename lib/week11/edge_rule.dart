import 'config.dart';
import 'reading.dart';

/// Edge rule on the phone: alert when heart rate stays above [kHrLimit]
/// for [kHrCount] readings in a row. One alert per episode.
class HeartRateRule {
  int above = 0; // consecutive readings above the limit
  bool alerted = false; // already alerted for this episode?

  void reset() {
    above = 0;
    alerted = false;
  }

  /// Called for every NEW reading (duplicates are filtered out before this).
  /// Return true exactly when an alert should be raised.
  bool check(Reading r) {
    // TODO 3:
    //   - If r.hr > kHrLimit: add 1 to `above`. If above >= kHrCount and you have not
    //     alerted yet in this episode, set alerted = true and return true.
    //   - Otherwise (heart rate back to normal): set above = 0 and alerted = false.
    //   - Return false in every other case.

    if (r.hr > kHrLimit) {
      above++;
      // Alert once, on the 3rd high reading in a row; stay quiet after that.
      if (above >= kHrCount && !alerted) {
        alerted = true;
        return true;
      }
    } else {
      // Back to normal: the episode is over, so a later one can alert again.
      above = 0;
      alerted = false;
    }
    return false;
  }
}
