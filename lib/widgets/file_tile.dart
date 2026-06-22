import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/file_item_model.dart';

class FileTile extends StatelessWidget {
  final FileItemModel file;
  final VoidCallback? onDelete;

  const FileTile({super.key, required this.file, this.onDelete});

  IconData _iconFor(FileType type) {
    switch (type) {
      case FileType.photo:
        return Icons.image_outlined;
      case FileType.video:
        return Icons.videocam_outlined;
      case FileType.doc:
        return Icons.description_outlined;
    }
  }

  Future<void> _openUrl(BuildContext context) async {
    final uri = Uri.parse(file.cloudinaryUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open file')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(child: Icon(_iconFor(file.fileType))),
      title: Text(file.filename, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        DateFormat('MMM d, yyyy').format(file.uploadedAt),
        style: const TextStyle(fontSize: 12),
      ),
      onTap: () => _openUrl(context),
      trailing: onDelete != null
          ? IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: onDelete,
            )
          : null,
    );
  }
}
