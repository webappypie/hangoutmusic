import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/state/hangout_providers.dart';
import '../../design_system/components/hangout_artwork.dart';
import '../../design_system/components/hangout_widgets.dart';
import '../../design_system/tokens.dart';

class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final library = ref.watch(libraryProvider);
    final playlists = library.playlists;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(HangoutSpacing.md),
          children: [
            Text(
              'Playlists',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              'Your curated music spaces',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: HangoutSpacing.md),

            // Featured Playlist Banner
            if (playlists.length > 1)
              Container(
                padding: const EdgeInsets.all(HangoutSpacing.lg),
                decoration: BoxDecoration(
                  color: c.bgElevated,
                  borderRadius: BorderRadius.circular(HangoutRadii.lg),
                  border: Border.all(color: c.borderSubtle),
                ),
                child: Row(
                  children: [
                    HangoutArtwork(
                      seed: playlists[1].artworkSeed,
                      size: 76,
                      radius: HangoutRadii.md,
                    ),
                    const SizedBox(width: HangoutSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'FEATURED',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: c.accentSecondary,
                                  letterSpacing: 1.0,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            playlists[1].name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            playlists[1].description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: HangoutSpacing.md),

            HangoutPrimaryButton(
              label: 'Create Playlist',
              icon: Icons.add_rounded,
              onPressed: () => _showCreateDialog(context, ref),
            ),
            const SizedBox(height: HangoutSpacing.lg),

            HangoutSectionHeader(title: 'My Playlists • ${playlists.length}'),
            const SizedBox(height: HangoutSpacing.xs),

            for (final pl in playlists)
              Padding(
                padding: const EdgeInsets.only(bottom: HangoutSpacing.xs),
                child: Card(
                  child: ListTile(
                    onTap: () => context.push('/playlists/${pl.id}'),
                    leading: HangoutArtwork(seed: pl.artworkSeed, size: 50),
                    title: Text(
                      pl.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle: Text('${pl.trackIds.length} songs'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Playlist'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Playlist name'),
            ),
            const SizedBox(height: HangoutSpacing.sm),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(libraryProvider.notifier)
                  .createPlaylist(nameCtrl.text, descCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}
