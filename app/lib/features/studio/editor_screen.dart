import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/studio/studio_bridge.dart';
import '../../core/studio/studio_providers.dart';
import '../../design_system/tokens.dart';
import 'export_sheet.dart';
import 'source_picker.dart';
import 'waveform_view.dart';

enum StudioTool {
  trim('Trim', 'Keep only the part you choose', Icons.content_cut_rounded),
  cut(
    'Cut out',
    'Remove a part from the middle',
    Icons.remove_circle_outline_rounded,
  ),
  split('Split', 'Make two files at a point', Icons.call_split_rounded),
  fade(
    'Fade & volume',
    'Smooth starts, ends and loudness',
    Icons.graphic_eq_rounded,
  ),
  merge('Merge', 'Join songs back to back', Icons.queue_music_rounded),
  mix('Mix', 'Layer one track over another', Icons.layers_rounded);

  const StudioTool(this.label, this.blurb, this.icon);
  final String label;
  final String blurb;
  final IconData icon;
}

/// Single-source editor for trim, cut, split and fade/volume.
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key, required this.tool, this.source});

  final StudioTool tool;
  final StudioSource? source;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  StudioSource? _source;
  Waveform? _wave;
  String? _error;
  bool _loading = false;
  Duration _start = Duration.zero;
  Duration _end = Duration.zero;
  double _fadeIn = 0; // seconds
  double _fadeOut = 0;
  double _gainDb = 0;
  bool _normalize = false;
  Duration? _playhead;
  double _loadProgress = 0;
  Timer? _ticker;
  late final StudioPreviewNotifier _previewer;

  @override
  void initState() {
    super.initState();
    _previewer = ref.read(studioPreviewProvider.notifier);
    _source = widget.source;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_source == null) {
        _choose();
      } else {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    // Stop any preview this screen started.
    _previewer.stop();
    super.dispose();
  }

  Future<void> _choose() async {
    final src = await pickStudioSource(context, ref);
    if (!mounted) return;
    if (src == null) {
      if (_source == null) Navigator.of(context).maybePop();
      return;
    }
    setState(() => _source = src);
    await _load();
  }

  Future<void> _load() async {
    final src = _source!;
    setState(() {
      _loading = true;
      _error = null;
      _wave = null;
    });
    try {
      _loadProgress = 0;
      final w = await ref
          .read(studioBridgeProvider)
          .analyze(
            src.uri,
            onProgress: (p) {
              if (mounted) setState(() => _loadProgress = p);
            },
          );
      if (!mounted) return;
      final d = w.duration;
      setState(() {
        _wave = w;
        _loading = false;
        switch (widget.tool) {
          case StudioTool.trim:
            _start = Duration(milliseconds: (d.inMilliseconds * 0.1).round());
            _end = Duration(milliseconds: (d.inMilliseconds * 0.9).round());
          case StudioTool.cut:
            _start = Duration(milliseconds: (d.inMilliseconds * 0.4).round());
            _end = Duration(milliseconds: (d.inMilliseconds * 0.6).round());
          case StudioTool.split:
            _start = Duration(milliseconds: d.inMilliseconds ~/ 2);
            _end = d;
          default:
            _start = Duration.zero;
            _end = d;
            _fadeIn = 2;
            _fadeOut = 3;
        }
      });
    } on StudioException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  Duration get _total => _wave?.duration ?? Duration.zero;

  Future<void> _preview() async {
    final src = _source;
    if (src == null) return;
    final notifier = ref.read(studioPreviewProvider.notifier);
    final (from, to) = switch (widget.tool) {
      StudioTool.trim || StudioTool.fade => (_start, _end),
      // Hear the join: 3 s before the cut, then the bridge is audible on export.
      StudioTool.cut => (_start - const Duration(seconds: 3), _start),
      StudioTool.split => (
        _start - const Duration(seconds: 3),
        _start + const Duration(seconds: 3),
      ),
      _ => (Duration.zero, _total),
    };
    await notifier.toggle(
      src.uri,
      start: from < Duration.zero ? Duration.zero : from,
      end: to > _total ? _total : to,
    );
    _ticker?.cancel();
    if (ref.read(studioPreviewProvider) == src.uri) {
      _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) async {
        final pos = await ref.read(studioBridgeProvider).previewPosition();
        if (!mounted) return;
        setState(() => _playhead = pos);
        if (pos == null) _ticker?.cancel();
      });
    } else {
      setState(() => _playhead = null);
    }
  }

  String get _baseName {
    final t = _source?.title ?? 'Audio';
    return switch (widget.tool) {
      StudioTool.trim => '$t (trim)',
      StudioTool.cut => '$t (edit)',
      StudioTool.fade => '$t (faded)',
      _ => t,
    };
  }

  Future<void> _export() async {
    final src = _source!;
    final fadeIn = Duration(milliseconds: (_fadeIn * 1000).round());
    final fadeOut = Duration(milliseconds: (_fadeOut * 1000).round());
    switch (widget.tool) {
      case StudioTool.split:
        await _exportSplit(src);
        return;
      case StudioTool.cut:
        await showExportSheet(
          context,
          RenderRequest(
            name: _baseName,
            segments: [
              StudioSegment(uri: src.uri, end: _start),
              StudioSegment(uri: src.uri, start: _end),
            ],
            // A short crossfade hides the click at the join.
            crossfade: const Duration(milliseconds: 40),
            masterGainDb: _gainDb,
            normalize: _normalize,
            fadeIn: fadeIn,
            fadeOut: fadeOut,
          ),
        );
      default:
        await showExportSheet(
          context,
          RenderRequest(
            name: _baseName,
            segments: [StudioSegment(uri: src.uri, start: _start, end: _end)],
            masterGainDb: _gainDb,
            normalize: _normalize,
            fadeIn: fadeIn,
            fadeOut: fadeOut,
          ),
        );
    }
  }

  /// Split renders two files, one after the other.
  Future<void> _exportSplit(StudioSource src) async {
    final bridge = ref.read(studioBridgeProvider);
    final messenger = ScaffoldMessenger.of(context);
    final progress = ValueNotifier<double>(0);
    var cancelled = false;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Splitting…'),
          content: ValueListenableBuilder<double>(
            valueListenable: progress,
            builder: (_, p, _) =>
                LinearProgressIndicator(value: p <= 0 ? null : p),
          ),
          actions: [
            TextButton(
              onPressed: () {
                cancelled = true;
                bridge.cancel();
              },
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
    try {
      final a = await bridge.render(
        RenderRequest(
          name: '${src.title} (part 1)',
          segments: [StudioSegment(uri: src.uri, end: _start)],
          masterGainDb: _gainDb,
          normalize: _normalize,
        ),
        onProgress: (p) => progress.value = p / 2,
      );
      if (cancelled) throw const StudioException('Cancelled', cancelled: true);
      await bridge.render(
        RenderRequest(
          name: '${src.title} (part 2)',
          segments: [StudioSegment(uri: src.uri, start: _start)],
          masterGainDb: _gainDb,
          normalize: _normalize,
        ),
        onProgress: (p) => progress.value = 0.5 + p / 2,
      );
      await ref.read(studioExportsProvider.notifier).refresh();
      if (mounted) Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Made 2 files: "${a.name}" and part 2. Find them in Studio.',
          ),
        ),
      );
      if (mounted) Navigator.of(context).maybePop();
    } on StudioException catch (e) {
      await ref.read(studioExportsProvider.notifier).refresh();
      if (mounted) Navigator.of(context).pop();
      if (!e.cancelled) {
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  void _nudge(bool start, int ms) {
    setState(() {
      if (start) {
        final v = _start + Duration(milliseconds: ms);
        final max = widget.tool == StudioTool.split
            ? _total
            : _end - const Duration(milliseconds: 300);
        _start = v < Duration.zero ? Duration.zero : (v > max ? max : v);
      } else {
        final v = _end + Duration(milliseconds: ms);
        final min = _start + const Duration(milliseconds: 300);
        _end = v > _total ? _total : (v < min ? min : v);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final src = _source;
    final previewing =
        src != null && ref.watch(studioPreviewProvider) == src.uri;
    final tool = widget.tool;
    final kept = switch (tool) {
      StudioTool.cut => _total - (_end - _start),
      StudioTool.split => _start,
      _ => _end - _start,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(tool.label),
        actions: [
          if (src != null)
            TextButton(onPressed: _choose, child: const Text('Change')),
        ],
      ),
      body: src == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(HangoutSpacing.md),
              children: [
                Text(
                  src.title,
                  style: t.titleLarge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (src.artist != null && src.artist!.isNotEmpty)
                  Text(
                    src.artist!,
                    style: t.bodyMedium?.copyWith(color: c.textSecondary),
                  ),
                const SizedBox(height: HangoutSpacing.md),
                if (_loading)
                  Container(
                    height: 168,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(HangoutRadii.md),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 180,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              HangoutRadii.pill,
                            ),
                            child: LinearProgressIndicator(
                              value: _loadProgress <= 0 ? null : _loadProgress,
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(height: HangoutSpacing.sm),
                        Text(
                          _loadProgress <= 0
                              ? 'Reading the audio…'
                              : 'Reading the audio… ${(_loadProgress * 100).round()}%',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  )
                else if (_error != null)
                  _ErrorBox(message: _error!, onRetry: _load, onChange: _choose)
                else if (_wave != null) ...[
                  WaveformEditor(
                    key: const Key('studio_waveform'),
                    waveform: _wave!,
                    start: _start,
                    end: _end,
                    playhead: _playhead,
                    meaning: switch (tool) {
                      StudioTool.cut => RangeMeaning.remove,
                      StudioTool.split => RangeMeaning.point,
                      _ => RangeMeaning.keep,
                    },
                    onChanged: (s, e) => setState(() {
                      _start = s;
                      _end = e;
                    }),
                  ),
                  const SizedBox(height: HangoutSpacing.xs),
                  Row(
                    children: [
                      Text(
                        '0:00',
                        style: t.bodySmall?.copyWith(color: c.textMuted),
                      ),
                      const Spacer(),
                      Text(
                        switch (tool) {
                          StudioTool.cut => 'Result ${formatClock(kept)}',
                          StudioTool.split =>
                            'Part 1 ${formatClock(_start)} · Part 2 ${formatClock(_total - _start)}',
                          _ => 'Selection ${formatClock(kept)}',
                        },
                        style: t.bodySmall?.copyWith(
                          color: c.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatClock(_total),
                        style: t.bodySmall?.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: HangoutSpacing.md),
                  _TimeRow(
                    label: tool == StudioTool.split
                        ? 'Split at'
                        : (tool == StudioTool.cut ? 'Remove from' : 'Start'),
                    value: _start,
                    onNudge: (ms) => _nudge(true, ms),
                  ),
                  if (tool != StudioTool.split)
                    _TimeRow(
                      label: tool == StudioTool.cut ? 'Remove to' : 'End',
                      value: _end,
                      onNudge: (ms) => _nudge(false, ms),
                    ),
                  const SizedBox(height: HangoutSpacing.sm),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _preview,
                    icon: Icon(
                      previewing
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      previewing
                          ? 'Stop preview'
                          : switch (tool) {
                              StudioTool.cut => 'Hear up to the cut',
                              StudioTool.split => 'Hear around the split',
                              _ => 'Preview selection',
                            },
                    ),
                  ),
                  const SizedBox(height: HangoutSpacing.lg),
                  _Panel(
                    title: 'Sound',
                    children: [
                      if (tool != StudioTool.split) ...[
                        _SliderRow(
                          label: 'Fade in',
                          valueLabel: '${_fadeIn.toStringAsFixed(1)} s',
                          value: _fadeIn,
                          max: 10,
                          onChanged: (v) => setState(() => _fadeIn = v),
                        ),
                        _SliderRow(
                          label: 'Fade out',
                          valueLabel: '${_fadeOut.toStringAsFixed(1)} s',
                          value: _fadeOut,
                          max: 10,
                          onChanged: (v) => setState(() => _fadeOut = v),
                        ),
                      ],
                      _SliderRow(
                        label: 'Volume',
                        valueLabel:
                            '${_gainDb >= 0 ? '+' : ''}${_gainDb.toStringAsFixed(0)} dB',
                        value: _gainDb,
                        min: -12,
                        max: 12,
                        divisions: 24,
                        onChanged: (v) => setState(() => _gainDb = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Normalize loudness'),
                        subtitle: const Text(
                          'Raise the peak to full level without clipping',
                        ),
                        value: _normalize,
                        onChanged: (v) => setState(() => _normalize = v),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 96),
              ],
            ),
      bottomNavigationBar: _wave == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  HangoutSpacing.md,
                  HangoutSpacing.xs,
                  HangoutSpacing.md,
                  HangoutSpacing.sm,
                ),
                child: FilledButton.icon(
                  key: const Key('studio_export'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  onPressed: _export,
                  icon: Icon(
                    tool == StudioTool.split
                        ? Icons.call_split_rounded
                        : Icons.ios_share_rounded,
                  ),
                  label: Text(
                    tool == StudioTool.split ? 'Split into 2 files' : 'Export',
                  ),
                ),
              ),
            ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({
    required this.message,
    required this.onRetry,
    required this.onChange,
  });
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(HangoutSpacing.md),
      decoration: BoxDecoration(
        color: c.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(HangoutRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          const SizedBox(height: HangoutSpacing.xs),
          Row(
            children: [
              TextButton(onPressed: onRetry, child: const Text('Try again')),
              TextButton(
                onPressed: onChange,
                child: const Text('Pick another file'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.value,
    required this.onNudge,
  });
  final String label;
  final Duration value;
  final void Function(int ms) onNudge;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(child: Text(label, style: t.bodyMedium)),
        IconButton(
          tooltip: '$label back 0.1 seconds',
          onPressed: () => onNudge(-100),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        SizedBox(
          width: 64,
          child: Text(
            formatClock(value, tenths: true),
            textAlign: TextAlign.center,
            style: t.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        IconButton(
          tooltip: '$label forward 0.1 seconds',
          onPressed: () => onNudge(100),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        HangoutSpacing.md,
        HangoutSpacing.sm,
        HangoutSpacing.md,
        HangoutSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: c.bgElevated,
        borderRadius: BorderRadius.circular(HangoutRadii.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...children,
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox(width: 76, child: Text(label, style: t.bodyMedium)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions ?? ((max - min) * 2).round(),
            label: valueLabel,
            semanticFormatterCallback: (_) => '$label $valueLabel',
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 56,
          child: Text(valueLabel, textAlign: TextAlign.end, style: t.bodySmall),
        ),
      ],
    );
  }
}
