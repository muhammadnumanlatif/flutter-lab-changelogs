import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lab_changelogs/core/network/circuit_breaker.dart';
import 'package:flutter_lab_changelogs/features/projects/domain/change_category.dart';

void main() {
  group('CircuitBreaker', () {
    test('transitions closed -> open -> halfOpen -> closed', () {
      var now = DateTime(2026, 11, 29, 12, 0);
      final breaker = CircuitBreaker(
        failureThreshold: 2,
        cooldown: const Duration(minutes: 5),
        clock: () => now,
      );

      expect(breaker.canAttempt(DataSourceType.changelogsMd), isTrue);
      expect(breaker.stateOf(DataSourceType.changelogsMd), CircuitState.closed);

      breaker.recordFailure(DataSourceType.changelogsMd, error: 'Timeout');
      expect(breaker.stateOf(DataSourceType.changelogsMd), CircuitState.closed);
      expect(breaker.canAttempt(DataSourceType.changelogsMd), isTrue);

      breaker.recordFailure(DataSourceType.changelogsMd, error: 'HTTP 503');
      expect(breaker.stateOf(DataSourceType.changelogsMd), CircuitState.open);
      expect(breaker.canAttempt(DataSourceType.changelogsMd), isFalse);

      // Advance clock past cooldown -> transitions to halfOpen.
      now = now.add(const Duration(minutes: 5, seconds: 1));
      expect(breaker.canAttempt(DataSourceType.changelogsMd), isTrue);
      expect(
        breaker.stateOf(DataSourceType.changelogsMd),
        CircuitState.halfOpen,
      );

      // Successful probe closes the circuit again.
      breaker.recordSuccess(
        DataSourceType.changelogsMd,
        latency: const Duration(milliseconds: 120),
      );
      expect(breaker.stateOf(DataSourceType.changelogsMd), CircuitState.closed);
    });
  });
}
