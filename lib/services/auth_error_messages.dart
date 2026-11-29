/// Turns a Firebase Authentication error code into a message for the user.
String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'Enter a valid email address';
    case 'wrong-password':
    case 'user-not-found':
    case 'invalid-credential':
      return 'Email or password is incorrect';
    case 'email-already-in-use':
      return 'An account with this email already exists';
    case 'weak-password':
      return 'This password is too weak. Use at least 6 characters';
    case 'user-disabled':
      return 'This account has been disabled';
    case 'too-many-requests':
      return 'Too many attempts. Try again in a few minutes';
    case 'network-request-failed':
      return 'No internet connection. Check your network and try again';
    default:
      return 'Something went wrong. Please try again';
  }
}
