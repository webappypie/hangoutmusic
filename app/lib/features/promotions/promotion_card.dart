import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wap_promo_sdk/wap_promo_sdk.dart';

import '../../core/notifications/notification_links.dart';
import '../../core/promotions/promotion_service.dart';
import '../../design_system/tokens.dart';

/// The Home "Sponsored" card. Takes no space at all when WAPCentral has no
/// enabled campaign, is unreachable, or the user has Premium.
class PromotionSection extends ConsumerStatefulWidget {
  const PromotionSection({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(
      HangoutSpacing.md,
      HangoutSpacing.md,
      HangoutSpacing.md,
      0,
    ),
  });

  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<PromotionSection> createState() => _PromotionSectionState();
}

class _PromotionSectionState extends ConsumerState<PromotionSection> {
  String? _impressionFor;

  void _impression(String id) {
    if (_impressionFor == id) return;
    _impressionFor = id;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(promotionServiceProvider).recordImpression(id),
    );
  }

  Future<void> _open(PromoPayload promo, String url) async {
    ref.read(promotionServiceProvider).recordClick(promo.campaignId!);
    final ok = await openLink(context, url);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn\'t open this offer')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final promo = ref.watch(activePromotionProvider);
    if (promo == null) return const SizedBox.shrink();
    _impression(promo.campaignId!);
    final url = promo.storeUrl?.trim();
    final openable = url != null && url.isNotEmpty && isOpenableLink(url);

    // The campaign's own animated (or video) banner designed in WAPCentral;
    // the SDK keeps it labelled, muted and still under reduced motion.
    final rich = WapRichPromo.build(
      promo,
      onTap: openable ? () => _open(promo, url) : null,
      margin: EdgeInsets.zero,
    );
    return Padding(
      padding: widget.padding,
      child:
          rich ??
          PromotionCard(promo: promo, onOpen: (url) => _open(promo, url)),
    );
  }
}

/// Compact sponsored row, 100dp tall (grows only with large system text):
/// creative thumbnail · "Sponsored" label, title, one-line description · CTA.
class PromotionCard extends StatelessWidget {
  const PromotionCard({super.key, required this.promo, required this.onOpen});
  final PromoPayload promo;
  final void Function(String url) onOpen;

  static const double height = 100;
  static const double _thumb = 76;

  String? _clean(String? v) => v == null || v.trim().isEmpty ? null : v.trim();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final image = _clean(promo.imageUrl);
    final imageOk = image != null && Uri.tryParse(image)?.scheme == 'https';
    final cta = _clean(promo.ctaText) ?? 'Learn more';
    final label = _clean(promo.sponsorLabel) ?? 'Sponsored';
    final url = _clean(promo.storeUrl);
    final openable = url != null && isOpenableLink(url);
    final description = _clean(promo.description);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);

    return Semantics(
      container: true,
      label: '$label: ${promo.title}',
      child: SizedBox(
        height: height * scale,
        child: Material(
          key: const Key('home_promotion_card'),
          color: c.bgElevated,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HangoutRadii.md),
            side: BorderSide(color: c.borderSubtle),
          ),
          child: InkWell(
            onTap: openable ? () => onOpen(url) : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  if (imageOk) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(HangoutRadii.sm),
                      child: _Creative(url: image, size: _thumb),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: c.textMuted.withValues(alpha: 0.6),
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            label,
                            style: t.labelSmall?.copyWith(
                              color: c.textSecondary,
                              fontSize: 10,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          promo.title!.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (description != null)
                          Text(
                            description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (openable) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 104),
                      child: FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => onOpen(url),
                        child: Text(
                          cta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Creative thumbnail, centre-cropped from the 1200×628 campaign image and
/// decoded at its on-screen physical size so it stays sharp.
class _Creative extends StatelessWidget {
  const _Creative({required this.url, required this.size});
  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      cacheHeight: px,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      loadingBuilder: (_, child, p) => p == null
          ? child
          : Container(width: size, height: size, color: c.bgSurface),
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        color: c.bgSurface,
        child: Icon(Icons.campaign_rounded, color: c.textMuted),
      ),
    );
  }
}
