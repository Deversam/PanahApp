import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/widget/panah_mark.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Empty state, PanahGozar style: the P under a gateway arch, one clear
/// recovery action (add a profile) — never a dead end.
class EmptyProfilesHomeBody extends HookConsumerWidget {
  const EmptyProfilesHomeBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);

    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 132,
              height: 132,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1D3A66), Color(0xFF0E1B33)],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(66), bottom: Radius.circular(32)),
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: .5)),
              ),
              child: const PanahMark(color: Colors.white),
            ),
            const Gap(22),
            Text(
              t.dialogs.noActiveProfile.msg,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const Gap(18),
            FilledButton.icon(
              onPressed: () async {
                await ref.read(Preferences.introCompleted.notifier).update(false);
                if (context.mounted) context.go('/intro');
              },
              icon: const Icon(Icons.login_rounded),
              label: const Text('ورود به حساب'),
            ),
          ],
        ),
      ),
    );
  }
}
