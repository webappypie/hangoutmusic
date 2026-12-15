import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/studio/studio_bridge.dart';
import '../../core/studio/studio_providers.dart';
import '../../design_system/tokens.dart';
import 'export_sheet.dart';
import 'source_picker.dart';

/// Joins several songs back to back, with an optional crossfade.
class MergeScreen extends ConsumerStatefulWidget {
  const MergeScreen({super.key});

  @override
  ConsumerState<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends ConsumerState<MergeScreen> {
  final _items = <StudioSource>[];
  double _crossfade = 2;
  bool _normalize = true;
  late final StudioPreviewNotifier _previewer;

  @override
  void initState() {
    super.initState();
    _previewer = ref.read(studioPreviewProvider.notifier);
  }

  @override
  void dispose() {
    _previewer.stop();
    super.dispose();
  }

  Future<void> _add() async {
    final src = await pickStudioSource(context, ref);
    if (src != null && mounted) setState(() => _items.add(src));
  }

  Duration get _total {
    var ms = 0;
    for (final s in _items) {
      ms += s.duration?.inMilliseconds ?? 0;
    }
    ms -= ((_items.length - 1).clamp(0, 99) * _crossfade * 1000).round();
    return Duration(milliseconds: ms.clamp(0, 1 << 31));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final previewing = ref.watch(studioPreviewProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Merge')),
      body: ListView(
        padding: const EdgeInsets.all(HangoutSpacing.md),
        children: [
          Text(
            'Add two or more tracks. Drag to reorder.',
            style: t.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: HangoutSpacing.sm),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: (a, b) => setState(() {
              _items.insert(b, _items.removeAt(a));
            }),
            children: [
              for (var i = 0; i < _items.length; i++)
                Card(
                  key: ValueKey('${_items[i].uri}#$i'),
                  margin: const EdgeInsets.only(bottom: HangoutSpacing.xs),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.accentSoft,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: c.accentPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      _items[i].title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      _items[i].duration == null
                          ? (_items[i].artist ?? '')
                          : formatClock(_items[i].duration!),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: previewing == _items[i].uri
                              ? 'Stop'
                              : 'Play',
                          onPressed: () => ref
                              .read(studioPreviewProvider.notifier)
                              .toggle(_items[i].uri),
                          icon: Icon(
                            previewing == _items[i].uri
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove',
                          onPressed: () => setState(() => _items.removeAt(i)),
                          icon: const Icon(Icons.close_rounded),
                        ),
                        ReorderableDragStartListener(
                          index: i,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(Icons.drag_handle_rounded),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          OutlinedButton.icon(
            key: const Key('merge_add'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _add,
            icon: const Icon(Icons.add_rounded),
            label: Text(
              _items.isEmpty ? 'Add first track' : 'Add another track',
            ),
          ),
          const SizedBox(height: HangoutSpacing.lg),
          Text(
            'Crossfade  ${_crossfade.toStringAsFixed(1)} s',
            style: t.titleMedium,
          ),
          Slider(
            value: _crossfade,
            max: 8,
            divisions: 16,
            label: '${_crossfade.toStringAsFixed(1)} s',
            onChanged: (v) => setState(() => _crossfade = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Even out loudness'),
            subtitle: const Text('Normalize the finished mix'),
            value: _normalize,
            onChanged: (v) => setState(() => _normalize = v),
          ),
          if (_items.length >= 2)
            Text(
              'About ${formatClock(_total)} long',
              style: t.bodySmall?.copyWith(color: c.textMuted),
            ),
          const SizedBox(height: 96),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            HangoutSpacing.md,
            HangoutSpacing.xs,
            HangoutSpacing.md,
            HangoutSpacing.sm,
          ),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
            onPressed: _items.length < 2
                ? null
                : () => showExportSheet(
                    context,
                    RenderRequest(
                      name: 'Merged mix',
                      segments: [
                        for (final s in _items) StudioSegment(uri: s.uri),
                      ],
                      crossfade: Duration(
                        milliseconds: (_crossfade * 1000).round(),
                      ),
                      normalize: _normalize,
                    ),
                  ),
            icon: const Icon(Icons.queue_music_rounded),
            label: Text(
              _items.length < 2
                  ? 'Add at least 2 tracks'
                  : 'Merge ${_items.length} tracks',
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays a second track (voice-over, beat, ambience) over a main track.
class MixScreen extends ConsumerStatefulWidget {
  const MixScreen({super.key});

  @override
  ConsumerState<MixScreen> createState() => _MixScreenState();
}

class _MixScreenState extends ConsumerState<MixScreen> {
  StudioSource? _base;
  StudioSource? _layer;
  double _baseDb = 0;
  double _layerDb = -4;
  double _offset = 0; // seconds
  double _layerFade = 1.5;
  late final StudioPreviewNotifier _previewer;

  @override
  void initState() {
    super.initState();
    _previewer = ref.read(studioPreviewProvider.notifier);
  }

  @override
  void dispose() {
    _previewer.stop();
    super.dispose();
  }

  Future<void> _pick(bool base) async {
    final src = await pickStudioSource(context, ref);
    if (src == null || !mounted) return;
    setState(() => base ? _base = src : _layer = src);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final baseLen = _base?.duration?.inSeconds.toDouble() ?? 0;
    final maxOffset = baseLen > 1 ? baseLen : 60.0;
    return Scaffold(
      appBar: AppBar(title: const Text('Mix')),
      body: ListView(
        padding: const EdgeInsets.all(HangoutSpacing.md),
        children: [
          _TrackSlot(
            key: const Key('mix_base'),
            label: 'Main track',
            icon: Icons.music_note_rounded,
            source: _base,
            onPick: () => _pick(true),
          ),
          _DbSlider(
            label: 'Main volume',
            value: _baseDb,
            onChanged: (v) => setState(() => _baseDb = v),
          ),
          const SizedBox(height: HangoutSpacing.md),
          _TrackSlot(
            key: const Key('mix_layer'),
            label: 'Layer on top',
            icon: Icons.layers_rounded,
            source: _layer,
            onPick: () => _pick(false),
          ),
          _DbSlider(
            label: 'Layer volume',
            value: _layerDb,
            onChanged: (v) => setState(() => _layerDb = v),
          ),
          const SizedBox(height: HangoutSpacing.sm),
          Text(
            'Layer starts at ${formatClock(Duration(milliseconds: (_offset * 1000).round()))}',
            style: t.titleMedium,
          ),
          Slider(
            value: _offset.clamp(0, maxOffset),
            max: maxOffset,
            onChanged: (v) => setState(() => _offset = v),
          ),
          Text(
            'Layer fade in/out  ${_layerFade.toStringAsFixed(1)} s',
            style: t.titleMedium,
          ),
          Slider(
            value: _layerFade,
            max: 8,
            divisions: 16,
            onChanged: (v) => setState(() => _layerFade = v),
          ),
          Text(
            'Tip: lower the layer for a voice-over, or raise it to put a beat under a vocal.',
            style: t.bodySmall?.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: 96),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            HangoutSpacing.md,
            HangoutSpacing.xs,
            HangoutSpacing.md,
            HangoutSpacing.sm,
          ),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
            onPressed: _base == null || _layer == null
                ? null
                : () {
                    final fade = Duration(
                      milliseconds: (_layerFade * 1000).round(),
                    );
                    showExportSheet(
                      context,
                      RenderRequest(
                        name: '${_base!.title} (mix)',
                        segments: [
                          StudioSegment(uri: _base!.uri, gainDb: _baseDb),
                        ],
                        overlays: [
                          StudioSegment(
                            uri: _layer!.uri,
                            gainDb: _layerDb,
                            fadeIn: fade,
                            fadeOut: fade,
                            offset: Duration(
                              milliseconds: (_offset * 1000).round(),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
            icon: const Icon(Icons.layers_rounded),
            label: Text(
              _base == null || _layer == null
                  ? 'Choose both tracks'
                  : 'Mix tracks',
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackSlot extends ConsumerWidget {
  const _TrackSlot({
    super.key,
    required this.label,
    required this.icon,
    required this.source,
    required this.onPick,
  });
  final String label;
  final IconData icon;
  final StudioSource? source;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final previewing =
        source != null && ref.watch(studioPreviewProvider) == source!.uri;
    return Material(
      color: c.bgElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HangoutRadii.lg),
        side: BorderSide(color: c.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: HangoutSpacing.md,
          vertical: 6,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: c.accentSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: c.accentPrimary),
        ),
        title: Text(
          source?.title ?? label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(source == null ? 'Tap to choose' : label),
        trailing: source == null
            ? const Icon(Icons.add_rounded)
            : IconButton(
                tooltip: previewing ? 'Stop' : 'Play',
                onPressed: () => ref
                    .read(studioPreviewProvider.notifier)
                    .toggle(source!.uri),
                icon: Icon(
                  previewing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                ),
              ),
        onTap: onPick,
      ),
    );
  }
}

class _DbSlider extends StatelessWidget {
  const _DbSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = '${value >= 0 ? '+' : ''}${value.toStringAsFixed(0)} dB';
    return Row(
      children: [
        SizedBox(width: 110, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: -18,
            max: 6,
            divisions: 24,
            label: v,
            onChanged: onChanged,
          ),
        ),
        SizedBox(width: 52, child: Text(v, textAlign: TextAlign.end)),
      ],
    );
  }
}
