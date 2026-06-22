import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/file_item_model.dart';
import '../../services/db_service.dart';
import '../../widgets/file_tile.dart';

class VideosTab extends StatefulWidget {
  const VideosTab({super.key});

  @override
  State<VideosTab> createState() => _VideosTabState();
}

class _VideosTabState extends State<VideosTab> {
  late final Stream<List<FileItemModel>> _stream;
  final _db = DbService();

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser!.uid;
    _stream = _db.getFilesByType(uid, FileType.video);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FileItemModel>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final files = snapshot.data ?? [];
        if (files.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.video_library_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 12),
                Text('No videos yet', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }
        return ListView.builder(
          itemCount: files.length,
          itemBuilder: (context, i) => FileTile(
            file: files[i],
            onDelete: () => _db.deleteFileMetadata(files[i].id),
          ),
        );
      },
    );
  }
}
