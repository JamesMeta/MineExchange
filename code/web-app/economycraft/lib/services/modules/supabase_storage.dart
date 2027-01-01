import 'dart:developer' as developer;
import 'dart:math';

import 'package:economycraft/classes/picture_upload_result.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseStorage {
  static final _client = Supabase.instance.client;
  static final _random = Random();
  static final _safeExtension = RegExp(r'^[a-z0-9]+$');

  /// Lets the player pick a picture and uploads it to [bucket].
  Future<PictureUploadResult> uploadFile(String bucket) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        developer.log('No file selected');
        return const PictureUploadResult.cancelled();
      }

      final file = result.files.single;
      final fileBytes = file.bytes;
      if (fileBytes == null) {
        developer.log('The selected file could not be read');
        return const PictureUploadResult.failed();
      }

      final path = 'public/${_uniqueFileName(file.name)}';
      await _client.storage
          .from(bucket)
          .uploadBinary(
            path,
            fileBytes,
            fileOptions: const FileOptions(upsert: true),
          );

      final url = _client.storage.from(bucket).getPublicUrl(path);
      developer.log('Image uploaded: $url');
      return PictureUploadResult.uploaded(url);
    } catch (e) {
      developer.log('Error picking or uploading file: $e');
      return const PictureUploadResult.failed();
    }
  }

  /// A new name for an uploaded file. Only the extension of [originalName] is
  /// kept, as Supabase may refuse characters such as `#` or accents. The
  /// storage client reads the image type from the extension.
  String _uniqueFileName(String originalName) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final baseName = '${timestamp}_${_random.nextInt(1000000000)}';

    final dotIndex = originalName.lastIndexOf('.');
    if (dotIndex == -1) return baseName;

    final extension = originalName.substring(dotIndex + 1).toLowerCase();
    return _safeExtension.hasMatch(extension)
        ? '$baseName.$extension'
        : baseName;
  }

  /// Uploads a colony picture without saving it to a colony. Returns its URL,
  /// or '' if nothing was uploaded.
  Future<String> addCompanyAvatar() async {
    final upload = await uploadFile('company-avatars');
    return upload.url ?? '';
  }

  /// Uploads a new picture for the colony and saves it.
  Future<PictureUploadResult> updateCompanyAvatar(int companyId) async {
    final upload = await uploadFile('company-avatars');
    final url = upload.url;
    if (url == null) return upload;

    try {
      await _client
          .from('companies')
          .update({'avatar_url': url})
          .eq('id', companyId);

      developer.log('Company avatar updated: $url');
      return upload;
    } catch (e) {
      developer.log('Error updating company avatar: $e');
      return const PictureUploadResult.failed();
    }
  }

  /// Uploads a product picture. Returns its URL, or '' if nothing was uploaded.
  Future<String> addProductAvatar() async {
    final upload = await uploadFile('product-images');
    return upload.url ?? '';
  }

  /// Uploads a new profile picture for the signed-in player and saves it. The
  /// current picture is kept if nothing was uploaded.
  Future<PictureUploadResult> updateUserProfilePicture() async {
    final user = _client.auth.currentUser;
    if (user == null) return const PictureUploadResult.failed();

    final upload = await uploadFile('avatars');
    final url = upload.url;
    if (url == null) return upload;

    try {
      await _client
          .from('users')
          .update({'avatar_url': url})
          .eq('user_id', user.id);

      return upload;
    } catch (e) {
      developer.log('Error updating user profile picture: $e');
      return const PictureUploadResult.failed();
    }
  }
}
