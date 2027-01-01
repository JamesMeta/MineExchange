/// How an attempt to upload a picture ended.
enum PictureUploadStatus {
  uploaded,

  /// The player closed the file window without choosing a picture.
  cancelled,

  /// The picture could not be read, uploaded or saved.
  failed,
}

/// The outcome of a picture upload, with the picture's [url] if it worked.
class PictureUploadResult {
  final PictureUploadStatus status;

  /// The public URL of the picture; null unless it was uploaded.
  final String? url;

  const PictureUploadResult.uploaded(String this.url)
    : status = PictureUploadStatus.uploaded;

  const PictureUploadResult.cancelled()
    : status = PictureUploadStatus.cancelled,
      url = null;

  const PictureUploadResult.failed()
    : status = PictureUploadStatus.failed,
      url = null;
}
