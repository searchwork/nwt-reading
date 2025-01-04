import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nwt_reading/src/localization/events_localizations_getter.dart';

class EventWidget extends ConsumerWidget {
  const EventWidget(this.eventKey, {super.key});

  final String eventKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text.rich(
      style: Theme.of(context).textTheme.bodySmall,
      TextSpan(
        children: <TextSpan>[
          TextSpan(
              text:
                  '${context.eventsLoc.getEvent('${eventKey}_date')}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          TextSpan(
            text: ' ${context.eventsLoc.getEvent(eventKey)}',
          ),
        ],
      ),
    );
  }
}
