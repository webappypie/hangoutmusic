import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

const _appChannel = MethodChannel('com.webappypie.hangoutmusic/app');

/// In-app destinations a WAPCentral notification or promotion may open.
const _routes = {
  '/home',
  '/radio',
  '/library',
  '/playlists',
  '/studio',
  '/settings',
  '/premium',
  '/notifications',
  '/audio-studio',
};

String? _routeFor(Uri uri) {
  if (uri.scheme == 'hangout') {
    final path = '/${uri.host}${uri.path}'.replaceAll(RegExp(r'/+'), '/');
    final clean = path.length > 1 && path.endsWith('/')
        ? path.substring(0, path.length - 1)
        : path;
    return _routes.contains(clean) ? clean : null;
  }
  if (uri.scheme.isEmpty && _routes.contains(uri.path)) return uri.path;
  return null;
}

/// Whether [link] can be opened: an https address or a known Hangout route.
bool isOpenableLink(String? link) {
  final uri = Uri.tryParse(link?.trim() ?? '');
  if (uri == null) return false;
  if (uri.scheme == 'https') return uri.host.isNotEmpty;
  return _routeFor(uri) != null;
}

/// Opens https links in the user's browser/handling app and Hangout routes
/// in-app. Returns false when nothing could be opened.
Future<bool> openLink(BuildContext context, String? link) async {
  final uri = Uri.tryParse(link?.trim() ?? '');
  if (uri == null) return false;
  if (uri.scheme == 'https') {
    if (uri.host.isEmpty) return false;
    try {
      return await _appChannel.invokeMethod<bool>('openUrl', {
            'url': uri.toString(),
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
  final route = _routeFor(uri);
  if (route == null || !context.mounted) return false;
  const tabs = {'/home', '/radio', '/library', '/playlists', '/studio'};
  if (tabs.contains(route)) {
    context.go(route);
  } else {
    context.push(route);
  }
  return true;
}
