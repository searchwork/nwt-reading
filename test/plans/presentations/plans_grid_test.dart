import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nwt_reading/generated/gen_l10n/app_localizations.dart';
import 'package:nwt_reading/src/base/entities/incomplete_notifier.dart';
import 'package:nwt_reading/src/plans/entities/plans.dart';
import 'package:nwt_reading/src/plans/presentations/plans_grid.dart';
import 'package:nwt_reading/src/schedules/entities/schedule.dart';
import 'package:nwt_reading/src/schedules/entities/schedules.dart';

import '../../test_data.dart';

class _SeededPlansNotifier extends PlansNotifier {
  @override
  Plans build() => testPlans;
}

class _SeededSchedulesNotifier extends IncompleteNotifier<Schedules> {
  @override
  Future<Schedules> build() async => Schedules({
    for (final plan in testPlans.plans)
      plan.scheduleKey: Schedule([Day(const []), Day(const [])]),
  });
}

Widget _buildPlansGridApp({required Size size, required EdgeInsets padding}) {
  return ProviderScope(
    overrides: [
      plansProvider.overrideWith(_SeededPlansNotifier.new),
      schedulesProvider.overrideWith(_SeededSchedulesNotifier.new),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('en')],
      home: MediaQuery(
        data: MediaQueryData(size: size, padding: padding),
        child: const Scaffold(body: PlansGrid(key: Key('plans-grid'))),
      ),
    ),
  );
}

void main() {
  testWidgets('preserves uniform grid padding when safe-area insets are zero', (
    tester,
  ) async {
    const viewportSize = Size(480, 600);
    tester.view.physicalSize = viewportSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _buildPlansGridApp(size: viewportSize, padding: EdgeInsets.zero),
    );
    await tester.pumpAndSettle();

    final firstPlanKey = Key('plan-${testPlans.plans.first.id}');
    final lastPlanKey = Key('plan-${testPlans.plans.last.id}');
    final firstCardRect = tester.getRect(find.byKey(firstPlanKey));

    expect(firstCardRect.left, equals(20));
    expect(firstCardRect.top, equals(20));
    expect(firstCardRect.right, equals(viewportSize.width - 20));

    final scrollable = find.byType(Scrollable);
    await tester.scrollUntilVisible(
      find.byKey(lastPlanKey),
      300,
      scrollable: scrollable,
    );
    await tester.drag(scrollable, const Offset(0, -1000));
    await tester.pumpAndSettle();

    final lastCardRect = tester.getRect(find.byKey(lastPlanKey));
    expect(lastCardRect.bottom, equals(viewportSize.height - 20));
  });

  testWidgets(
    'combines grid padding with bottom and horizontal insets without adding top padding',
    (tester) async {
      const viewportSize = Size(480, 600);
      const insets = EdgeInsets.only(top: 24, left: 48, right: 32, bottom: 34);
      tester.view.physicalSize = viewportSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _buildPlansGridApp(size: viewportSize, padding: insets),
      );
      await tester.pumpAndSettle();

      final firstPlanKey = Key('plan-${testPlans.plans.first.id}');
      final lastPlanKey = Key('plan-${testPlans.plans.last.id}');
      final firstCardRect = tester.getRect(find.byKey(firstPlanKey));

      expect(firstCardRect.left, equals(20 + insets.left));
      expect(firstCardRect.top, equals(20));
      expect(
        firstCardRect.right,
        equals(viewportSize.width - 20 - insets.right),
      );

      final scrollable = find.byType(Scrollable);
      await tester.scrollUntilVisible(
        find.byKey(lastPlanKey),
        300,
        scrollable: scrollable,
      );
      await tester.drag(scrollable, const Offset(0, -1000));
      await tester.pumpAndSettle();

      final lastCardRect = tester.getRect(find.byKey(lastPlanKey));
      expect(
        lastCardRect.bottom,
        equals(viewportSize.height - 20 - insets.bottom),
      );
    },
  );
}
