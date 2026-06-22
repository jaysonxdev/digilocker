import 'dart:io';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/file_item_model.dart';
import '../../services/cloudinary_service.dart';
import '../../services/db_service.dart';
import '../../widgets/custom_button.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  // FileType here refers to our model enum (unambiguous since file_picker is aliased as fp)
  FileType _selectedType = FileType.photo;
  File? _pickedFile;
  String? _pickedName;
  bool _uploading = false;

  final _cloudinary = CloudinaryService();
  final _db = DbService();
  final _imagePicker = ImagePicker();

  Future<void> _pickFile() async {
    File? file;
    String? name;

    try {
      if (_selectedType == FileType.photo) {
        final xfile = await _imagePicker.pickImage(source: ImageSource.gallery);
        if (xfile == null) return;
        file = File(xfile.path);
        name = xfile.name;
      } else if (_selectedType == FileType.video) {
        final xfile = await _imagePicker.pickVideo(source: ImageSource.gallery);
        if (xfile == null) return;
        file = File(xfile.path);
        name = xfile.name;
      } else {
        final result = await fp.FilePicker.platform.pickFiles(
          type: fp.FileType.custom,
          allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'xls', 'xlsx', 'ppt', 'pptx'],
        );
        if (result == null || result.files.single.path == null) return;
        file = File(result.files.single.path!);
        name = result.files.single.name;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick file: $e')),
        );
      }
      return;
    }

    setState(() {
      _pickedFile = file;
      _pickedName = name;
    });
  }

  Future<void> _upload() async {
    final file = _pickedFile;
    final name = _pickedName;
    if (file == null || name == null) return;

    setState(() => _uploading = true);
    try {
      final url = await _cloudinary.uploadFile(file);
      final uid = FirebaseAuth.instance.currentUser!.uid;
      await _db.addFileMetadata(
        FileItemModel(
          id: '',
          filename: name,
          fileType: _selectedType,
          cloudinaryUrl: url,
          ownerId: uid,
          uploadedAt: DateTime.now(),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Upload successful!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload File')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<FileType>(
              segments: [
                ButtonSegment(
                  value: FileType.photo,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Photo'),
                ),
                ButtonSegment(
                  value: FileType.video,
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Video'),
                ),
                ButtonSegment(
                  value: FileType.doc,
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Doc'),
                ),
              ],
              selected: {_selectedType},
              onSelectionChanged: (s) => setState(() {
                _selectedType = s.first;
                _pickedFile = null;
                _pickedName = null;
              }),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _uploading ? null : _pickFile,
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _pickedFile != null
                        ? const Color(0xFF4F6AF5)
                        : Colors.grey,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _pickedFile == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 48,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tap to select a file',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.insert_drive_file_outlined,
                            size: 48,
                            color: Color(0xFF4F6AF5),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              _pickedName!,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 24),
            CustomButton(
              label: 'Upload',
              onPressed: _pickedFile != null ? _upload : null,
              isLoading: _uploading,
            ),
          ],
        ),
      ),
    );
  }
}
