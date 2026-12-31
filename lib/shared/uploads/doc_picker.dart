import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/design/tokens.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';

/// A picked document, ready to base64 into the existing payload.
typedef PickedDoc = ({Uint8List bytes, String name});

/// The website FileField's cap: 4 MB per document.
const int kDocMaxBytes = 4 * 1024 * 1024;

/// Longest edge a photographed document is resized to: a salary
/// certificate stays legible at 2000 px, and a 12 MP phone photo
/// (5–8 MB) comes back well under [kDocMaxBytes].
const double kDocPhotoMaxEdge = 2000;

/// JPEG quality for a photographed / gallery document.
const int kDocPhotoQuality = 85;

enum DocSource { camera, gallery, file }

/// Where a document comes from — injectable for tests.
abstract interface class DocSourcePicker {
  Future<PickedDoc?> pick(DocSource source);
}

final class _PlatformDocPicker implements DocSourcePicker {
  const _PlatformDocPicker();

  @override
  Future<PickedDoc?> pick(DocSource source) async {
    switch (source) {
      case DocSource.camera:
      case DocSource.gallery:
        // The platform picker resizes + re-encodes: photos never hit the
        // 4 MB wall that used to dead-end the last step of a finance lead.
        final x = await ImagePicker().pickImage(
          source: source == DocSource.camera
              ? ImageSource.camera
              : ImageSource.gallery,
          maxWidth: kDocPhotoMaxEdge,
          maxHeight: kDocPhotoMaxEdge,
          imageQuality: kDocPhotoQuality,
        );
        if (x == null) return null;
        return (bytes: await x.readAsBytes(), name: x.name);
      case DocSource.file:
        final r = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const [
            'jpg', 'jpeg', 'png', 'webp', 'heic', 'pdf', //
          ],
          withData: true,
        );
        final f = r?.files.firstOrNull;
        final b = f?.bytes;
        if (f == null || b == null) return null;
        return (bytes: b, name: f.name);
    }
  }
}

/// Test seam for [pickDocument].
@visibleForTesting
DocSourcePicker? debugDocSourcePicker;

/// «التقط صورة» · «من الصور» · «ملف (PDF أو صورة)»: picks one document for
/// a finance / request upload. Photos are resized (≤ 2000 px, JPEG 85) so
/// they fit the 4 MB cap; a file over the cap is refused with a hint to
/// photograph it instead. Null when the user cancels or the file is too big.
Future<PickedDoc?> pickDocument(BuildContext context) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final source = await showModalBottomSheet<DocSource>(
    useRootNavigator: true,
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) {
      Widget row(DocSource s, IconData icon, String label) => ListTile(
            minTileHeight: TapTarget.min + 8,
            leading: Icon(icon, size: IconSizes.l),
            title: Text(
              label,
              style: TextStyle(
                fontSize: sheet.rf(TypeScale.bodyLarge),
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () => Navigator.of(sheet).pop(s),
          );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row(DocSource.camera, Icons.photo_camera_outlined, t.docTakePhoto),
          row(DocSource.gallery, Icons.photo_library_outlined, t.docFromPhotos),
          row(DocSource.file, Icons.description_outlined, t.docFromFiles),
          SizedBox(height: sheet.rs(8)),
        ],
      );
    },
  );
  if (source == null) return null;
  final PickedDoc? doc;
  try {
    doc = await (debugDocSourcePicker ?? const _PlatformDocPicker())
        .pick(source);
  } catch (_) {
    // Camera permission denied / picker unavailable.
    messenger?.showSnackBar(SnackBar(content: Text(t.docPickFailed)));
    return null;
  }
  if (doc == null) return null;
  if (doc.bytes.lengthInBytes > kDocMaxBytes) {
    messenger?.showSnackBar(SnackBar(
      content: Text(
        source == DocSource.file ? t.docTooBigTakePhoto : t.finFileTooBig,
      ),
    ));
    return null;
  }
  return doc;
}
