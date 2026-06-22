import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/file_item_model.dart';
import '../utils/constants.dart';

class DbService {
  final _db = FirebaseFirestore.instance;

  Future<void> addFileMetadata(FileItemModel file) async {
    await _db.collection(AppConstants.filesCollection).add(file.toMap());
  }

  /// Streams files owned by [uid] of the given [type], newest first.
  /// Sorted client-side to avoid requiring a composite Firestore index.
  Stream<List<FileItemModel>> getFilesByType(String uid, FileType type) {
    return _db
        .collection(AppConstants.filesCollection)
        .where('ownerId', isEqualTo: uid)
        .where('fileType', isEqualTo: type.name)
        .snapshots()
        .map((snap) {
      final items = snap.docs
          .map((doc) => FileItemModel.fromMap(doc.id, doc.data()))
          .toList();
      items.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
      return items;
    });
  }

  Future<void> deleteFileMetadata(String docId) async {
    await _db.collection(AppConstants.filesCollection).doc(docId).delete();
  }
}
