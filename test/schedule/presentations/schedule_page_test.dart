import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nwt_reading/generated/gen_l10n/app_localizations.dart';
import 'package:nwt_reading/generated/gen_l10n/locations_localizations.dart';
import 'package:nwt_reading/src/base/entities/incomplete_notifier.dart';
import 'package:nwt_reading/src/plans/entities/plan.dart';
import 'package:nwt_reading/src/plans/entities/plans.dart';
import 'package:nwt_reading/src/schedules/entities/schedule.dart';
import 'package:nwt_reading/src/schedules/entities/schedules.dart';
import 'package:nwt_reading/src/schedules/presentations/schedule_page.dart';

const _testScheduleKey = ScheduleKey(
  type: ScheduleType.chronological,
  duration: ScheduleDuration.y1,
  version: '1.0',
);

const _testPlan = Plan(
  id: 'schedule-safe-area-test-plan',
  name: 'Test Plan',
  scheduleKey: _testScheduleKey,
  language: 'en',
  bookmark: Bookmark(dayIndex: 5, sectionIndex: 0),
  withTargetDate: false,
  showEvents: false,
  showLocations: false,
);

const _dayCount = 30;

final _testSchedule = Schedule([
  for (var i = 0; i < _dayCount; i++)
    Day([
      Section(
        bookIndex: 0,
        chapter: i + 1,
        endChapter: i + 1,
        ref: 'Gen. ${i + 1}',
        startIndex: i,
        endIndex: i,
        url: 'https://www.jw.org',
        events: const [],
        locations: const [],
      ),
    ]),
]);

class _SeededPlansNotifier extends PlansNotifier {
  @override
  Plans build() => Plans(const [_testPlan]);
}

class _SeededSchedulesNotifier extends IncompleteNotifier<Schedules> {
  @override
  Future<Schedules> build() async =>
      Schedules({_testScheduleKey: _testSchedule});
}

Widget _buildScheduleApp({required Size size, required EdgeInsets padding}) {
  return ProviderScope(
    overrides: [
      plansProvider.overrideWith(_SeededPlansNotifier.new),
      schedulesProvider.overrideWith(_SeededSchedulesNotifier.new),
    ],
    child: MaterialApp(
      key: ValueKey(padding),
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        LocationsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      onGenerateRoute: (routeSettings) => MaterialPageRoute<void>(
        settings: RouteSettings(
          name: SchedulePage.routeName,
          arguments: _testPlan.id,
        ),
        builder: (context) => MediaQuery(
          data: MediaQueryData(size: size, padding: padding),
          child: const SchedulePage(),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'clears bottom and horizontal safe-area insets on both slivers without doubling top padding',
    (tester) async {
      const viewportSize = Size(480, 600);
      const insets = EdgeInsets.only(top: 24, left: 48, right: 32, bottom: 34);
      final firstDayKey = const Key('day-0');
      final centerDayKey = const Key('day-5');
      final lastDayKey = const Key('day-${_dayCount - 1}');

      tester.view.physicalSize = viewportSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Measure baseline with zero insets.
      await tester.pumpWidget(
        _buildScheduleApp(size: viewportSize, padding: EdgeInsets.zero),
      );
      await tester.pumpAndSettle();

      final zeroAppBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
      final zeroProgressTop = tester
          .getTopLeft(find.byType(LinearProgressIndicator))
          .dy;
      final zeroCenterDayRect = tester.getRect(find.byKey(centerDayKey));

      expect(zeroProgressTop, equals(zeroAppBarBottom));

      // Now pump with non-zero Android 16 edge-to-edge insets.
      await tester.pumpWidget(
        _buildScheduleApp(size: viewportSize, padding: insets),
      );
      await tester.pumpAndSettle();

      final appBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
      final progressTop = tester
          .getTopLeft(find.byType(LinearProgressIndicator))
          .dy;
      final centerDayRect = tester.getRect(find.byKey(centerDayKey));

      // Top inset stays in AppBar; no duplicate top padding below AppBar.
      expect(progressTop, equals(appBarBottom));

      // Center sliver clears horizontal cutouts.
      expect(centerDayRect.left, equals(zeroCenterDayRect.left + insets.left));
      expect(
        centerDayRect.right,
        equals(zeroCenterDayRect.right - insets.right),
      );

      // Upper sliver (before topDayIndex) also clears horizontal cutouts.
      final scrollable = find.byType(Scrollable);
      await tester.scrollUntilVisible(
        find.byKey(firstDayKey),
        -300,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();

      final firstDayRect = tester.getRect(find.byKey(firstDayKey));
      expect(firstDayRect.left, equals(zeroCenterDayRect.left + insets.left));
      expect(
        firstDayRect.right,
        equals(zeroCenterDayRect.right - insets.right),
      );

      // Final day card clears the bottom inset when scrolled to the end.
      await tester.scrollUntilVisible(
        find.byKey(lastDayKey),
        300,
        scrollable: scrollable,
      );
      await tester.drag(scrollable, const Offset(0, -1000));
      await tester.pumpAndSettle();

      final lastDayRect = tester.getRect(find.byKey(lastDayKey));
      expect(lastDayRect.bottom, equals(viewportSize.height - insets.bottom));
    },
  );
}
