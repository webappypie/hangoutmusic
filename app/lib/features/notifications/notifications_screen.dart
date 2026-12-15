import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/notifications/notification_center.dart';
import '../../core/notifications/notification_links.dart';
import '../../core/notifications/notification_models.dart';
import '../../core/notifications/push_service.dart';
import '../../design_system/tokens.dart';

/// Notification Center: filter, read, open and dismiss WAPCentral messages.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(notificationCenterProvider.notifier).sync(),
    );
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all notifications?'),
        content: const Text('They will be removed from this phone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(notificationCenterProvider.notifier).clearAll();
  }

  void _dismiss(HangoutNotification n) {
    final center = ref.read(notificationCenterProvider.notifier);
    center.delete(n.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Notification removed'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => center.restore(n),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final state = ref.watch(notificationCenterProvider);
    final filter = ref.watch(notificationFilterProvider);
    final items = state.items.where(filter.matches).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (state.unreadCount > 0)
            IconButton(
              tooltip: 'Mark all as read',
              icon: const Icon(Icons.done_all_rounded),
              onPressed: () =>
                  ref.read(notificationCenterProvider.notifier).markAllRead(),
            ),
          PopupMenuButton<String>(
            tooltip: 'More options',
            onSelected: (v) {
              if (v == 'clear') _confirmClear();
              if (v == 'sync') {
                ref.read(notificationCenterProvider.notifier).sync();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'sync',
                child: ListTile(
                  leading: Icon(Icons.sync_rounded),
                  title: Text('Check for new'),
                ),
              ),
              PopupMenuItem(
                value: 'clear',
                enabled: state.items.isNotEmpty,
                child: const ListTile(
                  leading: Icon(Icons.delete_sweep_outlined),
                  title: Text('Clear all'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: HangoutSpacing.md,
                vertical: 8,
              ),
              children: [
                for (final f in NotificationFilter.values) ...[
                  ChoiceChip(
                    label: Text(
                      f == NotificationFilter.unread && state.unreadCount > 0
                          ? 'Unread (${state.unreadCount})'
                          : f.label,
                    ),
                    selected: f == filter,
                    showCheckmark: false,
                    selectedColor: c.accentPrimary,
                    labelStyle: TextStyle(
                      color: f == filter ? c.onAccent : c.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide(
                      color: f == filter ? c.accentPrimary : c.borderSubtle,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(HangoutRadii.pill),
                    ),
                    onSelected: (_) =>
                        ref.read(notificationFilterProvider.notifier).set(f),
                  ),
                  const SizedBox(width: HangoutSpacing.xs),
                ],
              ],
            ),
          ),
          if (state.syncing) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(notificationCenterProvider.notifier).sync(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  HangoutSpacing.xs,
                  HangoutSpacing.md,
                  HangoutSpacing.xl,
                ),
                children: [
                  const _AlertsCard(),
                  if (state.lastSyncFailed && state.items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: HangoutSpacing.sm),
                      child: Text(
                        'Couldn\'t check for new notifications. Pull down to try again.',
                        style: t.bodySmall?.copyWith(color: c.textMuted),
                      ),
                    ),
                  if (items.isEmpty)
                    _Empty(filter: filter)
                  else
                    for (final n in items) ...[
                      NotificationCard(
                        item: n,
                        onTap: () => context.push(
                          '/notifications/${Uri.encodeComponent(n.id)}',
                        ),
                        onDismissed: () => _dismiss(n),
                        onOpenLink: n.link != null && isOpenableLink(n.link)
                            ? () {
                                ref
                                    .read(notificationCenterProvider.notifier)
                                    .markRead(n.id);
                                openLink(context, n.link);
                              }
                            : null,
                      ),
                      const SizedBox(height: HangoutSpacing.sm),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Offers system alerts (Android 13+ permission) only from here, never at launch.
class _AlertsCard extends ConsumerWidget {
  const _AlertsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final push = ref.watch(pushServiceProvider);
    final enabled = ref.watch(pushAlertsEnabledProvider);
    if (!push.isAvailable || enabled.asData?.value != false) {
      return const SizedBox.shrink();
    }
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: HangoutSpacing.sm),
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.md,
        HangoutSpacing.sm,
        HangoutSpacing.xs,
        HangoutSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: c.accentSoft,
        borderRadius: BorderRadius.circular(HangoutRadii.md),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_active_outlined, color: c.accentPrimary),
          const SizedBox(width: HangoutSpacing.sm),
          Expanded(
            child: Text(
              'Get an alert when there\'s something new from Hangout.',
              style: t.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () async {
              await push.enableAlerts();
              ref.invalidate(pushAlertsEnabledProvider);
            },
            child: const Text('Turn on'),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filter});
  final NotificationFilter filter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final (icon, title, body) = switch (filter) {
      NotificationFilter.unread => (
        Icons.mark_email_read_outlined,
        'All caught up',
        'You\'ve read everything.',
      ),
      NotificationFilter.offers => (
        Icons.local_offer_outlined,
        'No offers',
        'Offers from Hangout will appear here.',
      ),
      _ => (
        Icons.notifications_none_rounded,
        'No notifications yet',
        'News and updates from Hangout will appear here.',
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 72),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: c.bgSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: c.textMuted),
          ),
          const SizedBox(height: HangoutSpacing.md),
          Text(title, style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            body,
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Fixed-height card: title, 2-line preview, optional thumbnail, metadata row.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDismissed,
    this.onOpenLink,
  });

  final HangoutNotification item;
  final VoidCallback onTap;
  final VoidCallback onDismissed;
  final VoidCallback? onOpenLink;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final accent = item.kind == NotificationKind.offer
        ? c.accentSecondary
        : c.accentPrimary;
    final preview = item.body
        .replaceAll(RegExp(r'\*\*|__'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final height =
        124 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: HangoutSpacing.lg),
        decoration: BoxDecoration(
          color: c.error,
          borderRadius: BorderRadius.circular(HangoutRadii.md),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => onDismissed(),
      child: Semantics(
        button: true,
        label:
            '${item.isRead ? '' : 'Unread. '}${item.kind.label}. ${item.title}',
        child: SizedBox(
          height: height,
          child: Material(
            color: item.isRead
                ? c.bgElevated
                : Color.alphaBlend(
                    accent.withValues(alpha: 0.09),
                    c.bgElevated,
                  ),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(HangoutRadii.md),
              side: BorderSide(
                color: item.isRead
                    ? c.borderSubtle
                    : accent.withValues(alpha: 0.45),
                width: item.isRead ? 1 : 1.2,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 8),
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title.isEmpty
                                            ? 'Hangout'
                                            : item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.titleMedium?.copyWith(
                                          fontWeight: item.isRead
                                              ? FontWeight.w600
                                              : FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (!item.isRead)
                                      Container(
                                        width: 9,
                                        height: 9,
                                        margin: const EdgeInsets.only(left: 8),
                                        decoration: BoxDecoration(
                                          color: accent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  preview,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall?.copyWith(
                                    color: c.textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (item.imageUrl != null) ...[
                            const SizedBox(width: HangoutSpacing.sm),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                HangoutRadii.sm,
                              ),
                              child: Image.network(
                                item.imageUrl!,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                cacheWidth: 180,
                                excludeFromSemantics: true,
                                errorBuilder: (_, _, _) => Container(
                                  width: 60,
                                  height: 60,
                                  color: c.bgSurface,
                                  child: Icon(
                                    Icons.image_not_supported_outlined,
                                    color: c.textMuted,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        _KindTag(kind: item.kind),
                        const SizedBox(width: HangoutSpacing.sm),
                        Text(
                          relativeTime(item.timestamp),
                          style: t.bodySmall?.copyWith(
                            color: c.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        if (onOpenLink != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              foregroundColor: accent,
                              minimumSize: const Size(0, 32),
                            ),
                            onPressed: onOpenLink,
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                            ),
                            label: const Text('Open'),
                          ),
                      ],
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

class _KindTag extends StatelessWidget {
  const _KindTag({super.key, required this.kind});
  final NotificationKind kind;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = kind == NotificationKind.offer
        ? c.accentSecondary
        : c.accentPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(HangoutRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(kind.icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            kind.label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class KindTag extends _KindTag {
  const KindTag({super.key, required super.kind});
}
