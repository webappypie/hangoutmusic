import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/hangout_providers.dart';
import '../../design_system/tokens.dart';

/// What Lifetime Premium actually unlocks. Kept in one place so every banner
/// and the Premium page make the same, accurate promises. Sponsored
/// promotions from Hangout itself are not ads and show for everyone.
typedef PremiumPerk = ({
  IconData icon,
  String title,
  String detail,
  Color tint,
});

const premiumPerks = <PremiumPerk>[
  (
    icon: Icons.block_rounded,
    title: 'No ads',
    detail: 'Banner, in-list and full-screen ads are removed',
    tint: Color(0xFFE3B341),
  ),
  (
    icon: Icons.album_rounded,
    title: 'Creative players',
    detail: 'Turntable, Cassette, Vintage radio and Boombox',
    tint: Color(0xFFEF9F27),
  ),
  (
    icon: Icons.high_quality_rounded,
    title: 'Lossless exports',
    detail: 'Studio saves in WAV and 256 kbps',
    tint: Color(0xFF60A5FA),
  ),
  (
    icon: Icons.palette_outlined,
    title: 'Premium themes',
    detail: 'Ember, Monsoon, Gold and Neon',
    tint: Color(0xFFFF3EA5),
  ),
  (
    icon: Icons.bedtime_outlined,
    title: 'Sleep timer extras',
    detail: 'Fade-out, end of song and any length',
    tint: Color(0xFF34D399),
  ),
  (
    icon: Icons.equalizer_rounded,
    title: 'Your own EQ presets',
    detail: 'Save as many sound curves as you like',
    tint: Color(0xFFA78BFA),
  ),
];

/// Short form for compact banners.
final premiumBenefits = [for (final p in premiumPerks) (p.icon, p.title)];

LinearGradient premiumGradient(HangoutColors c) => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    c.accentPrimary,
    Color.alphaBlend(Colors.black.withValues(alpha: 0.45), c.accentPrimary),
  ],
);

/// Compact one-line Lifetime Premium banner for the bottom of Home.
class PremiumHomeBanner extends ConsumerWidget {
  const PremiumHomeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(appSettingsProvider.select((s) => s.isPremium))) {
      return const SizedBox.shrink();
    }
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final price = ref.watch(premiumPriceProvider).asData?.value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.md,
        HangoutSpacing.xl,
        HangoutSpacing.md,
        0,
      ),
      child: Semantics(
        button: true,
        label:
            'Hangout Premium, lifetime unlock${price == null ? '' : ', $price'}. One-time purchase.',
        excludeSemantics: true,
        child: Material(
          key: const Key('home_premium_banner'),
          borderRadius: BorderRadius.circular(HangoutRadii.lg),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(gradient: premiumGradient(c)),
            child: InkWell(
              onTap: () => context.push('/premium'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  12,
                  HangoutSpacing.sm,
                  12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: HangoutSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lifetime Premium',
                            style: t.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Pay once, keep it forever${price == null ? '' : ' · $price'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(HangoutRadii.pill),
                      ),
                      child: Text(
                        'Unlock',
                        style: t.labelLarge?.copyWith(
                          color: c.accentPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Premium card for Settings: benefits + call to action, or "active" state.
class PremiumSettingsCard extends ConsumerWidget {
  const PremiumSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final premium = ref.watch(appSettingsProvider.select((s) => s.isPremium));
    final price = ref.watch(premiumPriceProvider).asData?.value;
    const white = Colors.white;
    return Material(
      key: const Key('settings_premium_card'),
      borderRadius: BorderRadius.circular(HangoutRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(gradient: premiumGradient(c)),
        child: InkWell(
          onTap: () => context.push('/premium'),
          child: Padding(
            padding: const EdgeInsets.all(HangoutSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: white,
                      size: 28,
                    ),
                    const SizedBox(width: HangoutSpacing.xs),
                    Expanded(
                      child: Text(
                        premium ? 'Premium is active' : 'Hangout Premium',
                        style: t.titleLarge?.copyWith(
                          color: white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (!premium)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(
                            HangoutRadii.pill,
                          ),
                        ),
                        child: Text(
                          'LIFETIME',
                          style: t.labelSmall?.copyWith(
                            color: white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: HangoutSpacing.sm),
                for (final (icon, text) in premiumBenefits)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          size: 18,
                          color: white.withValues(alpha: 0.9),
                        ),
                        const SizedBox(width: HangoutSpacing.xs),
                        Expanded(
                          child: Text(
                            text,
                            style: t.bodyMedium?.copyWith(color: white),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: HangoutSpacing.xs),
                Text(
                  premium
                      ? 'Thank you for supporting Hangout.'
                      : 'One-time purchase${price == null ? '' : ' · $price'}. No subscription. Radio and your music stay free.',
                  style: t.bodySmall?.copyWith(
                    color: white.withValues(alpha: 0.85),
                  ),
                ),
                if (!premium) ...[
                  const SizedBox(height: HangoutSpacing.sm),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: white,
                      foregroundColor: c.accentPrimary,
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: () => context.push('/premium'),
                    child: const Text(
                      'See Lifetime Premium',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
