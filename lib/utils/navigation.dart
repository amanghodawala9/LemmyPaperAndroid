import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/post.dart';
import '../screens/community_screen.dart';
import '../screens/login_screen.dart';
import '../screens/post_detail_screen.dart';
import '../screens/profile_screen.dart';

Future<T?> pushScreen<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));

void openPost(BuildContext context, int id, {PostView? preview}) =>
    pushScreen<void>(context, PostDetailScreen(postId: id, preview: preview));

void openCommunity(BuildContext context, String handle) =>
    pushScreen<void>(context, CommunityScreen(handle: handle));

void openProfile(BuildContext context, String handle) =>
    pushScreen<void>(context, ProfileScreen(handle: handle));

void openLogin(BuildContext context, {String? instance, String? username}) =>
    pushScreen<void>(
      context,
      LoginScreen(instance: instance, username: username),
    );

void showNote(BuildContext context, String message, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), action: action, persist: false),
    );
}

/// In-app destination for Lemmy's community and user links, or null.
/// Handles /c/name, /u/name@host, absolute URLs of either, and !name@host.
({bool community, String handle})? parseLemmyLink(String href) {
  final mention = RegExp(r'^!([\w.]+)@([\w.-]+\.\w+)$').firstMatch(href);
  if (mention != null) {
    return (community: true, handle: '${mention[1]}@${mention[2]}');
  }
  final uri = Uri.tryParse(href);
  if (uri == null || uri.pathSegments.length != 2) return null;
  final [kind, name] = uri.pathSegments;
  if ((kind != 'c' && kind != 'u') || name.isEmpty) return null;
  final handle = name.contains('@') || uri.host.isEmpty
      ? name
      : '$name@${uri.host}';
  return (community: kind == 'c', handle: handle);
}

/// Opens Lemmy links in the app and web links in the browser. Post text comes
/// from strangers, so no scheme other than http(s) is ever launched.
Future<void> openLink(BuildContext context, String? href) async {
  if (href == null) return;
  final internal = parseLemmyLink(href);
  if (internal != null) {
    internal.community
        ? openCommunity(context, internal.handle)
        : openProfile(context, internal.handle);
    return;
  }
  final uri = Uri.tryParse(href);
  var opened = false;
  if (uri != null && (uri.isScheme('https') || uri.isScheme('http'))) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // No browser installed; reported below.
    }
  }
  if (!opened && context.mounted) {
    showNote(context, 'Could not open that link.');
  }
}
