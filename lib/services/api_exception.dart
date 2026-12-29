import 'dart:io';

import 'package:dio/dio.dart';

enum ApiErrorKind {
  /// No connection, a timeout, or the server is down. Cached data may stand in.
  unreachable,

  /// The token is missing, expired or revoked.
  unauthorized,
  notFound,
  rateLimited,

  /// The server understood and refused.
  rejected,

  /// The reply was not Lemmy JSON.
  malformed,
}

/// The only exception type the services throw. [message] is written for the
/// reader; [code] is Lemmy's own error string.
class ApiException implements Exception {
  const ApiException(this.kind, this.message, {this.code});

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response == null) {
      return ApiException(ApiErrorKind.unreachable, switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => 'The server took too long to reply.',
        DioExceptionType.badCertificate =>
          "The server's security certificate is not valid.",
        _ when e.error is SocketException =>
          'Could not reach the server. Check your connection.',
        _ => 'Could not reach the server.',
      });
    }

    final status = response.statusCode ?? 0;
    final data = response.data;
    final code = data is Map ? data['error']?.toString() : null;

    if (status == 429 || (code?.startsWith('rate_limit') ?? false)) {
      return ApiException(
        ApiErrorKind.rateLimited,
        'Too many requests. Wait a moment, then try again.',
        code: code,
      );
    }
    // Lemmy reuses "incorrect_login" for a bad token. If we sent one, this is an
    // expired session and not a mistyped password.
    final sentToken = e.requestOptions.headers.containsKey('Authorization');
    if (code == 'incorrect_login' && sentToken) {
      return ApiException(
        ApiErrorKind.unauthorized,
        _messages['not_logged_in']!,
        code: code,
      );
    }
    final known = _messages[code];
    if (known != null) {
      final kind = switch (code) {
        'not_logged_in' || 'not_authenticated' => ApiErrorKind.unauthorized,
        _ when code!.startsWith('couldnt_find') => ApiErrorKind.notFound,
        _ => ApiErrorKind.rejected,
      };
      return ApiException(kind, known, code: code);
    }
    if (status == 401) {
      return ApiException(
        ApiErrorKind.unauthorized,
        _messages['not_logged_in']!,
        code: code,
      );
    }
    if (status == 404) {
      return ApiException(ApiErrorKind.notFound, 'Not found.', code: code);
    }
    if (status == 413) {
      return const ApiException(
        ApiErrorKind.rejected,
        'That file is too large for this server.',
      );
    }
    if (status >= 500) {
      return ApiException(
        ApiErrorKind.unreachable,
        'The server is having trouble ($status).',
        code: code,
      );
    }
    return ApiException(
      ApiErrorKind.rejected,
      code == null
          ? 'The server refused the request ($status).'
          : 'The server refused: ${code.replaceAll('_', ' ')}.',
      code: code,
    );
  }

  static const malformed = ApiException(
    ApiErrorKind.malformed,
    'The reply did not come from a compatible Lemmy server.',
  );

  final ApiErrorKind kind;
  final String message;
  final String? code;

  static const _messages = {
    'not_logged_in': 'Your session has ended. Sign in again.',
    'not_authenticated': 'Your session has ended. Sign in again.',
    'incorrect_login': 'Wrong username or password.',
    'incorrect_totp_token': 'That two-factor code is not right.',
    'missing_totp_token': 'Enter your two-factor code.',
    'email_not_verified': 'Verify your email address before signing in.',
    'registration_application_is_pending':
        'Your registration is still waiting for approval.',
    'site_ban': 'This account is banned from the instance.',
    'banned_from_community': 'You are banned from this community.',
    'locked': 'This post is locked, so new comments are closed.',
    'only_mods_can_post_in_community':
        'Only moderators can post in this community.',
    'community_is_blocked': 'This community is blocked.',
    'couldnt_find_community': 'No such community on this instance.',
    'couldnt_find_person': 'No such person on this instance.',
    'couldnt_find_post': 'This post does not exist or was removed.',
    'couldnt_find_comment': 'This comment does not exist or was removed.',
    'downvotes_are_disabled': 'Downvotes are switched off on this instance.',
    'invalid_post_title': 'That title is not allowed.',
    'invalid_url': 'That link is not valid.',
    'slurs': 'The server rejected some of the wording.',
    'language_not_allowed': 'That language is not allowed in this community.',
  };

  @override
  String toString() => message;
}
