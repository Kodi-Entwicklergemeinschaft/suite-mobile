import 'dart:io';
import 'package:common_components/src/widgets/image_picker/state/image_picker_state.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:common_components/src/widgets/image_picker/controller/image_compression.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/locale.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final imagePickerControllerProvider =
    NotifierProvider<ImagePickerController, ImagePickerState>(
  () => ImagePickerController(),
);

enum PickedListingMediaType { pdf, images }

/// Result of [ImagePickerController.pickFeatureMediaWithDialog] — [files] is
/// exactly one file for [PickedListingMediaType.pdf], or 1..11 files for
/// [PickedListingMediaType.images] (the first is meant for a hero/feature
/// slot, the rest for a gallery).
class PickedListingMedia {
  final PickedListingMediaType type;
  final List<File> files;

  const PickedListingMedia({required this.type, required this.files});
}

class ImagePickerController extends Notifier<ImagePickerState> {
  final ImagePicker _imagePicker = ImagePicker();

  @override
  ImagePickerState build() {
    return ImagePickerState();
  }

  /// custom dialog to pick image
  Future<File?> pickImageWithDialog(BuildContext context) async {
    File? selectedImage;

    await CommonSheet.showWithChild<void>(
      context,
      title: 'select_image_source'.tr,
      cancelButtonText: 'cancel'.tr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              Icons.photo_library,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text('gallery'.tr),
            onTap: () async {
              final image = await _pickImageFromGallery();
              if (image != null) {
                final originalSize = await image.length();
                debugPrint(
                  '[ImagePicker] Gallery - Original file size: ${(originalSize / 1024 / 1024).toStringAsFixed(2)} MB',
                );

                final compressedFile = await compressFile(XFile(image.path));
                final compressedSize = await File(compressedFile.path).length();
                debugPrint(
                  '[ImagePicker] Gallery - Compressed file size: ${(compressedSize / 1024 / 1024).toStringAsFixed(2)} MB',
                );
                debugPrint(
                  '[ImagePicker] Gallery - Compression ratio: ${(100 - (compressedSize / originalSize * 100)).toStringAsFixed(1)}%',
                );

                selectedImage = File(compressedFile.path);
              }
              if (context.mounted) {
                context.pop();
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              Icons.camera_alt,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text('camera'.tr),
            onTap: () async {
              final image = await _pickImageFromCamera();
              if (image != null) {
                final originalSize = await image.length();
                debugPrint(
                  '[ImagePicker] Camera - Original file size: ${(originalSize / 1024 / 1024).toStringAsFixed(2)} MB',
                );

                final compressedFile = await compressFile(XFile(image.path));
                final compressedSize = await File(compressedFile.path).length();
                debugPrint(
                  '[ImagePicker] Camera - Compressed file size: ${(compressedSize / 1024 / 1024).toStringAsFixed(2)} MB',
                );
                debugPrint(
                  '[ImagePicker] Camera - Compression ratio: ${(100 - (compressedSize / originalSize * 100)).toStringAsFixed(1)}%',
                );

                selectedImage = File(compressedFile.path);
              }
              if (context.mounted) {
                context.pop();
              }
            },
          ),
        ],
      ),
    );

