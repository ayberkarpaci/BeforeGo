/// How long a save waits for Firestore's server before moving on.
const offlineWriteWait = Duration(seconds: 3);

/// Waits for a Firestore [write], but not forever.
///
/// Without a connection Firestore keeps the change on the device, shows it in
/// the app right away and sends it when the connection is back. The write's
/// Future only completes after the server answers, so a screen that awaits it
/// would stay on "Saving..." while offline. After [offlineWriteWait] the write
/// is treated as saved on the device. Errors that arrive before that, such as
/// permission denied, are still thrown.
Future<void> offlineWrite(Future<void> write) {
  return write.timeout(offlineWriteWait, onTimeout: () {});
}
