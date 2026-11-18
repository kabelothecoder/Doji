import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/platform/platform_info.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../panic/data/market_pause.dart';
import '../data/home_store.dart';

/// The bell on Home: what doji set on this device (1b check-again reminders,
/// check-ins) and when the panic flow's pause ends. Upcoming first.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = clock.now();
    final pause = ref.watch(marketPauseProvider);
    final all = [
      if (pause != null)
        Notice(
          kind: NoticeKind.pauseEnd,
          title: 'market views come back',
          body: 'your 24-hour pause ends. take it slow.',
          at: pause,
        ),
      ...ref.watch(noticeLogProvider).where((n) => n.kind != NoticeKind.pauseEnd),
    ];
    final upcoming = all.where((n) => n.at.isAfter(now)).toList()..sort((a, b) => a.at.compareTo(b.at));
    final earlier = all.where((n) => !n.at.isAfter(now)).toList()..sort((a, b) => b.at.compareTo(a.at));
    final margin = PlatformInfo.isAndroid ? DojiSpace.screenMarginAndroid : DojiSpace.screenMargin;
    return Scaffold(
      backgroundColor: DojiColors.bg,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(margin, 8, margin, 32),
          children: [
            Row(
              children: [
                DojiIconButton(
                  icon: Icons.arrow_back,
                  semanticLabel: 'back',
                  onPressed: () => context.canPop() ? context.pop() : context.go(Routes.home),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Semantics(header: true, child: Text('notifications', style: DojiType.title)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (all.isEmpty)
              const TerminalLine(
                'nothing here yet. reminders, check-ins and the end of a pause show up here.',
              ),
            for (final (title, list) in [('UPCOMING', upcoming), ('EARLIER', earlier)])
              if (list.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 8),
                  child: Text(title, style: DojiType.label),
                ),
                for (final n in list) _NoticeRow(n),
              ],
          ],
        ),
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow(this.n);

  final Notice n;

  @override
  Widget build(BuildContext context) {
    final at = n.at.toLocal();
    final when = '${at.day}/${at.month} · ${TimeOfDay.fromDateTime(at).format(context)}';
    return Semantics(
      container: true,
      label: '${n.kind.label}, ${n.title}, ${n.body}, $when',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: DojiColors.divider)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${n.kind.label} · $when', style: DojiType.hint),
              const SizedBox(height: 4),
              Text(n.title, style: DojiType.body.copyWith(color: DojiColors.textPrimary)),
              Text(n.body, style: DojiType.callout),
            ],
          ),
        ),
      ),
    );
  }
}
