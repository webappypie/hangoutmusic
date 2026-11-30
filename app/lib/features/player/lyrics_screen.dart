import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class LyricsScreen extends ConsumerWidget {
  const LyricsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final player = ref.watch(playerProvider);
    final track = player.currentTrack;

    return Scaffold(
      appBar: AppBar(
        title: Text(track != null ? '${track.title} — Lyrics' : 'Lyrics'),
      ),
      body: track == null
          ? const HangoutStateView(
              kind: HangoutViewStateKind.empty,
              title: 'No active track',
              message: 'Start playing a track to view embedded or synced lyrics.',
            )
          : track.isInstrumental
              ? const HangoutStateView(
                  kind: HangoutViewStateKind.empty,
                  title: 'Instrumental Track',
                  message:
                      'This track is marked as instrumental. No lyrics are expected.',
                )
              : (track.lyrics == null || track.lyrics!.isEmpty)
                  ? const HangoutStateView(
                      kind: HangoutViewStateKind.empty,
                      title: 'Lyrics not available',
                      message:
                          'No embedded or local .lrc lyrics were found for this track.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(HangoutSpacing.lg),
                      itemCount: track.lyrics!.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: HangoutSpacing.md),
                      itemBuilder: (_, idx) {
                        final line = track.lyrics![idx];
                        final nextTs = idx + 1 < track.lyrics!.length
                            ? track.lyrics![idx + 1].timestamp
                            : track.duration;
                        final isActive = player.position >= line.timestamp &&
                            player.position < nextTs;
                        return InkWell(
                          onTap: () => ref
                              .read(playerProvider.notifier)
                              .seek(line.timestamp),
                          borderRadius: BorderRadius.circular(HangoutRadii.sm),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              line.text,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontSize: 21,
                                    color: isActive
                                        ? c.accentSecondary
                                        : c.textMuted,
                                    fontWeight: isActive
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
