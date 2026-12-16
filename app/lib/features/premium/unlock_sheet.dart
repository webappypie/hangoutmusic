import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ads/ad_pacing.dart';
import '../../core/ads/ads_service.dart';
import '../../core/models/player_style.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';
import 'ad_free_hour.dart';

/// A Premium feature a free user tapped. The sheet offers Premium, or one
/// rewarded ad for the Ad-Free hour (no ads + everything Premium for 1 hour);
/// [apply] then switches the tapped feature on.
class UnlockOffer {
  const UnlockOffer({
    required this.title,
    required this.icon,
    required this.placementKey,
    this.apply,
  });

  final String title;
  final IconData icon;
  final String placementKey;
  final void Function(WidgetRef ref)? apply;

  factory UnlockOffer.theme(HangoutPalette p) => UnlockOffer(
    title: '${p.label} theme',
    icon: Icons.palette_outlined,
    placementKey: AdPlacements.rewardTheme,
    apply: (ref) => ref.read(appSettingsProvider.notifier).setPalette(p),
  );

  factory UnlockOffer.player(PlayerStyle s) => UnlockOffer(
    title: '${s.label} player',
    icon: Icons.album_rounded,
    placementKey: AdPlacements.rewardPlayer,
    apply: (ref) => ref.read(appSettingsProvider.notifier).setPlayerStyle(s),
  );

  static const export = UnlockOffer(
    title: 'Lossless export',
    icon: Icons.high_quality_rounded,
    placementKey: AdPlacements.rewardExport,
  );

  static const sleep = UnlockOffer(
    title: 'Sleep timer extras',
    icon: Icons.bedtime_outlined,
    placementKey: AdPlacements.rewardSleep,
  );
}

/// "Go with Premium" or "Use Ad-Free for 1 hour". True when unlocked by an ad.
Future<bool> showUnlockSheet(BuildContext context, UnlockOffer offer) async {
  final rootContext = Navigator.of(context, rootNavigator: true).context;
  final unlocked = await showModalBottomSheet<bool>(
    context: rootContext,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => UnlockSheet(offer: offer),
  );
  return unlocked ?? false;
}

class UnlockSheet extends ConsumerStatefulWidget {
  const UnlockSheet({super.key, required this.offer});
  final UnlockOffer offer;

  @override
  ConsumerState<UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends ConsumerState<UnlockSheet> {
  bool _busy = false;
  String? _message;

  Future<void> _watch() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final outcome = await showRewardedAd(
      context,
      ref,
      widget.offer.placementKey,
    );
    if (!mounted) return;
    switch (outcome) {
      case RewardOutcome.granted:
        grantAdFreeHour(ref);
        widget.offer.apply?.call(ref);
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.pop(context, true);
        messenger?.showSnackBar(
          const SnackBar(
            content: Text('Ad-Free and all Premium features on for 1 hour'),
          ),
        );
      case RewardOutcome.notFinished:
        setState(() {
          _busy = false;
          _message = 'Watch the whole video to unlock. Nothing was unlocked.';
        });
      case RewardOutcome.unavailable:
        setState(() {
          _busy = false;
          _message = 'No video is available right now. Try again later.';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final offer = widget.offer;
    final canWatch = rewardedAdAvailable(ref);
    final left = ref
        .read(adPacingProvider.notifier)
        .rewardedLeft(ref.read(adLimitsProvider));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(HangoutSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: c.accentSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(offer.icon, color: c.accentPrimary),
                ),
                const SizedBox(width: HangoutSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unlock ${offer.title}',
                        style: t.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Part of Hangout Premium',
                        style: t.bodySmall?.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: HangoutSpacing.lg),
            HangoutPrimaryButton(
              key: const Key('unlock_premium'),
              label: 'Go with Premium',
              icon: Icons.workspace_premium_rounded,
              onPressed: _busy
                  ? null
                  : () {
                      final router = GoRouter.of(context);
                      Navigator.pop(context, false);
                      router.push('/premium');
                    },
            ),
            const SizedBox(height: HangoutSpacing.sm),
            if (canWatch)
              OutlinedButton(
                key: const Key('unlock_watch_ad'),
                onPressed: _busy ? null : _watch,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(HangoutRadii.pill),
                  ),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Use Ad-Free for 1 hour',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Watch a short video · no ads + all Premium · '
                            '$left left today',
                            style: t.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
              )
            else
              Text(
                ref.read(appSettingsProvider).isPremium
                    ? 'You already have Premium.'
                    : "The free Ad-Free hour isn't available right now.",
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: c.textMuted),
              ),
            if (_message != null) ...[
              const SizedBox(height: HangoutSpacing.sm),
              Text(
                _message!,
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: c.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
