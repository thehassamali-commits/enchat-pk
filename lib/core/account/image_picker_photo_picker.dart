import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'account_repository.dart';

/// Opens the phone's photo picker (no permission is needed) and shrinks the
/// chosen picture to 512 pixels, so it uploads fast.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    return file?.readAsBytes();
  }
}
