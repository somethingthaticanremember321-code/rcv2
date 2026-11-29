/// Testable clock callback returning the current timestamp.
typedef Clock = DateTime Function();

/// Reusable client-side cooldown and sliding-window rate limiter.
///
/// Prevents accidental double-taps, burst spamming, and excessive requests
/// before requests ever reach Supabase Edge Functions.
class ClientRateLimiter {
  final Duration cooldown;
  final int maxPerWindow;
  final Duration window;
  final Clock _clock;

  DateTime? _lastAllowedAt;
  final List<DateTime> _timestamps = <DateTime>[];

  ClientRateLimiter({
    required this.cooldown,
    required this.maxPerWindow,
    required this.window,
    Clock? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Returns `true` if a request can proceed right now (recording it if [record]
  /// is true), or `false` if cooldown / window limit is active.
  bool tryAcquire({bool record = true}) {
    if (remainingWait() != Duration.zero) {
      return false;
    }
    if (record) {
      final now = _clock();
      _lastAllowedAt = now;
      _timestamps.add(now);
    }
    return true;
  }

  /// Returns how long the caller must wait before the next request is allowed.
  /// Returns [Duration.zero] when immediately available.
  Duration remainingWait() {
    final now = _clock();
    _pruneExpired(now);

    Duration wait = Duration.zero;

    if (_lastAllowedAt != null && cooldown > Duration.zero) {
      final cooldownEnd = _lastAllowedAt!.add(cooldown);
      if (cooldownEnd.isAfter(now)) {
        final diff = cooldownEnd.difference(now);
        if (diff > wait) wait = diff;
      }
    }

    if (maxPerWindow > 0 && _timestamps.length >= maxPerWindow) {
      final oldestEnd = _timestamps.first.add(window);
      if (oldestEnd.isAfter(now)) {
        final diff = oldestEnd.difference(now);
        if (diff > wait) wait = diff;
      }
    }

    return wait;
  }

  /// Clears all tracked request history.
  void reset() {
    _lastAllowedAt = null;
    _timestamps.clear();
  }

  void _pruneExpired(DateTime now) {
    final cutoff = now.subtract(window);
    _timestamps.removeWhere((t) => !t.isAfter(cutoff));
  }
}
