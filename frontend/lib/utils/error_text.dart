/// A server or network error in words anyone can follow.
String cleanErrorText(String msg) {
  String cleanMsg = msg.replaceAll('Exception: ', '').trim();

  if (cleanMsg.contains('Cast to ObjectId failed') || cleanMsg.contains('CastError')) {
    return "That’s no longer there.";
  }
  if (cleanMsg.contains('E11000 duplicate key error')) {
    return "That already exists.";
  }
  if (cleanMsg.contains('jwt expired') || cleanMsg.contains('jwt malformed')) {
    return "You’ve been signed out. Log in again.";
  }
  if (cleanMsg.contains('SocketException') ||
      cleanMsg.contains('Connection refused') ||
      cleanMsg.contains('Failed host lookup')) {
    return "No internet. Check your connection and try again.";
  }
  if (cleanMsg.contains('TimeoutException')) {
    return "That took too long. Try again.";
  }
  if (cleanMsg.contains('Unexpected character') || cleanMsg.contains('FormatException')) {
    return "Something went wrong on our side. Try again in a moment.";
  }
  if (cleanMsg.contains('validation failed')) {
    return "Something doesn’t look right. Check what you typed.";
  }

  if (cleanMsg.contains(RegExp(r'\b[a-fA-F0-9]{24}\b')) || cleanMsg.contains(RegExp(r'0{6,}'))) {
    return "Something went wrong with this one. Try again.";
  }

  if (cleanMsg.length > 100) {
    return "Something went wrong. Try again.";
  }
  return cleanMsg;
}
