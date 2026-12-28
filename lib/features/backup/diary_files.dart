import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

/// Larger than any real diary; anything bigger is not one of ours.
const _maxBytes = 10 * 1024 * 1024;

/// The phone's own save, open and share screens. Nothing here uses the network;
/// a file only leaves the phone if the person sends it somewhere.
class DiaryFiles {
  const DiaryFiles();

  /// False when the person closed the save screen.
  Future<bool> save(String name, String text) async =>
      await FilePicker.saveFile(
        fileName: name,
        bytes: Uint8List.fromList(utf8.encode(text)),
        mimeType: 'application/json',
      ) !=
      null;

  /// The chosen file's text, or null when nothing was chosen.
  Future<String?> open() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    if ((await file.length() ?? 0) > _maxBytes) {
      throw const FormatException('File too large');
    }
    return utf8.decode(await file.xFile.readAsBytes());
  }

  Future<void> share(String name, Uint8List bytes, String mimeType) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: mimeType, name: name)],
        fileNameOverrides: [name],
      ),
    );
  }
}
