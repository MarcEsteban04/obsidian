import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/documents/office_reader.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/filter_pill.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../application/file_preview.dart';
import '../../domain/vault_file.dart';
import 'file_badge.dart';

/// The file itself, shown inside the app when it can be: PDFs page by
/// page, sheets as tables, documents and text as text, images zoomable.
/// Anything else offers to open in another app.
class FilePreviewView extends ConsumerWidget {
  const FilePreviewView({
    super.key,
    required this.file,
    required this.onOpenElsewhere,
  });

  final VaultFile file;
  final VoidCallback onOpenElsewhere;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (file.preview == FilePreview.none) {
      return _NoPreview(
        file: file,
        message: 'This kind of file opens in another app.',
        onOpenElsewhere: onOpenElsewhere,
      );
    }

    final content = ref.watch(
      filePreviewProvider((fileId: file.fileId, kind: file.preview)),
    );
    return switch (content) {
      AsyncData(:final value) => switch (value) {
        PdfContent(:final bytes) => PdfViewer.data(
          bytes,
          sourceName: file.name,
          params: const PdfViewerParams(
            backgroundColor: AppColors.surface,
            margin: 12,
            pageDropShadow: null,
          ),
        ),
        TextContent(:final text, :final truncated) => _TextPreview(
          text: text,
          truncated: truncated,
          mono: file.format == FileFormat.text,
        ),
        TableContent(:final sheets) => _TablePreview(sheets: sheets),
        ImageContent(:final bytes) => InteractiveViewer(
          maxScale: 6,
          child: Center(child: Image.memory(bytes)),
        ),
        UnreadableContent() => _NoPreview(
          file: file,
          message:
              "Couldn't show this file here. It may be damaged or "
              'password-protected.',
          onOpenElsewhere: onOpenElsewhere,
        ),
      },
      AsyncError() => _NoPreview(
        file: file,
        message: "Couldn't decrypt this file.",
        onOpenElsewhere: null,
      ),
      _ => const Center(child: CircularProgressIndicator(color: AppColors.ink)),
    };
  }
}

class _TextPreview extends StatelessWidget {
  const _TextPreview({
    required this.text,
    required this.truncated,
    required this.mono,
  });

  final String text;
  final bool truncated;

  /// Code-like text (logs, JSON) keeps its columns.
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      height: 1.55,
      fontFamily: mono ? 'monospace' : null,
      fontSize: mono ? 13 : null,
    );
    if (text.trim().isEmpty) {
      return Center(
        child: Text(
          'This file is empty.',
          style: style?.copyWith(color: AppColors.textMuted),
        ),
      );
    }
    return SelectionArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: [
          Text(text, style: style),
          if (truncated) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Only the start of this long file is shown here. Open it in '
              'another app to see it all.',
              style: style?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// A sheet as a grid with column letters and row numbers, scrolling both
/// ways; tabs switch between sheets.
class _TablePreview extends StatefulWidget {
  const _TablePreview({required this.sheets});

  final List<Sheet> sheets;

  @override
  State<_TablePreview> createState() => _TablePreviewState();
}

class _TablePreviewState extends State<_TablePreview> {
  int _index = 0;
  final _horizontal = ScrollController();

  static const _rowHeight = 38.0;
  static const _numberWidth = 44.0;

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  /// "A".."Z", "AA"…
  static String _letters(int column) {
    var n = column + 1;
    final out = StringBuffer();
    while (n > 0) {
      final r = (n - 1) % 26;
      out.write(String.fromCharCode(65 + r));
      n = (n - 1) ~/ 26;
    }
    return out.toString().split('').reversed.join();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sheet = widget.sheets[_index];
    final rows = sheet.rows;
    final columns = rows.isEmpty ? 0 : rows.first.length;

    // Each column as wide as its longest value (of the first rows), within
    // reason.
    final widths = [
      for (var c = 0; c < columns; c++)
        rows
            .take(150)
            .map((r) => r[c].length * 8.6 + 26)
            .fold(56.0, math.max)
            .clamp(56.0, 260.0),
    ];
    final tableWidth = _numberWidth + widths.fold(0.0, (a, b) => a + b);

    Widget cell(String value, double width, {bool header = false}) => Container(
      width: width,
      height: _rowHeight,
      alignment: header ? Alignment.center : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: header ? AppColors.surface : AppColors.background,
        border: const Border(
          right: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: (header ? text.labelMedium : text.bodySmall)?.copyWith(
          color: header ? AppColors.textSecondary : AppColors.ink,
          fontWeight: header ? FontWeight.w700 : null,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    return Column(
      children: [
        if (widget.sheets.length > 1)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              children: [
                for (final (i, s) in widget.sheets.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterPill(
                      label: s.name,
                      active: i == _index,
                      onTap: () => setState(() => _index = i),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: rows.isEmpty
              ? Center(
                  child: Text(
                    'This sheet is empty.',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                )
              : Scrollbar(
                  controller: _horizontal,
                  child: SingleChildScrollView(
                    controller: _horizontal,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: tableWidth,
                      child: Column(
                        children: [
                          // Column letters stay put while rows scroll.
                          Row(
                            children: [
                              cell('', _numberWidth, header: true),
                              for (var c = 0; c < columns; c++)
                                cell(_letters(c), widths[c], header: true),
                            ],
                          ),
                          Expanded(
                            child: ListView.builder(
                              key: ValueKey(_index),
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.xl,
                              ),
                              itemExtent: _rowHeight,
                              itemCount: rows.length,
                              itemBuilder: (context, r) => Row(
                                children: [
                                  cell('${r + 1}', _numberWidth, header: true),
                                  for (var c = 0; c < columns; c++)
                                    cell(rows[r][c], widths[c]),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _NoPreview extends StatelessWidget {
  const _NoPreview({
    required this.file,
    required this.message,
    required this.onOpenElsewhere,
  });

  final VaultFile file;
  final String message;
  final VoidCallback? onOpenElsewhere;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FileBadge(name: file.name, size: 92),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            if (onOpenElsewhere != null) ...[
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: 'Open in another app',
                icon: Icons.open_in_new_rounded,
                onPressed: onOpenElsewhere,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
