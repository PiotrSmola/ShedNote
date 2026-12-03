// Today's date as app state: read from the clock at start and refreshed when the app comes back to the
// foreground on a new day, so date-based lists (Start, reminders) never stay on yesterday.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import 'dates.dart';

class TodayController extends Notifier<DateTime> {
  @override
  DateTime build() => dateOnly(ref.watch(clockProvider)());

  void refresh() {
    final now = dateOnly(ref.read(clockProvider)());
    if (now != state) state = now;
  }
}

final todayProvider = NotifierProvider<TodayController, DateTime>(TodayController.new);

class TodayRefresher extends ConsumerStatefulWidget {
  const TodayRefresher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TodayRefresher> createState() => _TodayRefresherState();
}

class _TodayRefresherState extends ConsumerState<TodayRefresher> {
  late final AppLifecycleListener _listener = AppLifecycleListener(
    onResume: () => ref.read(todayProvider.notifier).refresh(),
  );

  @override
  void initState() {
    super.initState();
    _listener;
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
