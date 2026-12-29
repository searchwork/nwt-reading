import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nwt_reading/src/base/presentation/plan.dart';
import 'package:nwt_reading/src/localization/app_localizations_getter.dart';
import 'package:nwt_reading/src/plans/entities/plan.dart';
import 'package:nwt_reading/src/plans/presentations/plan_edit_dialog.dart';
import 'package:nwt_reading/src/schedules/entities/schedule.dart';
import 'package:nwt_reading/src/schedules/presentations/day_card.dart';

class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key});

  static const routeName = '/schedule';

  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  int topDayIndex = 0;
  ScheduleKey? scheduleKey;

  void resetTopDayIndex(Bookmark? bookmark) => setState(
    () => topDayIndex = bookmark == null
        ? 0
        : max(
            0,
            bookmark.sectionIndex < 0
                ? bookmark.dayIndex - 1
                : bookmark.dayIndex,
          ),
  );

  @override
  Widget build(BuildContext context) {
    final planId = ModalRoute.of(context)!.settings.arguments as String;
    final plan = ref.watch(planProviderFamily(planId));
    final planNotifier = ref.read(planProviderFamily(planId).notifier);
    final asyncSchedule = ref.watch(scheduleProviderFamily(plan.scheduleKey));
    final progress = planNotifier.getProgress();
    const Key centerKey = ValueKey<String>('today');
    final controller = ScrollController();
    final deviationDays = planNotifier.getDeviationDays();
    final todayTargetIndex = planNotifier.todayTargetIndex();
    final targetDate = planNotifier.getTargetDate();
    final badgeColor = deviationDays >= 0 ? Colors.green : Colors.red;
    if (scheduleKey != plan.scheduleKey) {
      scheduleKey = plan.scheduleKey;
      resetTopDayIndex(plan.bookmark);
    }

    Widget? scheduleListBuilder(Schedule schedule, int index) {
      final day = schedule.days[index];
      final isCurrentDay = plan.bookmark.dayIndex == index;
      final isTargetDay = todayTargetIndex == index;
      final dividerColor = isCurrentDay
          ? badgeColor
          : Theme.of(context).colorScheme.primary;
      final remainingDays = planNotifier.getRemainingDays(
        Bookmark(dayIndex: index, sectionIndex: 0),
      );
      final date = plan.withTargetDate && remainingDays != null
          ? targetDate?.subtract(Duration(days: remainingDays))
          : null;
      final isBeginningOfMonth = date?.day == 1 || index == 0;
      final dayCard = Padding(
        padding: const EdgeInsets.only(left: 15.0, right: 15.0),
        child: DayCard(
          date: date,
          key: Key('day-$index'),
          planId: planId,
          day: day,
          dayIndex: index,
        ),
      );
      final dayCardWithDivider = (isCurrentDay || isTargetDay)
          ? Column(
              children: [
                Container(
                  padding: const EdgeInsets.only(left: 7, right: 15),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: dividerColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          key: Key(isCurrentDay ? 'current-day' : 'target-day'),
                          color: dividerColor,
                          thickness: 3,
                        ),
                      ),
                    ],
                  ),
                ),
                dayCard,
              ],
            )
          : dayCard;

      return date != null && plan.withTargetDate && isBeginningOfMonth
          ? Column(
              // crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Text(
                  MaterialLocalizations.of(context).formatMonthYear(date),
                  key: const Key('month'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                dayCardWithDivider,
              ],
            )
          : dayCardWithDivider;
    }

    return Scaffold(
      appBar: AppBar(
        title: deviationDays == 0
            ? Text(getPlanName(context, plan))
            : Badge(
                label: Text('${deviationDays.abs()}'),
                backgroundColor: badgeColor,
                offset: Offset(23, -5),
                child: Text(getPlanName(context, plan)),
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => showDialog<String>(
              context: context,
              builder: (BuildContext context) => PlanEditDialog(planId),
            ),
          ),
        ],
      ),
      body: switch (asyncSchedule) {
        AsyncValue(:final valueOrNull?) => Column(
          children: [
            LinearProgressIndicator(value: progress),
            if (plan.lastDate == null && plan.bookmark.dayIndex == 0)
              SafeArea(
                top: false,
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    context.loc.schedulePageContinueNotice,
                    key: const Key('continue-notice'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
            Flexible(
              child: CustomScrollView(
                controller: controller,
                center: centerKey,
                slivers: <Widget>[
                  SliverSafeArea(
                    top: false,
                    bottom: false,
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (BuildContext context, int index) =>
                            scheduleListBuilder(
                              valueOrNull,
                              topDayIndex - 1 - index,
                            ),
                        childCount: topDayIndex,
                      ),
                    ),
                  ),
                  SliverSafeArea(
                    key: centerKey,
                    top: false,
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (BuildContext context, int index) =>
                            scheduleListBuilder(
                              valueOrNull,
                              topDayIndex + index,
                            ),
                        childCount: valueOrNull.days.length - topDayIndex,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        AsyncValue(:final error?) => Text('Error: $error'),
        _ => const Center(child: CircularProgressIndicator()),
      },
      floatingActionButton: FloatingActionButton(
        tooltip: context.loc.schedulePageJumpToBookmarkTooltip,
        onPressed: () {
          resetTopDayIndex(plan.bookmark);
          controller.jumpTo(0.0);
        },
        child: const Icon(Icons.bookmark),
      ),
    );
  }
}
