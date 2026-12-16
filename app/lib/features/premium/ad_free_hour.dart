import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ads/ads_service.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/tokens.dart';

/// One rewarded ad: no ads and every Premium feature for this long.
const adFreeHourLength = Duration(hours: 1);

/// The last minutes of the hour show in amber.
const adFreeExpiringSoon = Duration(minutes: 5);

/// Grants the hour (no ads + everything Premium).
void grantAdFreeHour(WidgetRef ref) => ref
    .read(appSettingsProvider.notifier)
    .grantTrial(RewardKeys.premiumPass, adFreeHourLength);

String _clock(Duration d) {
  final safe = d.isNegative ? Duration.zero : d;
  final mm = safe.inMinutes.toString().padLeft(2, '0');
  final ss = (safe.inSeconds % 60).toString().padLeft(2, '0');
  return '$mm:$ss';
}

// ---------------------------------------------------------------------------
// Header pill: "Ad-Free for 1 Hour" → green "59:42 Ad-Free" → amber at the end.

class AdFreeHourPill extends ConsumerStatefulWidget {
  const AdFreeHourPill({super.key});

  @override
  ConsumerState<AdFreeHourPill> createState() => _AdFreeHourPillState();
}

class _AdFreeHourPillState extends ConsumerState<AdFreeHourPill> {
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _syncTicker(bool active) {
    if (active && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!active && _tick != null) {
      _tick!.cancel();
      _tick = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final end = settings.trials[RewardKeys.premiumPass];
    final active = settings.premiumPassActive && end != null;
    _syncTicker(active && !settings.isPremium);
    if (settings.isPremium) return const SizedBox.shrink();

    return ValueListenableBuilder<bool>(
      valueListenable: ref.read(adsServiceProvider).ready,
      builder: (context, _, _) {
        if (active) return _active(end.difference(DateTime.now()));
        if (!rewardedAdAvailable(ref)) return const SizedBox.shrink();
        return _offer();
      },
    );
  }

  Widget _offer() {
    final c = context.colors;
    return _Pill(
      key: const Key('home_ad_free_pill'),
      color: c.accentPrimary,
      semantics: 'Ad-Free for 1 hour. Watch a short ad.',
      onTap: () => showAdFreeHourDialog(context),
      leading: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.accentPrimary,
        ),
        child: Icon(Icons.play_arrow_rounded, size: 20, color: c.onAccent),
      ),
      top: 'Ad-Free',
      bottom: 'for 1 Hour',
    );
  }

  Widget _active(Duration left) {
    final c = context.colors;
    final ending = left <= adFreeExpiringSoon;
    final color = ending ? c.warning : c.success;
    final clock = _clock(left);
    return _Pill(
      key: const Key('home_ad_free_active'),
      color: color,
      semantics: 'Ad-Free on, $clock left',
      onTap: () => ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text('No ads and all Premium features for $clock more.'),
        ),
      ),
      leading: Icon(
        ending ? Icons.timer_outlined : Icons.verified_user_rounded,
        size: 26,
        color: color,
      ),
      top: clock,
      topKey: const Key('home_ad_free_left'),
      bottom: 'Ad-Free',
      mono: true,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.color,
    required this.semantics,
    required this.onTap,
    required this.leading,
    required this.top,
    required this.bottom,
    this.topKey,
    this.mono = false,
  });

  final Color color;
  final String semantics;
  final VoidCallback onTap;
  final Widget leading;
  final String top;
  final String bottom;
  final Key? topKey;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: StadiumBorder(side: BorderSide(color: color, width: 1.6)),
          color: Color.alphaBlend(color.withValues(alpha: 0.12), c.bgBase),
          shadows: [
            BoxShadow(
              color: color.withValues(alpha: 0.30),
              blurRadius: 12,
              spreadRadius: -3,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: 46,
              padding: const EdgeInsets.fromLTRB(8, 0, 14, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  leading,
                  const SizedBox(width: 8),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        top,
                        key: topKey,
                        style: TextStyle(
                          color: c.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: mono ? 15 : 13.5,
                          height: 1.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        bottom,
                        style: TextStyle(
                          color: c.textSecondary,
                          fontSize: 11,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// "Get 1 Hour Ad-Free" dialog.

/// Shows the offer and plays the rewarded ad. True when the hour was granted.
Future<bool> showAdFreeHourDialog(BuildContext context) async {
  final granted = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (_) => const AdFreeHourDialog(),
  );
  return granted ?? false;
}

class AdFreeHourDialog extends ConsumerStatefulWidget {
  const AdFreeHourDialog({super.key});

  @override
  ConsumerState<AdFreeHourDialog> createState() => _AdFreeHourDialogState();
}

class _AdFreeHourDialogState extends ConsumerState<AdFreeHourDialog> {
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
      AdPlacements.rewardPremiumHour,
    );
    if (!mounted) return;
    switch (outcome) {
      case RewardOutcome.granted:
        grantAdFreeHour(ref);
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.pop(context, true);
        messenger?.showSnackBar(
          const SnackBar(content: Text('Ad-Free and Premium on for 1 hour')),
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

    Widget perk(IconData icon, Color color, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: t.bodyMedium?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    return Dialog(
      backgroundColor: c.bgElevated,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: c.borderSubtle),
      ),
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ShieldBadge(color: c.accentPrimary, glow: c.accentSecondary),
                const SizedBox(height: 16),
                Text(
                  'Get 1 Hour Ad-Free',
                  textAlign: TextAlign.center,
                  style: t.headlineSmall?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Watch a short video to enjoy Hangout with no ads and every '
                  'Premium feature for 1 hour.',
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      perk(
                        Icons.block_rounded,
                        c.accentPrimary,
                        'No ads for 60 minutes',
                      ),
                      perk(
                        Icons.bolt_rounded,
                        c.warning,
                        'Use all Premium features freely',
                      ),
                      perk(
                        Icons.timer_outlined,
                        c.success,
                        'Back to normal after 1 hour',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _GradientButton(
                  key: const Key('ad_free_watch'),
                  busy: _busy,
                  onPressed: _busy ? null : _watch,
                  label: 'Watch & Get Ad-Free',
                ),
                if (_message != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _message!,
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(color: c.error),
                  ),
                ],
                const SizedBox(height: 4),
                TextButton(
                  key: const Key('ad_free_cancel'),
                  onPressed: _busy ? null : () => Navigator.pop(context, false),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: c.textSecondary,
                  ),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: IconButton(
              tooltip: 'Close',
              onPressed: _busy ? null : () => Navigator.pop(context, false),
              icon: Icon(Icons.close_rounded, color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShieldBadge extends StatelessWidget {
  const _ShieldBadge({required this.color, required this.glow});
  final Color color;
  final Color glow;

  @override
  Widget build(BuildContext context) {
    Widget sparkle(double size, double opacity) => Icon(
      Icons.auto_awesome,
      size: size,
      color: color.withValues(alpha: opacity),
    );
    return SizedBox(
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: glow.withValues(alpha: 0.45), blurRadius: 36),
              ],
            ),
          ),
          ShaderMask(
            shaderCallback: (r) => LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [glow, color],
            ).createShader(r),
            child: const Icon(
              Icons.shield_rounded,
              size: 88,
              color: Colors.white,
            ),
          ),
          Icon(
            Icons.play_arrow_rounded,
            size: 40,
            color: Colors.white.withValues(alpha: 0.92),
          ),
          Positioned(left: 70, top: 22, child: sparkle(18, 0.9)),
          Positioned(right: 64, top: 40, child: sparkle(14, 0.7)),
          Positioned(left: 92, bottom: 12, child: sparkle(8, 0.5)),
        ],
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({
    super.key,
    required this.busy,
    required this.onPressed,
    required this.label,
  });

  final bool busy;
  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: [c.accentPrimary, c.accentSecondary],
          ),
          boxShadow: [
            BoxShadow(
              color: c.accentPrimary.withValues(alpha: 0.30),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: 56,
              child: Center(
                child: busy
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: c.onAccent,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_arrow_rounded, color: c.onAccent),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyle(
                              color: c.onAccent,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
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
