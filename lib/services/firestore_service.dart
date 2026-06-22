import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/file_item_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userFiles(String ownerId) =>
      _db.collection('users').doc(ownerId).collection('files');

  // TODO: add file metadata document
  Future<void> addFile(FileItemModel file) async {
    await _userFiles(file.ownerId).doc(file.id).set(file.toMap());
  }

  // TODO: delete file metadata document
  Future<void> deleteFile(String ownerId, String fileId) async {
    await _userFiles(ownerId).doc(fileId).delete();
  }

  // TODO: stream all files for a user, optionally filtered by type
  Stream<List<FileItemModel>> filesStream(String ownerId,
      {FileType? type}) {
    Query<Map<String, dynamic>> query = _userFiles(ownerId);
    if (type != null) {
      query = query.where('fileType', isEqualTo: type.name);
    }
    return query.snapshots().map(
          (snap) => snap.docs
              .map((doc) => FileItemModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }
}
