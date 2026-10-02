import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/vault_file.dart';

/// Ink tile standing for a file: its kind's icon over its extension.
class FileBadge extends StatelessWidget {
  const FileBadge({super.key, required this.name, this.size = 46});

  final String name;
  final double size;

  static IconData iconOf(FileFormat format) => switch (format) {
    FileFormat.pdf => Icons.picture_as_pdf_outlined,
    FileFormat.spreadsheet => Icons.table_chart_outlined,
    FileFormat.document => Icons.description_outlined,
    FileFormat.slides => Icons.slideshow_outlined,
    FileFormat.text => Icons.notes_rounded,
    FileFormat.image => Icons.image_outlined,
    FileFormat.archive => Icons.folder_zip_outlined,
    FileFormat.other => Icons.insert_drive_file_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final ext = VaultFile.extensionOf(name);
    final label = ext.length > 4 ? ext.substring(0, 4) : ext;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        color: AppColors.ink,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            iconOf(VaultFile.formatOf(ext)),
            size: size * (label.isEmpty ? 0.46 : 0.4),
            color: AppColors.onInk,
          ),
          if (label.isNotEmpty)
            Text(
              label.toUpperCase(),
              maxLines: 1,
              style: TextStyle(
                fontSize: size * 0.18,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: AppColors.onInkMuted,
              ),
            ),
        ],
      ),
    );
  }
}
