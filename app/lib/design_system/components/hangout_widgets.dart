import 'package:flutter/material.dart';
import '../tokens.dart';
import 'hangout_artwork.dart';

class HangoutSectionHeader extends StatelessWidget {
  const HangoutSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.xs),
              foregroundColor: c.accentSecondary,
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class HangoutPillChip extends StatelessWidget {
  const HangoutPillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? c.accentPrimary : c.bgSurface,
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(HangoutRadii.pill),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(
              horizontal: HangoutSpacing.md,
              vertical: HangoutSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? c.onAccent : c.textSecondary,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: selected ? c.onAccent : c.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HangoutPrimaryButton extends StatelessWidget {
  const HangoutPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: c.accentPrimary,
          foregroundColor: c.onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HangoutRadii.pill),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: c.onAccent,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class HangoutTrackTile extends StatelessWidget {
  const HangoutTrackTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.durationText,
    required this.artworkSeed,
    required this.onTap,
    this.isPlaying = false,
    this.isFavorite = false,
    this.onFavoriteToggle,
    this.onMoreTap,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final String durationText;
  final String artworkSeed;
  final VoidCallback onTap;
  final bool isPlaying;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onMoreTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: '$title by $subtitle, $durationText',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HangoutRadii.md),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: HangoutSpacing.sm,
            vertical: HangoutSpacing.xs,
          ),
          decoration: isPlaying
              ? BoxDecoration(
                  color: c.accentSoft.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(HangoutRadii.md),
                  border: Border.all(
                    color: c.accentPrimary.withValues(alpha: 0.4),
                  ),
                )
              : null,
          child: Row(
            children: [
              HangoutArtwork(seed: artworkSeed, size: 50),
              const SizedBox(width: HangoutSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            color: isPlaying ? c.accentSecondary : c.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$subtitle • $durationText',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              if (isPlaying)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    color: c.accentSecondary,
                    size: 20,
                  ),
                ),
              if (onFavoriteToggle != null)
                IconButton(
                  onPressed: onFavoriteToggle,
                  tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFavorite ? c.accentPrimary : c.textMuted,
                    size: 20,
                  ),
                ),
              if (trailing != null)
                trailing!
              else if (onMoreTap != null)
                IconButton(
                  onPressed: onMoreTap,
                  tooltip: 'Track options',
                  icon: Icon(Icons.more_vert_rounded, color: c.textMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum HangoutViewStateKind { loading, empty, error, offline, permissionDenied }

class HangoutStateView extends StatelessWidget {
  const HangoutStateView({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondaryAction,
  });

  final HangoutViewStateKind kind;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryAction;

  IconData get _icon => switch (kind) {
        HangoutViewStateKind.loading => Icons.downloading_rounded,
        HangoutViewStateKind.empty => Icons.library_music_outlined,
        HangoutViewStateKind.error => Icons.error_outline_rounded,
        HangoutViewStateKind.offline => Icons.cloud_off_rounded,
        HangoutViewStateKind.permissionDenied => Icons.lock_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(HangoutSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: c.accentSoft,
                shape: BoxShape.circle,
              ),
              child: kind == HangoutViewStateKind.loading
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: c.accentPrimary,
                      ),
                    )
                  : Icon(_icon, size: 32, color: c.accentSecondary),
            ),
            const SizedBox(height: HangoutSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: HangoutSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: HangoutSpacing.lg),
              SizedBox(
                width: 220,
                child: HangoutPrimaryButton(
                  label: actionLabel!,
                  onPressed: onAction,
                ),
              ),
            ],
            if (secondaryLabel != null && onSecondaryAction != null) ...[
              const SizedBox(height: HangoutSpacing.xs),
              TextButton(
                onPressed: onSecondaryAction,
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(secondaryLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
