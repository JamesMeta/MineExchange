/// How an attempt to rename a colony ended.
enum ColonyRenameResult {
  renamed,
  nameTaken,

  /// The name could not be checked or saved.
  failed,
}
