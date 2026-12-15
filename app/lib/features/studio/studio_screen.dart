import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ads/ads_service.dart';

import 'package:go_router/go_router.dart';

import '../../core/studio/studio_bridge.dart';
import '../../core/studio/studio_providers.dart';
import '../../design_system/tokens.dart';
import 'editor_screen.dart';
import 'merge_mix_screens.dart';

/// Audio Studio tab: editing tools, the sound/EQ panel and the user's exports.
class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key});

  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  void _open(StudioTool tool) {
    final Widget screen = switch (tool) {
      StudioTool.merge => const MergeScreen(),
      StudioTool.mix => const MixScreen(),
      _ => EditorScreen(tool: tool),
    };
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => screen))
        .then((_) => ref.read(studioExportsProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final exports = ref.watch(studioExportsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(studioExportsProvider.notifier).refresh(),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  HangoutSpacing.sm,
                  HangoutSpacing.md,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text('Studio', style: t.headlineMedium),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Edit, combine and export audio — right on your phone.',
                        style: t.bodyMedium?.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(HangoutSpacing.md),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:
                        MediaQuery.textScalerOf(context).scale(1) > 1.6
                        ? 1
                        : (MediaQuery.sizeOf(context).width > 600 ? 3 : 2),
                    mainAxisSpacing: HangoutSpacing.sm,
                    crossAxisSpacing: HangoutSpacing.sm,
                    // Grows with the font size so labels never clip.
                    mainAxisExtent:
                        94 + 62 * MediaQuery.textScalerOf(context).scale(1),
                  ),
                  delegate: SliverChildListDelegate([
                    for (final tool in StudioTool.values)
                      _ToolCard(tool: tool, onTap: () => _open(tool)),
                  ]),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HangoutSpacing.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: Material(
                    color: c.bgElevated,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(HangoutRadii.lg),
                      side: BorderSide(color: c.borderSubtle),
                    ),
                    child: ListTile(
                      key: const Key('studio_sound_eq'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: HangoutSpacing.md,
                        vertical: 6,
                      ),
                      leading: Icon(
                        Icons.tune_rounded,
                        color: c.accentSecondary,
                      ),
                      title: const Text('Sound & EQ'),
                      subtitle: const Text(
                        'Equalizer, bass and virtualizer for playback',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/audio-studio'),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  HangoutSpacing.lg,
                  HangoutSpacing.md,
                  HangoutSpacing.xs,
                ),
                sliver: SliverToBoxAdapter(
                  child: Semantics(
                    header: true,
                    child: Text('Your creations', style: t.titleLarge),
                  ),
                ),
              ),
              exports.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (_, _) =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
                data: (list) => list.isEmpty
                    ? SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: HangoutSpacing.md,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(HangoutSpacing.md),
                            decoration: BoxDecoration(
                              color: c.bgSurface,
                              borderRadius: BorderRadius.circular(
                                HangoutRadii.md,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  color: c.textMuted,
                                ),
                                const SizedBox(width: HangoutSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Files you export appear here, ready to play, save or share.',
                                    style: t.bodyMedium?.copyWith(
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : SliverList.builder(
                        itemCount: list.length,
                        itemBuilder: (_, i) => _ExportTile(export: list[i]),
                      ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  HangoutSpacing.lg,
                  HangoutSpacing.md,
                  HangoutSpacing.xl,
                ),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Audio is processed on this phone and never uploaded. Edit only audio you own or have the rights to use. Radio streams can\'t be recorded or edited.',
                    style: t.bodySmall?.copyWith(color: c.textMuted),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.tool, required this.onTap});
  final StudioTool tool;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '${tool.label}. ${tool.blurb}',
      excludeSemantics: true,
      child: Material(
        key: Key('studio_tool_${tool.name}'),
        color: c.bgElevated,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HangoutRadii.lg),
          side: BorderSide(color: c.borderSubtle),
        ),
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.accentSoft, c.bgElevated],
              ),
            ),
            padding: const EdgeInsets.all(HangoutSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: c.accentPrimary,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(tool.icon, color: c.onAccent, size: 22),
                ),
                const SizedBox(height: 12),
                Text(
                  tool.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  tool.blurb,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExportTile extends ConsumerWidget {
  const _ExportTile({required this.export});
  final StudioExport export;

  Future<void> _act(
    BuildContext context,
    Future<String?> Function() action, {
    WidgetRef? adRef,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final msg = await action();
      if (msg != null) messenger.showSnackBar(SnackBar(content: Text(msg)));
      // Interstitial only after a save actually finished.
      if (msg != null && adRef != null && context.mounted) {
        await maybeShowSaveInterstitial(context, adRef);
      }
    } on StudioException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: export.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty && name != export.name) {
      await ref.read(studioExportsProvider.notifier).rename(export, name);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this file?'),
        content: Text(
          '"${export.name}" will be removed from Studio. Copies you saved to Music stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(studioPreviewProvider.notifier).stop();
      await ref.read(studioExportsProvider.notifier).delete(export);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final playing = ref.watch(studioPreviewProvider) == export.path;
    final bridge = ref.read(studioBridgeProvider);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: HangoutSpacing.md),
      leading: IconButton.filledTonal(
        tooltip: playing ? 'Stop' : 'Play',
        onPressed: () =>
            ref.read(studioPreviewProvider.notifier).toggle(export.path),
        icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
      ),
      title: Text(export.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          export.format.toUpperCase(),
          if (export.duration != null) formatClock(export.duration!),
          formatBytes(export.sizeBytes),
        ].join(' · '),
        style: TextStyle(color: c.textSecondary),
      ),
      trailing: PopupMenuButton<String>(
        tooltip: 'More',
        onSelected: (v) => switch (v) {
          'music' => _act(
            context,
            () async => 'Saved to ${await bridge.saveToMusic(export)}',
            adRef: ref,
          ),
          'saveas' => _act(
            context,
            () async => await bridge.saveAs(export) ? 'Saved' : null,
            adRef: ref,
          ),
          'share' => _act(context, () async {
            await bridge.share(export);
            return null;
          }),
          'rename' => _rename(context, ref),
          'delete' => _delete(context, ref),
          _ => null,
        },
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: 'music',
            child: ListTile(
              leading: Icon(Icons.library_music_rounded),
              title: Text('Save to Music'),
            ),
          ),
          PopupMenuItem(
            value: 'saveas',
            child: ListTile(
              leading: Icon(Icons.save_alt_rounded),
              title: Text('Save as…'),
            ),
          ),
          PopupMenuItem(
            value: 'share',
            child: ListTile(
              leading: Icon(Icons.ios_share_rounded),
              title: Text('Share'),
            ),
          ),
          PopupMenuItem(
            value: 'rename',
            child: ListTile(
              leading: Icon(Icons.edit_rounded),
              title: Text('Rename'),
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: ListTile(
              leading: Icon(Icons.delete_outline_rounded),
              title: Text('Delete'),
            ),
          ),
        ],
      ),
    );
  }
}
