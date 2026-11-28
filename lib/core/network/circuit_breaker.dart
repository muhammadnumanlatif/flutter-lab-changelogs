import '../../features/projects/domain/change_category.dart';
import '../config/api_config.dart';

/// Circuit-breaker state for an upstream API provider.
enum CircuitState { closed, open, halfOpen }

/// Snapshot of a single provider's health and latency for Diagnostics UI.
class ProviderHealthSnapshot {
  const ProviderHealthSnapshot({
    required this.sourceType,
    required this.state,
    required this.failureCount,
    this.lastLatency,
    this.lastCheckedAt,
    this.lastError,
  });

  final DataSourceType sourceType;
  final CircuitState state;
  final int failureCount;
  final Duration? lastLatency;
  final DateTime? lastCheckedAt;
  final String? lastError;
}

class _ProviderRecord {
  CircuitState state = CircuitState.closed;
  int failureCount = 0;
  DateTime? openedAt;
  Duration? lastLatency;
  DateTime? lastCheckedAt;
  String? lastError;
}

/// Tracks per-provider failures and skips unhealthy endpoints during cooldown.
class CircuitBreaker {
  CircuitBreaker({
    this.failureThreshold = ApiConfig.circuitFailureThreshold,
    this.cooldown = ApiConfig.circuitCooldown,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final int failureThreshold;
  final Duration cooldown;
  final DateTime Function() _clock;
  final Map<DataSourceType, _ProviderRecord> _records = {};

  _ProviderRecord _recordFor(DataSourceType source) =>
      _records.putIfAbsent(source, _ProviderRecord.new);

  /// Returns `true` if [source] is closed or its cooldown has elapsed (half-open).
  bool canAttempt(DataSourceType source) {
    final record = _recordFor(source);
    if (record.state == CircuitState.closed) return true;
    if (record.state == CircuitState.open && record.openedAt != null) {
      if (_clock().difference(record.openedAt!) >= cooldown) {
        record.state = CircuitState.halfOpen;
        return true;
      }
      return false;
    }
    return true;
  }

  /// Marks a successful call, closing the circuit and storing latency.
  void recordSuccess(DataSourceType source, {Duration? latency}) {
    final record = _recordFor(source);
    record.state = CircuitState.closed;
    record.failureCount = 0;
    record.openedAt = null;
    record.lastError = null;
    record.lastLatency = latency;
    record.lastCheckedAt = _clock();
  }

  /// Marks a failed call, opening the circuit once [failureThreshold] is reached.
  void recordFailure(
    DataSourceType source, {
    String? error,
    Duration? latency,
  }) {
    final record = _recordFor(source);
    record.failureCount += 1;
    record.lastError = error;
    record.lastLatency = latency;
    record.lastCheckedAt = _clock();

    if (record.state == CircuitState.halfOpen ||
        record.failureCount >= failureThreshold) {
      record.state = CircuitState.open;
      record.openedAt = _clock();
    }
  }

  /// Resets all provider circuits (e.g. from Diagnostics screen).
  void resetAll() {
    _records.clear();
  }

  CircuitState stateOf(DataSourceType source) {
    canAttempt(source);
    return _recordFor(source).state;
  }

  ProviderHealthSnapshot snapshotOf(DataSourceType source) {
    canAttempt(source);
    final record = _recordFor(source);
    return ProviderHealthSnapshot(
      sourceType: source,
      state: record.state,
      failureCount: record.failureCount,
      lastLatency: record.lastLatency,
      lastCheckedAt: record.lastCheckedAt,
      lastError: record.lastError,
    );
  }
}
