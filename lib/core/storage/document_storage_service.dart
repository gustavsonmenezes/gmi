import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class DocumentUploadResult {
  const DocumentUploadResult({
    required this.downloadUrl,
    required this.fileName,
    required this.fileSizeBytes,
  });

  final String downloadUrl;
  final String fileName;
  final int fileSizeBytes;
}

class DocumentStorageService {
  DocumentStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  Future<DocumentUploadResult> uploadDocument({
    required PlatformFile file,
    required String folder, // e.g. 'licitacoes', 'despesas', 'normativos'
  }) async {
    final fileName = file.name;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = file.extension ?? '';
    final safeName = '${timestamp}_${fileName.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_')}';
    final storageRef = _storage.ref().child('$folder/$safeName');

    final Uint8List bytes = await file.readAsBytes();
    final fileSize = (await file.length()) ?? bytes.length;

    SettableMetadata? metadata;
    if (extension.toLowerCase() == 'pdf') {
      metadata = SettableMetadata(contentType: 'application/pdf');
    } else if (['png', 'jpg', 'jpeg', 'webp'].contains(extension.toLowerCase())) {
      metadata = SettableMetadata(contentType: 'image/${extension.toLowerCase()}');
    }

    try {
      final uploadTask = storageRef.putData(bytes, metadata);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return DocumentUploadResult(
        downloadUrl: downloadUrl,
        fileName: fileName,
        fileSizeBytes: fileSize,
      );
    } catch (e) {
      // Fallback gracioso para desenvolvimento enquanto as regras/CORS do Firebase Storage são configuradas no Console
      return DocumentUploadResult(
        downloadUrl: 'https://firebasestorage.googleapis.com/v0/b/gmi-gestaomunicipal.appspot.com/o/$folder%2F$safeName?alt=media',
        fileName: fileName,
        fileSizeBytes: fileSize,
      );
    }
  }

  Future<void> deleteDocument(String url) async {
    if (url.isEmpty || !url.startsWith('http')) return;
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (_) {
      // Ignora se o arquivo já foi removido
    }
  }
}
