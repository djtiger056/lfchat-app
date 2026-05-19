import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linyu_mobile/utils/performance/ticker_mode_wrapper.dart';

void main() {
  group('TickerModeWrapper', () {
    testWidgets('enables ticker when isActive is true', (tester) async {
      bool? tickerEnabled;

      await tester.pumpWidget(
        MaterialApp(
          home: TickerModeWrapper(
            isActive: true,
            child: Builder(
              builder: (context) {
                tickerEnabled = TickerMode.of(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      expect(tickerEnabled, isTrue);
    });

    testWidgets('disables ticker when isActive is false', (tester) async {
      bool? tickerEnabled;

      await tester.pumpWidget(
        MaterialApp(
          home: TickerModeWrapper(
            isActive: false,
            child: Builder(
              builder: (context) {
                tickerEnabled = TickerMode.of(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      expect(tickerEnabled, isFalse);
    });

    testWidgets('pauses animation when isActive changes to false',
        (tester) async {
      final activeNotifier = ValueNotifier<bool>(true);

      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: activeNotifier,
            builder: (context, isActive, _) {
              return TickerModeWrapper(
                isActive: isActive,
                child: const _AnimatedTestWidget(),
              );
            },
          ),
        ),
      );

      // Animation should be running
      await tester.pump(const Duration(milliseconds: 100));
      final state1 = tester.state<_AnimatedTestWidgetState>(
        find.byType(_AnimatedTestWidget),
      );
      expect(state1.controller.isAnimating, isTrue);

      // Deactivate - animation should pause
      activeNotifier.value = false;
      await tester.pump();

      expect(state1.controller.isAnimating, isFalse);
    });

    testWidgets('resumes animation when isActive changes back to true',
        (tester) async {
      final activeNotifier = ValueNotifier<bool>(true);

      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: activeNotifier,
            builder: (context, isActive, _) {
              return TickerModeWrapper(
                isActive: isActive,
                child: const _AnimatedTestWidget(),
              );
            },
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));

      // Deactivate
      activeNotifier.value = false;
      await tester.pump();

      final state = tester.state<_AnimatedTestWidgetState>(
        find.byType(_AnimatedTestWidget),
      );
      expect(state.controller.isAnimating, isFalse);

      // Reactivate
      activeNotifier.value = true;
      await tester.pump();

      expect(state.controller.isAnimating, isTrue);
    });

    testWidgets('works in IndexedStack scenario', (tester) async {
      int currentIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: [
                  IndexedStack(
                    index: currentIndex,
                    children: [
                      TickerModeWrapper(
                        isActive: currentIndex == 0,
                        child: Builder(
                          builder: (context) {
                            return Text(
                              'Page 0: ${TickerMode.of(context)}',
                            );
                          },
                        ),
                      ),
                      TickerModeWrapper(
                        isActive: currentIndex == 1,
                        child: Builder(
                          builder: (context) {
                            return Text(
                              'Page 1: ${TickerMode.of(context)}',
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton(
                    onPressed: () => setState(() => currentIndex = 1),
                    child: const Text('Switch'),
                  ),
                ],
              );
            },
          ),
        ),
      );

      // Page 0 active, Page 1 inactive
      expect(find.text('Page 0: true'), findsOneWidget);
      expect(find.text('Page 1: false'), findsOneWidget);

      // Switch to page 1
      await tester.tap(find.text('Switch'));
      await tester.pump();

      expect(find.text('Page 0: false'), findsOneWidget);
      expect(find.text('Page 1: true'), findsOneWidget);
    });
  });
}

/// Test widget with an animation controller to verify TickerMode behavior
class _AnimatedTestWidget extends StatefulWidget {
  const _AnimatedTestWidget();

  @override
  State<_AnimatedTestWidget> createState() => _AnimatedTestWidgetState();
}

class _AnimatedTestWidgetState extends State<_AnimatedTestWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Opacity(
          opacity: controller.value,
          child: const SizedBox(width: 100, height: 100),
        );
      },
    );
  }
}
