import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final player = ref.watch(playerProvider);
    final queue = player.queue;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Playing Next'),
            Text(
              '${queue.length} songs in queue',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontSize: 12),
            ),
          ],
        ),
        actions: [
          if (queue.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(playerProvider.notifier).clearQueue(),
              child: Text('Clear Queue', style: TextStyle(color: c.error)),
            ),
        ],
      ),
      body: queue.isEmpty
          ? HangoutStateView(
              kind: HangoutViewStateKind.empty,
              title: 'Queue is empty',
              message: 'Add songs from your library or playlists to build an up-next queue.',
              actionLabel: 'Go to Library',
              onAction: () => context.go('/library'),
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.all(HangoutSpacing.sm),
              itemCount: queue.length,
              onReorderItem: (oldIdx, newIdx) => ref
                  .read(playerProvider.notifier)
                  .reorderQueue(oldIdx, newIdx),
              itemBuilder: (_, idx) {
                final track = queue[idx];
                final isCurrent = idx == player.currentIndex;
                return Dismissible(
                  key: ValueKey('queue_${track.id}_$idx'),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) =>
                      ref.read(playerProvider.notifier).removeFromQueue(idx),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: HangoutSpacing.md),
                    decoration: BoxDecoration(
                      color: c.error.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(HangoutRadii.md),
                    ),
                    child: Icon(Icons.delete_outline_rounded, color: c.error),
                  ),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: isCurrent ? c.accentSoft : c.bgElevated,
                      borderRadius: BorderRadius.circular(HangoutRadii.md),
                      border: Border.all(
                        color: isCurrent
                            ? c.accentPrimary.withValues(alpha: 0.45)
                            : c.borderSubtle,
                      ),
                    ),
                    child: ListTile(
                      onTap: () =>
                          ref.read(playerProvider.notifier).playTrack(track),
                      leading: HangoutArtwork(
                        seed: track.artworkSeed,
                        size: 46,
                        hasEmbeddedArt: track.hasEmbeddedArt,
                      ),
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isCurrent ? c.accentSecondary : c.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        '${track.artist} • ${track.durationFormatted}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: ReorderableDragStartListener(
                        index: idx,
                        child: Icon(
                          Icons.drag_handle_rounded,
                          color: c.textMuted,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
