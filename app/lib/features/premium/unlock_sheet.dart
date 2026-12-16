import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ads/ad_pacing.dart';
import '../../core/ads/ads_service.dart';
import '../../core/models/player_style.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

/// Something a rewarded ad can unlock for a while (Premium unlocks it all).
class UnlockOffer {
  const UnlockOffer({
    required this.title,
    required this.icon,
    required this.reward,
    required this.unlockedMessage,
    required this.placementKey,
    required this.grant,
  });

  final String title;
  final IconData icon;

  /// What one ad gives, e.g. "Free for 24 hours".
  final String reward;
  final String unlockedMessage;
  final String placementKey;
  final void Function(WidgetRef ref) grant;

  factory UnlockOffer.theme(HangoutPalette p) => UnlockOffer(
    title: '${p.label} theme',
    icon: Icons.palette_outlined,
    reward: 'Free for 24 hours',
    unlockedMessage: '${p.label} unlocked for 24 hours',
    placementKey: AdPlacements.rewardTheme,
    grant: (ref) {
      final n = ref.read(appSettingsProvider.notifier);
      n.grantTrial(RewardKeys.theme(p), const Duration(hours: 24));
      n.setPalette(p);
    },
  );

  factory UnlockOffer.player(PlayerStyle s) => UnlockOffer(
    title: '${s.label} player',
    icon: Icons.album_rounded,
    reward: 'Free for 24 hours',
    unlockedMessage: '${s.label} unlocked for 24 hours',
    placementKey: AdPlacements.rewardPlayer,
    grant: (ref) {
      final n = ref.read(appSettingsProvider.notifier);
      n.grantTrial(RewardKeys.player(s), const Duration(hours: 24));
      n.setPlayerStyle(s);
    },
  );

  static final export = UnlockOffer(
    title: 'Lossless export',
    icon: Icons.high_quality_rounded,
    reward: 'One WAV or 256 kbps export',
    unlockedMessage: 'One lossless export unlocked',
    placementKey: AdPlacements.rewardExport,
    grant: (ref) => ref.read(appSettingsProvider.notifier).grantExportCredit(),
  );

  static final sleep = UnlockOffer(
    title: 'Sleep timer extras',
    icon: Icons.bedtime_outlined,
    reward: 'Free for tonight (12 hours)',
    unlockedMessage: 'Sleep timer extras unlocked for 12 hours',
    placementKey: AdPlacements.rewardSleep,
    grant: (ref) => ref
        .read(appSettingsProvider.notifier)
        .grantTrial(RewardKeys.sleepExtras, const Duration(hours: 12)),
  );

  static final adFree = UnlockOffer(
    title: 'No ads for 1 hour',
    icon: Icons.block_rounded,
    reward: 'No banner or full-screen ads for 1 hour',
    unlockedMessage: 'No ads for the next hour',
    placementKey: AdPlacements.rewardAdFree,
    grant: (ref) => ref
        .read(appSettingsProvider.notifier)
        .grantTrial(RewardKeys.adFree, const Duration(hours: 1)),
  );
}

/// "Get Premium" or "Watch a short ad". Returns true when unlocked by an ad.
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
        widget.offer.grant(ref);
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.pop(context, true);
        messenger?.showSnackBar(
          SnackBar(content: Text(widget.offer.unlockedMessage)),
        );
      case RewardOutcome.notFinished:
        setState(() {
          _busy = false;
          _message = 'Watch the whole ad to unlock it. Nothing was unlocked.';
        });
      case RewardOutcome.unavailable:
        setState(() {
          _busy = false;
          _message = 'No ad is available right now. Try again later.';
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
              label: 'Get Premium',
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
                            'Watch a short ad',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${offer.reward} · $left left today',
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
                    : "Free unlocks with an ad aren't available right now.",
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
