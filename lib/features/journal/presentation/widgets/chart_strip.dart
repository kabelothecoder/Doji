import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/widgets/widgets.dart';

/// A trade's chart screenshots: thumbnails (tap = full size, pinch to zoom),
/// remove, and "add a chart". No design file; built from core widgets.
class ChartStrip extends StatelessWidget {
  const ChartStrip({super.key, required this.paths, required this.onAdd, required this.onRemove});

  final List<String> paths;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  void _open(BuildContext context, String path, int n) => showDialog<void>(
    context: context,
    builder: (_) => Dialog.fullscreen(
      backgroundColor: DojiColors.bg,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 6,
              child: Center(
                child: Image.file(File(path), semanticLabel: 'chart $n', errorBuilder: _missing),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: SafeArea(
              child: IconButton(
                tooltip: 'close',
                icon: const Icon(Icons.close, color: DojiColors.textPrimary),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  static Widget _missing(BuildContext _, Object _, StackTrace? _) =>
      Center(child: Text('image not on this device', style: DojiType.hint.copyWith(fontSize: 12)));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('CHARTS', style: DojiType.label.copyWith(fontSize: 11))),
        const SizedBox(height: 10),
        if (paths.isEmpty)
          Text(
            'add your entry and exit charts. a screenshot from your platform is enough.',
            style: DojiType.callout.copyWith(fontSize: 14),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (i, p) in paths.indexed)
                Stack(
                  children: [
                    DojiPressable(
                      semanticLabel: 'chart ${i + 1}, open full size',
                      borderRadius: BorderRadius.circular(DojiRadius.chip),
                      onPressed: () => _open(context, p, i + 1),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(DojiRadius.chip),
                        child: Container(
                          width: 132,
                          height: 88,
                          color: DojiColors.elevated2,
                          child: Image.file(
                            File(p),
                            fit: BoxFit.cover,
                            cacheWidth: 400,
                            errorBuilder: _missing,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: -4,
                      right: -4,
                      child: IconButton(
                        tooltip: 'remove chart ${i + 1}',
                        icon: const Icon(Icons.cancel, size: 20, color: DojiColors.textSecondary),
                        onPressed: () => onRemove(p),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        const SizedBox(height: 12),
        DojiButton(
          label: 'add a chart',
          variant: DojiButtonVariant.outline,
          size: DojiButtonSize.regular,
          onPressed: onAdd,
        ),
      ],
    );
  }
}
