import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ads/ads_service.dart';

import '../../core/state/hangout_providers.dart';
import '../../core/studio/studio_bridge.dart';
import '../../core/studio/studio_providers.dart';
import '../../design_system/tokens.dart';
import '../premium/unlock_sheet.dart';

/// Export options → progress → result actions (play, save, save as, share).
Future<void> showExportSheet(BuildContext context, RenderRequest request) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _ExportSheet(request: request),
  );
}

enum _Phase { options, rendering, done, failed }

class _ExportSheet extends ConsumerStatefulWidget {
  const _ExportSheet({required this.request});
  final RenderRequest request;

  @override
  ConsumerState<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<_ExportSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.request.name,
  );
  StudioFormat _format = StudioFormat.m4a;
  int _kbps = 192;
  _Phase _phase = _Phase.options;
  double _progress = 0;
  StudioExport? _result;
  String? _error;
  String? _status;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final bridge = ref.read(studioBridgeProvider);
    await ref.read(studioPreviewProvider.notifier).stop();
    setState(() {
      _phase = _Phase.rendering;
      _progress = 0;
    });
    try {
      final out = await bridge.render(
        widget.request.copyWith(
          name: _name.text.trim().isEmpty
              ? widget.request.name
              : _name.text.trim(),
          format: _format,
          bitrateKbps: _kbps,
        ),
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      await ref.read(studioExportsProvider.notifier).refresh();
      final lossless = _format == StudioFormat.wav || _kbps >= 256;
      if (lossless) {
        // Spends an ad-earned credit (Premium has none to spend).
        ref.read(appSettingsProvider.notifier).consumeExportCredit();
      }
      if (mounted) {
        setState(() {
          _result = out;
          _phase = _Phase.done;
        });
      }
    } on StudioException catch (e) {
      if (!mounted) return;
      if (e.cancelled) {
        setState(() => _phase = _Phase.options);
      } else {
        setState(() {
          _error = e.message;
          _phase = _Phase.failed;
        });
      }
    }
  }

  Future<void> _run(
    Future<String?> Function() action, {
    bool saved = false,
  }) async {
    setState(() => _busy = true);
    // Shown inside the sheet: a snackbar would sit behind it.
    try {
      final msg = await action();
      if (msg != null && mounted) setState(() => _status = msg);
      // Interstitial only after the file is actually saved, never mid-export.
      if (saved && msg != null && mounted) {
        await maybeShowSaveInterstitial(context, ref);
      }
    } on StudioException catch (e) {
      if (mounted) setState(() => _status = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _phase != _Phase.rendering,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          HangoutSpacing.md,
          0,
          HangoutSpacing.md,
          HangoutSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: AnimatedSize(
          duration: HangoutMotion.standard,
          curve: HangoutMotion.standardCurve,
          child: switch (_phase) {
            _Phase.options => _options(context),
            _Phase.rendering => _rendering(context),
            _Phase.done => _done(context),
            _Phase.failed => _failed(context),
          },
        ),
      ),
    );
  }

  Widget _options(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    // Premium, or a lossless export earned with a rewarded ad.
    final premium = ref.watch(
      appSettingsProvider.select((s) => s.losslessExport),
    );

    void needPremium() {
      // Stays open: after an ad the user picks WAV / 256 kbps right here.
      showUnlockSheet(context, UnlockOffer.export);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Export', style: t.titleLarge),
        const SizedBox(height: HangoutSpacing.md),
        TextField(
          controller: _name,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'File name',
            border: OutlineInputBorder(),
            counterText: '',
          ),
        ),
        const SizedBox(height: HangoutSpacing.md),
        Text('Format', style: t.labelLarge),
        const SizedBox(height: HangoutSpacing.xs),
        Wrap(
          spacing: HangoutSpacing.xs,
          children: [
            for (final f in StudioFormat.values)
              ChoiceChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(f.label),
                    if (f == StudioFormat.wav && !premium) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.workspace_premium_rounded,
                        size: 16,
                        color: c.accentPrimary,
                      ),
                    ],
                  ],
                ),
                selected: _format == f,
                onSelected: (_) {
                  if (f == StudioFormat.wav && !premium) return needPremium();
                  setState(() => _format = f);
                },
              ),
          ],
        ),
        if (_format == StudioFormat.m4a) ...[
          const SizedBox(height: HangoutSpacing.md),
          Text('Quality', style: t.labelLarge),
          const SizedBox(height: HangoutSpacing.xs),
          Wrap(
            spacing: HangoutSpacing.xs,
            children: [
              for (final k in const [128, 192, 256])
                ChoiceChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$k kbps'),
                      if (k == 256 && !premium) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.workspace_premium_rounded,
                          size: 16,
                          color: c.accentPrimary,
                        ),
                      ],
                    ],
                  ),
                  selected: _kbps == k,
                  onSelected: (_) {
                    if (k == 256 && !premium) return needPremium();
                    setState(() => _kbps = k);
                  },
                ),
            ],
          ),
        ],
        const SizedBox(height: HangoutSpacing.md),
        Text(
          'Processed on your phone. Nothing is uploaded. Only edit audio you own or have the rights to use.',
          style: t.bodySmall?.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: HangoutSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: HangoutSpacing.sm),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                key: const Key('studio_export_confirm'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: _export,
                icon: const Icon(Icons.file_download_done_rounded),
                label: const Text('Export'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _rendering(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Exporting…', style: t.titleLarge),
        const SizedBox(height: HangoutSpacing.lg),
        ClipRRect(
          borderRadius: BorderRadius.circular(HangoutRadii.pill),
          child: LinearProgressIndicator(
            value: _progress <= 0 ? null : _progress,
            minHeight: 8,
            backgroundColor: c.bgSurface,
          ),
        ),
        const SizedBox(height: HangoutSpacing.xs),
        Text(
          '${(_progress * 100).clamp(0, 100).round()}% · you can keep listening meanwhile',
          style: t.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: HangoutSpacing.md),
        TextButton(
          onPressed: () => ref.read(studioBridgeProvider).cancel(),
          child: const Text('Cancel export'),
        ),
      ],
    );
  }

  Widget _done(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final r = _result!;
    final previewing = ref.watch(studioPreviewProvider) == r.path;
    final bridge = ref.read(studioBridgeProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.check_circle_rounded, color: c.success, size: 28),
            const SizedBox(width: HangoutSpacing.sm),
            Expanded(child: Text('Export ready', style: t.titleLarge)),
          ],
        ),
        const SizedBox(height: HangoutSpacing.sm),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: IconButton.filled(
            tooltip: previewing ? 'Stop' : 'Play',
            onPressed: () =>
                ref.read(studioPreviewProvider.notifier).toggle(r.path),
            icon: Icon(
              previewing ? Icons.stop_rounded : Icons.play_arrow_rounded,
            ),
          ),
          title: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            '${r.format.toUpperCase()} · ${r.duration == null ? '' : '${formatClock(r.duration!)} · '}${formatBytes(r.sizeBytes)}',
          ),
        ),
        if (_status != null)
          Container(
            margin: const EdgeInsets.only(bottom: HangoutSpacing.xs),
            padding: const EdgeInsets.symmetric(
              horizontal: HangoutSpacing.sm,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: c.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(HangoutRadii.sm),
            ),
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: 18, color: c.success),
                const SizedBox(width: HangoutSpacing.xs),
                Expanded(child: Text(_status!, style: t.bodyMedium)),
              ],
            ),
          ),
        const SizedBox(height: HangoutSpacing.xs),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: _busy
              ? null
              : () => _run(
                  () async => 'Saved to ${await bridge.saveToMusic(r)}',
                  saved: true,
                ),
          icon: const Icon(Icons.library_music_rounded),
          label: const Text('Save to Music'),
        ),
        const SizedBox(height: HangoutSpacing.xs),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _busy
                    ? null
                    : () => _run(
                        () async => await bridge.saveAs(r)
                            ? 'Saved to the folder you chose'
                            : null,
                        saved: true,
                      ),
                icon: const Icon(Icons.save_alt_rounded),
                label: const Text('Save as…'),
              ),
            ),
            const SizedBox(width: HangoutSpacing.xs),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await bridge.share(r);
                        return null;
                      }),
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Share'),
              ),
            ),
          ],
        ),
        const SizedBox(height: HangoutSpacing.xs),
        TextButton(
          onPressed: () {
            ref.read(studioPreviewProvider.notifier).stop();
            Navigator.of(context).pop();
          },
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _failed(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.error_outline_rounded, color: c.error, size: 28),
            const SizedBox(width: HangoutSpacing.sm),
            Expanded(child: Text('Export failed', style: t.titleLarge)),
          ],
        ),
        const SizedBox(height: HangoutSpacing.sm),
        Text(_error ?? 'Something went wrong.', style: t.bodyMedium),
        const SizedBox(height: HangoutSpacing.md),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => setState(() => _phase = _Phase.options),
          child: const Text('Try again'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
