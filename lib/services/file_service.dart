import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Wraps the system "save file" and "open file" screens.
class FileService {
  FileService._();

  /// Returns true if the file was saved, false if the user cancelled.
  static Future<bool> saveBytes({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final path = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: bytes,
    );
    return path != null;
  }

  /// Lets the user choose a file and returns its bytes, or null if cancelled.
  static Future<Uint8List?> pickBytes() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final f = result.files.first;
    if (f.bytes != null) return f.bytes;
    if (f.path != null) return File(f.path!).readAsBytes();
    return null;
  }
}
