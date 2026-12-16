import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';
import '../premium/premium_banners.dart';
import '../premium/ad_free_hour.dart';

/// Lifetime Premium: a "Go Premium" header, then each perk as an icon row,
/// then one purchase button. Prices and ownership come only from Google Play.
class PremiumScreen extends ConsumerWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final settings = ref.watch(appSettingsProvider);
    final state = settings.premiumState;
    final owned = state == PremiumPurchaseState.purchased;
    final price = ref.watch(premiumPriceProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Hangout Premium')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            HangoutSpacing.md,
            HangoutSpacing.xs,
            HangoutSpacing.md,
            HangoutSpacing.lg,
          ),
          children: [
            _Header(owned: owned),
            const SizedBox(height: HangoutSpacing.md),
            Text(
              owned ? 'Your Premium perks' : 'What you get',
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: HangoutSpacing.xs),
            for (final perk in premiumPerks) _PerkRow(perk: perk, owned: owned),
            const SizedBox(height: HangoutSpacing.sm),
            Container(
              padding: const EdgeInsets.all(HangoutSpacing.sm),
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(HangoutRadii.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: c.textMuted,
                  ),
                  const SizedBox(width: HangoutSpacing.xs),
                  Expanded(
                    child: Text(
                      'Your music, radio, Studio editing and background play '
                      'stay free for everyone. Hangout may still show its own '
                      'sponsored picks.',
                      style: t.bodySmall?.copyWith(color: c.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: HangoutSpacing.lg),
            if (owned)
              Container(
                padding: const EdgeInsets.all(HangoutSpacing.md),
                decoration: BoxDecoration(
                  color: c.success.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(HangoutRadii.md),
                  border: Border.all(color: c.success.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: c.success),
                    const SizedBox(width: HangoutSpacing.sm),
                    const Expanded(
                      child: Text(
                        'Hangout Premium is active. Thank you!',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              if (state == PremiumPurchaseState.unavailable) ...[
                Container(
                  padding: const EdgeInsets.all(HangoutSpacing.md),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(HangoutRadii.md),
                  ),
                  child: const Text(
                    "Google Play purchases aren't available right now (no Play "
                    'Store, offline, or this install isn\'t from Google Play). '
                    'Nothing was charged.',
                  ),
                ),
                const SizedBox(height: HangoutSpacing.sm),
              ],
              if (state == PremiumPurchaseState.error) ...[
                Text(
                  'The purchase did not complete. Nothing was charged. Try again.',
                  style: TextStyle(color: c.error),
                ),
                const SizedBox(height: HangoutSpacing.sm),
              ],
              HangoutPrimaryButton(
                key: const Key('premium_buy'),
                label: state == PremiumPurchaseState.pending
                    ? 'Processing…'
                    : (price == null
                          ? 'Unlock lifetime via Google Play'
                          : 'Unlock lifetime · $price'),
                icon: Icons.workspace_premium_rounded,
                isLoading: state == PremiumPurchaseState.pending,
                onPressed: () =>
                    ref.read(appSettingsProvider.notifier).purchasePremium(),
              ),
              const SizedBox(height: 6),
              Text(
                'One payment through Google Play. No subscription.',
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: c.textMuted),
              ),
              const _AdFreeHour(),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: state == PremiumPurchaseState.pending
                      ? null
                      : () => ref
                            .read(appSettingsProvider.notifier)
                            .restorePremium(),
                  child: const Text('Restore purchase'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// P2-style header: a bold "Go Premium" band with the promise underneath.
class _Header extends StatelessWidget {
  const _Header({required this.owned});
  final bool owned;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: premiumGradient(c),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  owned ? 'You have Premium' : 'Go Premium',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  owned
                      ? 'Lifetime unlock on this Google account.'
                      : 'One payment. No subscription. Yours forever.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0E1018),
              border: Border.all(color: const Color(0xFFE3B341), width: 3),
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Color(0xFFF2CF72),
              size: 28,
            ),
          ),
        ],
      ),
    );
  }
}

class _PerkRow extends StatelessWidget {
  const _PerkRow({required this.perk, required this.owned});
  final PremiumPerk perk;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: perk.tint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(perk.icon, color: perk.tint, size: 22),
          ),
          const SizedBox(width: HangoutSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  perk.title,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  perk.detail,
                  style: t.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          if (owned)
            Icon(Icons.check_circle_rounded, color: c.success, size: 20),
        ],
      ),
    );
  }
}

/// Free alternative to Premium's "no ads": one rewarded ad, one hour.
class _AdFreeHour extends ConsumerWidget {
  const _AdFreeHour();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final until = ref.watch(
      appSettingsProvider.select((s) => s.trials[RewardKeys.premiumPass]),
    );
    if (until != null && until.isAfter(DateTime.now())) {
      final hh = until.hour.toString().padLeft(2, '0');
      final mm = until.minute.toString().padLeft(2, '0');
      return Padding(
        padding: const EdgeInsets.only(top: HangoutSpacing.xs),
        child: Text(
          'Ad-Free and Premium until $hh:$mm',
          textAlign: TextAlign.center,
          style: t.bodySmall?.copyWith(color: c.success),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: TextButton.icon(
        key: const Key('premium_ad_free_hour'),
        onPressed: () => showAdFreeHourDialog(context),
        icon: const Icon(Icons.play_circle_outline_rounded),
        label: const Text('Or watch a short video: Ad-Free for 1 hour'),
      ),
    );
  }
}
