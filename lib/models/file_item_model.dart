enum FileType { photo, video, doc }

class FileItemModel {
  final String id;
  final String filename;
  final FileType fileType;
  final String cloudinaryUrl;
  final String ownerId;
  final DateTime uploadedAt;

  const FileItemModel({
    required this.id,
    required this.filename,
    required this.fileType,
    required this.cloudinaryUrl,
    required this.ownerId,
    required this.uploadedAt,
  });

  factory FileItemModel.fromMap(String id, Map<String, dynamic> map) =>
      FileItemModel(
        id: id,
        filename: map['filename'] as String,
        fileType: FileType.values.firstWhere(
          (e) => e.name == map['fileType'],
          orElse: () => FileType.doc,
        ),
        cloudinaryUrl: map['cloudinaryUrl'] as String,
        ownerId: map['ownerId'] as String,
        uploadedAt: DateTime.parse(map['uploadedAt'] as String),
      );

  Map<String, dynamic> toMap() => {
        'filename': filename,
        'fileType': fileType.name,
        'cloudinaryUrl': cloudinaryUrl,
        'ownerId': ownerId,
        'uploadedAt': uploadedAt.toIso8601String(),
      };
}
