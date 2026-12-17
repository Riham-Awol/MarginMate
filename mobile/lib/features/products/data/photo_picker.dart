import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// A photo chosen by the user, ready to upload.
class PickedPhoto {
  const PickedPhoto(this.bytes, this.contentType);
  final Uint8List bytes;
  final String contentType;
}

enum PhotoSource { camera, gallery }

/// Opens the camera or gallery. Returns null if the user cancels. Files that are not JPEG, PNG or WebP
/// are still returned; the server rejects them with UNSUPPORTED_FILE_TYPE and the app says why.
typedef PickPhoto = Future<PickedPhoto?> Function(PhotoSource source);

/// Detects the image type from its first bytes (the server checks the same way).
String? imageContentType(Uint8List b) {
  if (b.length >= 3 && b[0] == 0xff && b[1] == 0xd8 && b[2] == 0xff) return 'image/jpeg';
  if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4e && b[3] == 0x47) return 'image/png';
  if (b.length >= 12 && String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' && String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') return 'image/webp';
  return null;
}

/// Uses the system picker. Photos are resized to at most 1200 px and re-compressed, which keeps
/// uploads small on slow mobile data (the server limit is 5 MB).
final pickPhotoProvider = Provider<PickPhoto>((ref) {
  final picker = ImagePicker();
  return (source) async {
    final file = await picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 80,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final type = imageContentType(bytes);
    return type == null ? PickedPhoto(bytes, 'application/octet-stream') : PickedPhoto(bytes, type);
  };
});