    return selectedImage;
  }

  /// Gallery/Camera dialog for adding more images to an existing gallery
  /// strip. Unlike [pickImageWithDialog] (always exactly one image), the
  /// Gallery option here multi-selects up to [limit] images in one go —
  /// platforms that support a selection cap (iOS 14+, Android 13+) grey out
  /// anything past it in the native picker itself, the same as
  /// [pickFeatureMediaWithDialog]'s image option. Camera still captures one
  /// photo at a time, since that's inherently one-shot. Returns null if the
  /// user picked nothing, or if [limit] is already 0.
  Future<List<File>?> pickGalleryImagesWithDialog(
    BuildContext context, {
    required int limit,
    Color? iconColor,
  }) async {
    if (limit <= 0) return null;
    List<File>? selectedImages;

    await CommonSheet.showWithChild<void>(
      context,
      title: 'select_image_source'.tr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              Icons.photo_library,
              color: iconColor ?? Theme.of(context).colorScheme.primary,
            ),
            title: Text('gallery'.tr),
            onTap: () async {
              final results = await _imagePicker.pickMultiImage(limit: limit);
              if (results.isNotEmpty) {
                selectedImages = await Future.wait(
                  results.map(
                    (xfile) async => File((await compressFile(xfile)).path),
                  ),
                );
              }
              if (context.mounted) {
                context.pop();
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              Icons.camera_alt,
              color: iconColor ?? Theme.of(context).colorScheme.primary,
            ),
            title: Text('camera'.tr),
            onTap: () async {
              final image = await _pickImageFromCamera();
              if (image != null) {
                final compressedFile = await compressFile(XFile(image.path));
                selectedImages = [File(compressedFile.path)];
              }
              if (context.mounted) {
                context.pop();
              }
            },
          ),
        ],
      ),
    );

    return selectedImages;
  }

  /// Choose-file-type dialog for a listing's feature media: a single PDF
  /// document, or one-or-more images from the gallery (multi-select, capped
  /// at 11 — 1 for a hero slot + up to 10 for a gallery).
  Future<PickedListingMedia?> pickFeatureMediaWithDialog(
    BuildContext context, {
    Color? iconColor,
  }) async {
    PickedListingMedia? picked;

    await CommonSheet.showWithChild<void>(
      context,
      title: 'choose_file_type'.tr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              Icons.picture_as_pdf,
              color: iconColor ?? Theme.of(context).colorScheme.primary,
            ),
            title: Text('file_type_pdf'.tr),
            onTap: () async {
              final result = await FilePicker.platform.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['pdf'],
              );
              final path = result?.files.single.path;
              if (path != null) {
                picked = PickedListingMedia(
                  type: PickedListingMediaType.pdf,
                  files: [File(path)],
                );
              }
              if (context.mounted) {
                context.pop();
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              Icons.image,
              color: iconColor ?? Theme.of(context).colorScheme.primary,
            ),
            title: Text('file_type_images'.tr),
            onTap: () async {
              final results = await _imagePicker.pickMultiImage(limit: 11);
              if (results.isNotEmpty) {
                // Without this, the hero/gallery image is uploaded (and
                // previewed via `Image.file`, which never reads EXIF) with
                // whatever raw orientation the source file carries — on
                // photos where that's a rotation/mirror flag rather than
                // pixels already right-side-up, the image comes out
                // rotated/flipped both in the picker preview and later,
                // permanently, once it's stored server-side. compressFile's
                // `autoCorrectionAngle` (on by default) bakes the correct
                // orientation into the pixels themselves before either
                // happens — the same treatment the single-image gallery
                // picker below already gets via `pickImageWithDialog`.
                final compressed = await Future.wait(
                  results.map(
                    (xfile) async => File((await compressFile(xfile)).path),
                  ),
                );
                picked = PickedListingMedia(
                  type: PickedListingMediaType.images,
                  files: compressed,
                );
              }
              if (context.mounted) {
                context.pop();
              }
            },
          ),
        ],
      ),
    );

    return picked;
  }

  /// Common method to pick image
  Future<XFile?> _pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality ?? 100,
      );

      return image;
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }

  /// Pick image from gallery only
  Future<File?> _pickImageFromGallery({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    try {
      final file = await _pickImage(
        source: ImageSource.gallery,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
      );

      if (file != null) {
        return File(file.path);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// Pick image from camera only
  Future<File?> _pickImageFromCamera({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    try {
      final file = await _pickImage(
        source: ImageSource.camera,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
      );

      if (file != null) {
        return File(file.path);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// Gallery/Camera/Files chooser shared by every upload entry point in the
  /// app — native screens and the webview's `<input type="file">` bridge
  /// alike — so the source choice looks and behaves the same everywhere
  /// instead of each area building its own picker UI.
  ///
  /// Gallery/Camera images are compressed, same as [pickImageWithDialog] and
  /// friends. Files are returned as-is. [allowMultiple] only affects Gallery
  /// and Files; Camera always captures a single photo. [acceptedExtensions]
  /// restricts the Files option (e.g. `['pdf', 'doc']`); null allows any
  /// file type. Returns an empty list if the user picks nothing or cancels.
  Future<List<String>> pickMediaWithDialog(
    BuildContext context, {
    bool allowMultiple = false,
    List<String>? acceptedExtensions,
  }) async {
    List<String> selectedPaths = [];

    await CommonSheet.showWithChild<void>(
      context,
      title: 'select_upload_source'.tr,
      cancelButtonText: 'cancel'.tr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              Icons.photo_library,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text('gallery'.tr),
            onTap: () async {
              if (allowMultiple) {
                final results = await _imagePicker.pickMultiImage();
                selectedPaths = await Future.wait(
                  results.map((f) async => (await compressFile(f)).path),
                );
              } else {
                final result = await _imagePicker.pickImage(
                  source: ImageSource.gallery,
                );
                if (result != null) {
                  selectedPaths = [(await compressFile(result)).path];
                }
              }
              if (context.mounted) context.pop();
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              Icons.camera_alt,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text('camera'.tr),
            onTap: () async {
              final result = await _imagePicker.pickImage(
                source: ImageSource.camera,
              );
              if (result != null) {
                selectedPaths = [(await compressFile(result)).path];
              }
              if (context.mounted) context.pop();
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              Icons.folder,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text('files'.tr),
            onTap: () async {
              final result = await FilePicker.platform.pickFiles(
                type:
                    acceptedExtensions == null ? FileType.any : FileType.custom,
                allowedExtensions: acceptedExtensions,
                allowMultiple: allowMultiple,
              );
              if (result != null) {
                selectedPaths = result.paths.whereType<String>().toList();
              }
              if (context.mounted) context.pop();
            },
          ),
        ],
      ),
    );

    return selectedPaths;
  }

  /// Get file from XFile
  File? getFileFromXFile(XFile? xFile) {
    if (xFile == null) return null;
    return File(xFile.path);
  }

  /// Get file path from XFile
  String? getFilePathFromXFile(XFile? xFile) {
    return xFile?.path;
  }
}
