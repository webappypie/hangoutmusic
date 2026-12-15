import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/music_models.dart';
import '../../core/state/hangout_providers.dart';
import '../../core/studio/studio_bridge.dart';
import '../../core/studio/studio_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/tokens.dart';

/// Lets the user choose audio to edit: songs already on the phone (from the
/// library scan) or any audio file through the system picker.
Future<StudioSource?> pickStudioSource(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<StudioSource>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => const _SourceSheet(),
  );
}

StudioSource sourceFromTrack(Track t) => StudioSource(
  uri: t.contentUri!,
  title: t.title,
  artist: t.artist,
  duration: t.duration,
);

class _SourceSheet extends ConsumerStatefulWidget {
  const _SourceSheet();

  @override
  ConsumerState<_SourceSheet> createState() => _SourceSheetState();
}

class _SourceSheetState extends ConsumerState<_SourceSheet> {
  String _query = '';
  bool _picking = false;

  Future<void> _browse() async {
    setState(() => _picking = true);
    try {
      final src = await ref.read(studioBridgeProvider).pickAudio();
      if (src != null && mounted) Navigator.of(context).pop(src);
    } on StudioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final library = ref.watch(libraryProvider);
    final settings = ref.watch(appSettingsProvider);
    final q = _query.toLowerCase();
    final tracks = library.tracks
        .where((tr) => tr.contentUri != null)
        .where(
          (tr) =>
              q.isEmpty ||
              tr.title.toLowerCase().contains(q) ||
              tr.artist.toLowerCase().contains(q),
        )
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.md),
            child: Text('Choose audio', style: t.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HangoutSpacing.md,
              HangoutSpacing.sm,
              HangoutSpacing.md,
              HangoutSpacing.xs,
            ),
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _picking ? null : _browse,
              icon: const Icon(Icons.folder_open_rounded),
              label: const Text('Browse audio files'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.md),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search songs on this phone',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: c.bgSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(HangoutRadii.pill),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: HangoutSpacing.xs),
          Expanded(
            child: tracks.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(HangoutSpacing.lg),
                    child: Column(
                      children: [
                        Icon(
                          Icons.library_music_outlined,
                          size: 40,
                          color: c.textMuted,
                        ),
                        const SizedBox(height: HangoutSpacing.sm),
                        Text(
                          library.tracks.isEmpty
                              ? (settings.permissionState ==
                                        MediaPermissionState.granted
                                    ? 'No songs found on this phone. Use "Browse audio files" instead.'
                                    : 'Allow music access to pick songs from your library, or browse for a file.')
                              : 'No songs match "$_query".',
                          textAlign: TextAlign.center,
                          style: t.bodyMedium?.copyWith(color: c.textSecondary),
                        ),
                        if (library.tracks.isEmpty &&
                            settings.permissionState !=
                                MediaPermissionState.granted)
                          TextButton(
                            onPressed: () => ref
                                .read(libraryProvider.notifier)
                                .scanDeviceLibrary(),
                            child: const Text('Allow music access'),
                          ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: scroll,
                    itemCount: tracks.length,
                    itemBuilder: (_, i) {
                      final tr = tracks[i];
                      return ListTile(
                        leading: HangoutArtwork(
                          seed: tr.artworkSeed,
                          size: 44,
                          radius: 10,
                          hasEmbeddedArt: tr.hasEmbeddedArt,
                        ),
                        title: Text(
                          tr.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${tr.artist} · ${formatClock(tr.duration)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () =>
                            Navigator.of(context).pop(sourceFromTrack(tr)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
