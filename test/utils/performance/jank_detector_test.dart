import 'package:flutter_test/flutter_test.dart';
import 'package:linyu_mobile/utils/performance/jank_detector.dart';

void main() {
  group('JankDetector', () {
    late JankDetector detector;
    late DateTime currentTime;
    late bool degradeCalled;
    late bool recoverCalled;

    setUp(() {
      currentTime = DateTime(2024, 1, 1, 12, 0, 0);
      degradeCalled = false;
      recoverCalled = false;
      detector = JankDetector(
        onDegrade: () => degradeCalled = true,
        onRecover: () => recoverCalled = true,
        clock: () => currentTime,
      );
    });

    group('initial state', () {
      test('isDegraded is false initially', () {
        expect(detector.isDegraded, isFalse);
      });

      test('consecutiveJankFrames is 0 initially', () {
        expect(detector.consecutiveJankFrames, 0);
      });

      test('lastJankTime is null initially', () {
        expect(detector.lastJankTime, isNull);
      });
    });

    group('reportFrameTime - normal frames', () {
      test('frame at threshold (18ms) does not count as jank', () {
        detector.reportFrameTime(const Duration(milliseconds: 18));
        expect(detector.consecutiveJankFrames, 0);
        expect(detector.isDegraded, isFalse);
      });

      test('frame below threshold does not count as jank', () {
        detector.reportFrameTime(const Duration(milliseconds: 16));
        expect(detector.consecutiveJankFrames, 0);
        expect(detector.isDegraded, isFalse);
      });

      test('normal frame resets consecutive jank count', () {
        // Report 3 jank frames
        for (int i = 0; i < 3; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 20));
        }
        expect(detector.consecutiveJankFrames, 3);

        // Report a normal frame
        detector.reportFrameTime(const Duration(milliseconds: 16));
        expect(detector.consecutiveJankFrames, 0);
      });
    });

    group('reportFrameTime - jank frames', () {
      test('frame above threshold counts as jank', () {
        detector.reportFrameTime(const Duration(milliseconds: 19));
        expect(detector.consecutiveJankFrames, 1);
      });

      test('consecutive jank frames accumulate', () {
        for (int i = 0; i < 4; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(detector.consecutiveJankFrames, 4);
        expect(detector.isDegraded, isFalse);
      });

      test('records lastJankTime on jank frame', () {
        detector.reportFrameTime(const Duration(milliseconds: 20));
        expect(detector.lastJankTime, equals(currentTime));
      });
    });

    group('degradation trigger', () {
      test('triggers degradation after 5 consecutive jank frames', () {
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 20));
        }
        expect(detector.isDegraded, isTrue);
        expect(degradeCalled, isTrue);
      });

      test('does not trigger degradation at 4 consecutive jank frames', () {
        for (int i = 0; i < 4; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 20));
        }
        expect(detector.isDegraded, isFalse);
        expect(degradeCalled, isFalse);
      });

      test('onDegrade callback is called exactly once', () {
        int callCount = 0;
        detector = JankDetector(
          onDegrade: () => callCount++,
          clock: () => currentTime,
        );

        // Report 10 consecutive jank frames
        for (int i = 0; i < 10; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(callCount, 1);
      });

      test('does not trigger again while already degraded', () {
        int callCount = 0;
        detector = JankDetector(
          onDegrade: () => callCount++,
          clock: () => currentTime,
        );

        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(callCount, 1);

        // More jank frames should not trigger again
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(callCount, 1);
      });
    });

    group('recovery logic', () {
      test('recovers after 3 seconds without jank', () {
        // Trigger degradation
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(detector.isDegraded, isTrue);

        // Advance time by 3 seconds
        currentTime = currentTime.add(const Duration(seconds: 3));

        // Report a normal frame to trigger recovery check
        detector.reportFrameTime(const Duration(milliseconds: 10));
        expect(detector.isDegraded, isFalse);
        expect(recoverCalled, isTrue);
      });

      test('does not recover before 3 seconds', () {
        // Trigger degradation
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(detector.isDegraded, isTrue);

        // Advance time by 2.9 seconds (not enough)
        currentTime = currentTime.add(const Duration(milliseconds: 2999));

        // Report a normal frame
        detector.reportFrameTime(const Duration(milliseconds: 10));
        expect(detector.isDegraded, isTrue);
        expect(recoverCalled, isFalse);
      });

      test('recovery resets lastJankTime', () {
        // Trigger degradation
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }

        // Advance time and recover
        currentTime = currentTime.add(const Duration(seconds: 3));
        detector.reportFrameTime(const Duration(milliseconds: 10));

        expect(detector.lastJankTime, isNull);
      });

      test('jank during recovery window resets the timer', () {
        // Trigger degradation
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(detector.isDegraded, isTrue);

        // Advance 2 seconds
        currentTime = currentTime.add(const Duration(seconds: 2));
        detector.reportFrameTime(const Duration(milliseconds: 10));
        expect(detector.isDegraded, isTrue); // Not yet recovered

        // Another jank frame resets the recovery window
        currentTime = currentTime.add(const Duration(milliseconds: 500));
        detector.reportFrameTime(const Duration(milliseconds: 25));

        // Now advance 2.9 seconds from the new jank (not enough from last jank)
        currentTime = currentTime.add(const Duration(milliseconds: 2900));
        detector.reportFrameTime(const Duration(milliseconds: 10));
        expect(detector.isDegraded, isTrue);

        // Advance to 3 seconds from last jank
        currentTime = currentTime.add(const Duration(milliseconds: 200));
        detector.reportFrameTime(const Duration(milliseconds: 10));
        expect(detector.isDegraded, isFalse);
        expect(recoverCalled, isTrue);
      });

      test('can degrade again after recovery', () {
        int degradeCount = 0;
        int recoverCount = 0;
        detector = JankDetector(
          onDegrade: () => degradeCount++,
          onRecover: () => recoverCount++,
          clock: () => currentTime,
        );

        // First degradation
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(degradeCount, 1);

        // Recovery
        currentTime = currentTime.add(const Duration(seconds: 3));
        detector.reportFrameTime(const Duration(milliseconds: 10));
        expect(recoverCount, 1);
        expect(detector.isDegraded, isFalse);

        // Second degradation
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(degradeCount, 2);
        expect(detector.isDegraded, isTrue);
      });
    });

    group('reset()', () {
      test('resets all state', () {
        // Trigger degradation
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(detector.isDegraded, isTrue);

        detector.reset();
        expect(detector.isDegraded, isFalse);
        expect(detector.consecutiveJankFrames, 0);
        expect(detector.lastJankTime, isNull);
      });
    });

    group('no callbacks', () {
      test('works without onDegrade callback', () {
        detector = JankDetector(clock: () => currentTime);
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        expect(detector.isDegraded, isTrue);
      });

      test('works without onRecover callback', () {
        detector = JankDetector(clock: () => currentTime);
        for (int i = 0; i < 5; i++) {
          detector.reportFrameTime(const Duration(milliseconds: 25));
        }
        currentTime = currentTime.add(const Duration(seconds: 3));
        detector.reportFrameTime(const Duration(milliseconds: 10));
        expect(detector.isDegraded, isFalse);
      });
    });

    group('constants', () {
      test('jank threshold is 18ms', () {
        expect(JankDetector.jankThresholdMs, 18);
      });

      test('consecutive jank threshold is 5', () {
        expect(JankDetector.consecutiveJankThreshold, 5);
      });

      test('recovery window is 3 seconds', () {
        expect(JankDetector.recoveryWindow, const Duration(seconds: 3));
      });
    });
  });
}
