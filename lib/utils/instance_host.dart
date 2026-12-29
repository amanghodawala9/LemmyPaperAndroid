import '../services/api_exception.dart';

const defaultInstance = 'lemmy.world';

/// Reduces what people type or paste ("https://Lemmy.World/c/x", "lemmy.world/")
/// to a bare host. Throws an [ApiException] if there is no usable host in it.
String parseInstanceHost(String input) {
  final text = input.trim().toLowerCase();
  // An explicit http:// is refused: passwords would travel unencrypted.
  if (text.startsWith('http://')) {
    throw const ApiException(
      ApiErrorKind.rejected,
      'Only secure (https) instances are supported.',
    );
  }
  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  final host = uri?.host ?? '';
  final valid = RegExp(r'^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z0-9-]{2,}$')
      .hasMatch(host);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      !valid) {
    throw const ApiException(
      ApiErrorKind.rejected,
      'Enter an instance address such as lemmy.world.',
    );
  }
  return uri.hasPort && uri.port != 443 ? '$host:${uri.port}' : host;
}
