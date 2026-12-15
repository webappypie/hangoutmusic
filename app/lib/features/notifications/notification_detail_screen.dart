import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/notification_center.dart';
import '../../core/notifications/notification_links.dart';
import '../../core/notifications/notification_models.dart';
import '../../design_system/tokens.dart';
import 'notifications_screen.dart';

/// One notification in full. Opening it marks it read; its link only opens
/// from the explicit button.
class NotificationDetailScreen extends ConsumerStatefulWidget {
  const NotificationDetailScreen({super.key, required this.notificationId});
  final String notificationId;

  @override
  ConsumerState<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState
    extends ConsumerState<NotificationDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref
          .read(notificationCenterProvider.notifier)
          .markRead(widget.notificationId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final n = ref.watch(
      notificationCenterProvider.select(
        (s) => s.items.where((e) => e.id == widget.notificationId).firstOrNull,
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification'),
        actions: [
          if (n != null)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () {
                ref.read(notificationCenterProvider.notifier).delete(n.id);
                Navigator.of(context).maybePop();
              },
            ),
        ],
      ),
      body: n == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(HangoutSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 44,
                      color: c.textMuted,
                    ),
                    const SizedBox(height: HangoutSpacing.sm),
                    Text('Notification not available', style: t.titleMedium),
                    Text(
                      'It may have been removed.',
                      style: t.bodyMedium?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                20,
                HangoutSpacing.xs,
                20,
                HangoutSpacing.xl,
              ),
              children: [
                if (n.imageUrl != null) ...[
                  _HeroImage(url: n.imageUrl!),
                  const SizedBox(height: HangoutSpacing.md),
                ],
                Row(
                  children: [
                    KindTag(kind: n.kind),
                    const SizedBox(width: HangoutSpacing.sm),
                    Text(
                      relativeTime(n.timestamp),
                      style: t.bodySmall?.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: HangoutSpacing.md),
                Semantics(
                  header: true,
                  child: Text(
                    n.title,
                    style: t.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(height: HangoutSpacing.sm),
                _RichBody(text: n.body),
                if (n.link != null) ...[
                  const SizedBox(height: HangoutSpacing.lg),
                  if (isOpenableLink(n.link))
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await openLink(context, n.link);
                        if (!ok) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Couldn\'t open this link'),
                            ),
                          );
                        }
                      },
                      icon: Icon(
                        n.link!.startsWith('https')
                            ? Icons.open_in_new_rounded
                            : Icons.arrow_forward_rounded,
                      ),
                      label: Text(
                        n.kind == NotificationKind.offer
                            ? 'View offer'
                            : 'Open',
                      ),
                    )
                  else
                    Text(
                      'This notification\'s link can\'t be opened.',
                      style: t.bodySmall?.copyWith(color: c.textMuted),
                    ),
                ],
              ],
            ),
    );
  }
}

/// Plain text with `**bold**` spans (WAPCentral messages use light markdown).
class _RichBody extends StatelessWidget {
  const _RichBody({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final base = Theme.of(context).textTheme.bodyLarge
        ?.copyWith(height: 1.55, color: c.textSecondary);
    final spans = <TextSpan>[];
    final parts = text.split('**');
    for (var i = 0; i < parts.length; i++) {
      spans.add(
        TextSpan(
          text: parts[i],
          style: i.isOdd
              ? TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary)
              : null,
        ),
      );
    }
    return SelectableText.rich(TextSpan(style: base, children: spans));
  }
}

class _HeroImage extends StatelessWidget {
  const _HeroImage({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(HangoutRadii.lg),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: LayoutBuilder(
          builder: (context, box) => Image.network(
            url,
            fit: BoxFit.cover,
            cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context))
                .round(),
            semanticLabel: 'Notification image',
            loadingBuilder: (_, child, p) => p == null
                ? child
                : Container(
                    color: c.bgSurface,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(),
                  ),
            errorBuilder: (_, _, _) => Container(
              color: c.bgSurface,
              alignment: Alignment.center,
              child: Icon(
                Icons.broken_image_outlined,
                color: c.textMuted,
                size: 32,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
