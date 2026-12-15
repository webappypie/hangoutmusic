import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wap_ads_sdk/wap_ads.dart';

import '../../core/ads/ads_service.dart';
import '../../design_system/tokens.dart';

/// Inline adaptive banner (LevelPlay). Takes no space until an ad fills, and
/// none at all for Premium, offline or when WAPCentral switches ads off.
/// LevelPlay refreshes the creative itself (interval set in LevelPlay).
class BannerAdSlot extends ConsumerStatefulWidget {
  const BannerAdSlot({super.key, required this.placementKey, this.padding});
  final String placementKey;
  final EdgeInsetsGeometry? padding;

  @override
  ConsumerState<BannerAdSlot> createState() => _BannerAdSlotState();
}

class _BannerAdSlotState extends ConsumerState<BannerAdSlot> {
  bool _loaded = false;
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(adsAllowedProvider) || _failed) {
      return const SizedBox.shrink();
    }
    final ad = WapAds.banner(
      placementKey: widget.placementKey,
      onLoaded: () {
        if (mounted && !_loaded) setState(() => _loaded = true);
      },
      onFailed: (_) {
        if (mounted && !_loaded) setState(() => _failed = true);
      },
    );
    return _AdFrame(
      loaded: _loaded,
      label: 'Advertisement',
      padding: widget.padding,
      child: Center(child: ad),
    );
  }
}

/// A native ad card for long lists (LevelPlay medium template, 300×350).
/// Collapses to nothing when there is no fill.
class NativeAdSlot extends ConsumerStatefulWidget {
  const NativeAdSlot({super.key, required this.placementKey, this.padding});
  final String placementKey;
  final EdgeInsetsGeometry? padding;

  @override
  ConsumerState<NativeAdSlot> createState() => _NativeAdSlotState();
}

class _NativeAdSlotState extends ConsumerState<NativeAdSlot>
    with AutomaticKeepAliveClientMixin {
  bool _loaded = false;
  bool _failed = false;

  // A filled native ad survives scrolling off-screen instead of being
  // destroyed and re-requested (which would waste requests and flicker).
  @override
  bool get wantKeepAlive => _loaded;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!ref.watch(adsAllowedProvider) || _failed) {
      return const SizedBox.shrink();
    }
    final ad = WapAds.native(
      placementKey: widget.placementKey,
      onLoaded: () {
        if (mounted && !_loaded) {
          setState(() => _loaded = true);
          updateKeepAlive();
        }
      },
      onFailed: (_) {
        if (mounted && !_loaded) setState(() => _failed = true);
      },
    );
    return _AdFrame(
      loaded: _loaded,
      label: 'Sponsored',
      padding: widget.padding,
      card: true,
      child: Center(child: ad),
    );
  }
}

class _AdFrame extends StatelessWidget {
  const _AdFrame({
    required this.loaded,
    required this.label,
    required this.child,
    this.padding,
    this.card = false,
  });
  final bool loaded;
  final String label;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    // Before a fill the platform view stays laid out normally (an ad view
    // that is clipped or zero-sized may never load) but without label or
    // card: a native slot is ~1dp tall until filled (the SDK collapses it),
    // a banner keeps its own height so the page does not jump on fill.
    if (!loaded) {
      return ExcludeSemantics(child: child);
    }
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: t.labelSmall?.copyWith(
              color: c.textMuted,
              letterSpacing: 0.4,
            ),
          ),
        ),
        child,
      ],
    );
    return Padding(
      padding:
          padding ??
          const EdgeInsets.fromLTRB(
            HangoutSpacing.md,
            HangoutSpacing.md,
            HangoutSpacing.md,
            0,
          ),
      child: card
          ? Container(
              padding: const EdgeInsets.all(HangoutSpacing.sm),
              decoration: BoxDecoration(
                color: c.bgElevated,
                borderRadius: BorderRadius.circular(HangoutRadii.md),
                border: Border.all(color: c.borderSubtle),
              ),
              child: body,
            )
          : body,
    );
  }
}

/// Places native ads between list rows: the first after [firstAfter] rows,
/// then one every [every] rows, at most [max] per list, and never at the very
/// end of a short list.
class NativeAdInterleave {
  const NativeAdInterleave({
    this.firstAfter = 4,
    this.every = 12,
    this.max = 3,
  });

  final int firstAfter;
  final int every;
  final int max;

  int adCount(int rows) {
    if (rows <= firstAfter) return 0;
    final n = 1 + (rows - firstAfter - 1) ~/ every;
    return n.clamp(0, max);
  }

  int itemCount(int rows, {required bool enabled}) =>
      enabled ? rows + adCount(rows) : rows;

  /// Position (in the combined list) of the k-th ad.
  int _adPosition(int k) => firstAfter + k * (every + 1);

  /// Null when [index] is a content row's slot for an ad; otherwise the row.
  ({bool isAd, int row}) resolve(int index, int rows, {required bool enabled}) {
    if (!enabled) return (isAd: false, row: index);
    final ads = adCount(rows);
    var before = 0;
    for (var k = 0; k < ads; k++) {
      final pos = _adPosition(k);
      if (index == pos) return (isAd: true, row: -1);
      if (index > pos) before++;
    }
    return (isAd: false, row: index - before);
  }
}
