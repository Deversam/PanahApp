import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/utils/preferences_utils.dart';
import 'package:hiddify/core/widget/animated_text.dart';
import 'package:hiddify/features/stats/notifier/stats_notifier.dart';
import 'package:hiddify/features/stats/widget/stats_card.dart';
import 'package:hiddify/utils/number_formatters.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

final showAllSidebarStatsProvider = PreferencesNotifier.createAutoDispose("show_all_sidebar_stats", false);

class SideBarStatsOverview extends HookConsumerWidget {
  const SideBarStatsOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    // the four numbers shown, and nothing else of the core's status: it comes every second with
    // its memory and goroutine counts, which change every time, and each rebuild here is a frame
    final (uplink, downlink, uplinkTotal, downlinkTotal) = ref.watch(
      statsNotifierProvider.select((stats) {
        final s = stats.asData?.value;
        return s == null
            ? (0, 0, 0, 0)
            : (s.uplink.toInt(), s.downlink.toInt(), s.uplinkTotal.toInt(), s.downlinkTotal.toInt());
      }),
    );
    final showAll = ref.watch(showAllSidebarStatsProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(2.0),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: Theme.of(context).textTheme.labelSmall,
              ),
              onPressed: () {
                ref.read(showAllSidebarStatsProvider.notifier).update(!showAll);
              },
              icon: AnimatedRotation(
                turns: showAll ? 1 : 0.5,
                duration: kAnimationDuration,
                child: const Icon(Icons.expand_more_rounded, size: 16),
              ),
              label: AnimatedText(showAll ? t.common.showLess : t.common.showMore),
            ),
          ),
          const Gap(8),
          AnimatedCrossFade(
            crossFadeState: showAll ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: kAnimationDuration,
            firstChild: StatsCard(
              title: t.components.stats.traffic,
              stats: [
                (
                  label: const Icon(Icons.vertical_align_bottom_rounded),
                  data: Text(downlink.speed()),
                  semanticLabel: t.components.stats.speed,
                ),
                (
                  label: const Icon(Icons.swap_vert_rounded),
                  data: Text(downlinkTotal.size()),
                  semanticLabel: t.components.stats.totalTransferred,
                ),
              ],
            ),
            secondChild: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatsCard(
                  title: t.components.stats.trafficLive,
                  stats: [
                    (
                      label: const Icon(Icons.arrow_upward_rounded, size: 17, color: Color(0xFF2F5FD0)),
                      data: Text(uplink.speed()),
                      semanticLabel: t.components.stats.uplink,
                    ),
                    (
                      label: Icon(Icons.arrow_downward_rounded, size: 17, color: Theme.of(context).colorScheme.tertiary),
                      data: Text(downlink.speed()),
                      semanticLabel: t.components.stats.downlink,
                    ),
                  ],
                ),
                const Gap(8),
                StatsCard(
                  title: t.components.stats.trafficTotal,
                  stats: [
                    (
                      label: const Icon(Icons.arrow_upward_rounded, size: 17, color: Color(0xFF2F5FD0)),
                      data: Text(uplinkTotal.size()),
                      semanticLabel: t.components.stats.uplink,
                    ),
                    (
                      label: Icon(Icons.arrow_downward_rounded, size: 17, color: Theme.of(context).colorScheme.tertiary),
                      data: Text(downlinkTotal.size()),
                      semanticLabel: t.components.stats.downlink,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
