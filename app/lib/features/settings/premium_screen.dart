import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class PremiumScreen extends ConsumerWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final state = settings.premiumState;

    return Scaffold(
      appBar: AppBar(title: const Text('Hangout Premium')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(HangoutSpacing.lg),
          children: [
            Container(
              padding: const EdgeInsets.all(HangoutSpacing.xl),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(HangoutRadii.lg),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.accentPrimary, const Color(0xFF2B145A)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                  const SizedBox(height: HangoutSpacing.sm),
                  const Text(
                    'Lifetime Unlock',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'One-time purchase. No recurring subscription. Local playback always stays free.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: HangoutSpacing.lg),

            const _BenefitRow(text: 'No ads, anywhere'),
            const _BenefitRow(text: 'Unlimited custom equalizer presets'),
            const _BenefitRow(
              text: 'Support an independent, privacy-first app',
            ),
            const _BenefitRow(
              text: 'Radio, your music and background play stay free for everyone',
            ),
            const SizedBox(height: HangoutSpacing.xl),

            if (state == PremiumPurchaseState.purchased) ...[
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
                        'Hangout Premium is active on your account.',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              if (state == PremiumPurchaseState.unavailable) ...[
                Container(
                  padding: const EdgeInsets.all(HangoutSpacing.md),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(HangoutRadii.md),
                  ),
                  child: const Text(
                    "Purchases aren't available in this build yet. Nothing was charged. "
                    'Radio, your music and background playback stay free either way.',
                  ),
                ),
                const SizedBox(height: HangoutSpacing.sm),
              ],
              HangoutPrimaryButton(
                label: state == PremiumPurchaseState.pending
                    ? 'Processing...'
                    : 'Unlock Lifetime via Google Play',
                isLoading: state == PremiumPurchaseState.pending,
                onPressed: () =>
                    ref.read(appSettingsProvider.notifier).purchasePremium(),
              ),
              const SizedBox(height: HangoutSpacing.xs),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: state == PremiumPurchaseState.pending
                      ? null
                      : () => ref
                            .read(appSettingsProvider.notifier)
                            .restorePremium(),
                  child: const Text('Restore Previous Purchase'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: HangoutSpacing.sm),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            color: c.accentSecondary,
            size: 20,
          ),
          const SizedBox(width: HangoutSpacing.sm),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
