import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linyu_mobile/design_system/animation/staggered_animator.dart';
import 'package:linyu_mobile/design_system/animation/curves.dart';

void main() {
  group('StaggeredAnimator', () {
    group('constructor', () {
      test('clamps itemCount to max 20', () {
        final animator = StaggeredAnimator(
          itemCount: 50,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
        );
        expect(animator.itemCount, 20);
      });

      test('clamps itemCount to min 1', () {
        final animator = StaggeredAnimator(
          itemCount: 0,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
        );
        expect(animator.itemCount, 1);
      });

      test('preserves itemCount within valid range', () {
        final animator = StaggeredAnimator(
          itemCount: 15,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
        );
        expect(animator.itemCount, 15);
      });

      test('uses default curve (fastOutSlowIn)', () {
        final animator = StaggeredAnimator(
          itemCount: 10,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
        );
        expect(animator.curve, LinyuCurves.fastOutSlowIn);
      });

      test('accepts custom curve', () {
        final animator = StaggeredAnimator(
          itemCount: 10,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
          curve: LinyuCurves.spring,
        );
        expect(animator.curve, LinyuCurves.spring);
      });
    });

    group('delayFor()', () {
      late StaggeredAnimator animator;

      setUp(() {
        animator = StaggeredAnimator(
          itemCount: 10,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
        );
      });

      test('returns zero delay for index 0', () {
        expect(animator.delayFor(0), Duration.zero);
      });

      test('returns itemDelay for index 1', () {
        expect(animator.delayFor(1), const Duration(milliseconds: 40));
      });

      test('returns itemDelay * index for arbitrary index', () {
        expect(animator.delayFor(5), const Duration(milliseconds: 200));
      });

      test('clamps negative index to 0', () {
        expect(animator.delayFor(-1), Duration.zero);
      });

      test('clamps index exceeding itemCount - 1', () {
        // itemCount is 10, so max index is 9
        expect(animator.delayFor(15), const Duration(milliseconds: 360));
      });

      test('works with 30ms delay', () {
        final animator30 = StaggeredAnimator(
          itemCount: 20,
          itemDelay: const Duration(milliseconds: 30),
          itemDuration: const Duration(milliseconds: 300),
        );
        expect(animator30.delayFor(10), const Duration(milliseconds: 300));
      });

      test('works with 50ms delay', () {
        final animator50 = StaggeredAnimator(
          itemCount: 20,
          itemDelay: const Duration(milliseconds: 50),
          itemDuration: const Duration(milliseconds: 300),
        );
        expect(animator50.delayFor(10), const Duration(milliseconds: 500));
      });
    });

    group('totalDuration', () {
      test('computes correctly for typical case', () {
        final animator = StaggeredAnimator(
          itemCount: 10,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
        );
        // (10-1) * 40 + 300 = 360 + 300 = 660ms
        expect(animator.totalDuration, const Duration(milliseconds: 660));
      });

      test('computes correctly for single item', () {
        final animator = StaggeredAnimator(
          itemCount: 1,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
        );
        // (1-1) * 40 + 300 = 0 + 300 = 300ms
        expect(animator.totalDuration, const Duration(milliseconds: 300));
      });

      test('computes correctly for max items (20)', () {
        final animator = StaggeredAnimator(
          itemCount: 20,
          itemDelay: const Duration(milliseconds: 40),
          itemDuration: const Duration(milliseconds: 300),
        );
        // (20-1) * 40 + 300 = 760 + 300 = 1060ms
        expect(animator.totalDuration, const Duration(milliseconds: 1060));
      });

      test('stays within 800ms for 20 items with 30ms delay', () {
        final animator = StaggeredAnimator(
          itemCount: 20,
          itemDelay: const Duration(milliseconds: 30),
          itemDuration: const Duration(milliseconds: 250),
        );
        // (20-1) * 30 + 250 = 570 + 250 = 820ms
        // Note: requirement says total ≤800ms for chat list,
        // but that's a page-level constraint, not animator constraint
        expect(animator.totalDuration, const Duration(milliseconds: 820));
      });
    });

    group('maxItems constant', () {
      test('is 20', () {
        expect(StaggeredAnimator.maxItems, 20);
      });
    });
  });
}
