import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../application/vault_context.dart';
import 'vault_ref_chip.dart';

/// Renders the small slice of Markdown Obsidia writes: headings, bullet
/// and numbered lists, code blocks, **bold**, `code`, and `[[kind:id]]`
/// vault tags as chips.
class ObsidiaMarkdown extends StatelessWidget {
  const ObsidiaMarkdown(this.source, {super.key});

  final String source;

  static final _bullet = RegExp(r'^\s*[-*•]\s+(.*)$');
  static final _numbered = RegExp(r'^\s*(\d+)[.)]\s+(.*)$');
  static final _heading = RegExp(r'^\s*#{1,6}\s+(.*)$');
  static final _inline = RegExp(
    r'\[\[(link|login|note|folder|photo):(\d+)\]\]|\*\*(.+?)\*\*|`([^`]+)`',
  );

  /// Typographic characters models like to emit that Manrope can't draw
  /// (they'd show as tofu or underscores), mapped to plain equivalents.
  static final _unsupported = RegExp('[‐‑   ]');

  static String _plain(String s) => s.replaceAllMapped(
    _unsupported,
    (m) => m[0] == '‐' || m[0] == '‑' ? '-' : ' ',
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final body = text.bodyLarge?.copyWith(height: 1.5, fontSize: 15.5);
    final blocks = <Widget>[];
    final paragraph = <String>[];
    final code = <String>[];
    var inCode = false;

    void flushParagraph() {
      if (paragraph.isEmpty) return;
      blocks.add(_rich(paragraph.join('\n'), body));
      paragraph.clear();
    }

    for (final line in _plain(source).split('\n')) {
      if (line.trimLeft().startsWith('```')) {
        if (inCode) {
          blocks.add(_CodeBlock(code.join('\n')));
          code.clear();
        } else {
          flushParagraph();
        }
        inCode = !inCode;
        continue;
      }
      if (inCode) {
        code.add(line);
        continue;
      }

      final bullet = _bullet.firstMatch(line);
      final numbered = _numbered.firstMatch(line);
      final heading = _heading.firstMatch(line);
      if (line.trim().isEmpty) {
        flushParagraph();
      } else if (heading != null) {
        flushParagraph();
        blocks.add(
          _rich(
            heading.group(1)!,
            text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        );
      } else if (bullet != null) {
        flushParagraph();
        blocks.add(_ListRow(marker: '•', child: _rich(bullet.group(1)!, body)));
      } else if (numbered != null) {
        flushParagraph();
        blocks.add(
          _ListRow(
            marker: '${numbered.group(1)}.',
            child: _rich(numbered.group(2)!, body),
          ),
        );
      } else {
        paragraph.add(line);
      }
    }
    flushParagraph();
    // A reply cut off mid code block still shows what arrived.
    if (code.isNotEmpty) blocks.add(_CodeBlock(code.join('\n')));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: blocks,
    );
  }

  Widget _rich(String source, TextStyle? style) {
    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in _inline.allMatches(source)) {
      if (match.start > start) {
        spans.add(TextSpan(text: source.substring(start, match.start)));
      }
      if (match.group(1) != null) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: VaultRefChip(
              kind: VaultRefKind.values.byName(match.group(1)!),
              id: int.parse(match.group(2)!),
            ),
          ),
        );
      } else if (match.group(3) != null) {
        spans.add(
          TextSpan(
            text: match.group(3),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: match.group(4),
            style: const TextStyle(
              fontFamily: 'monospace',
              backgroundColor: AppColors.surface,
            ),
          ),
        );
      }
      start = match.end;
    }
    if (start < source.length) {
      spans.add(TextSpan(text: source.substring(start)));
    }
    return Text.rich(TextSpan(style: style, children: spans));
  }
}

class _ListRow extends StatelessWidget {
  const _ListRow({required this.marker, required this.child});

  final String marker;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          child: Text(
            marker,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              height: 1.5,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock(this.code);

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
      ),
      child: SelectableText(
        code,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 13.5,
          height: 1.45,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
