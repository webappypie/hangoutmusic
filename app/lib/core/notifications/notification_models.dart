import 'package:flutter/material.dart';

/// What a notification is about. WAPCentral sends `category` as one of
/// SYSTEM, IMPORTANT, SECURITY, UPDATE, FEATURE, PROMOTION, MAINTENANCE,
/// CUSTOM; push payloads may also carry a lower-case `type`.
enum NotificationKind {
  news,
  update,
  important,
  offer;

  String get label => switch (this) {
    NotificationKind.news => 'News',
    NotificationKind.update => 'Update',
    NotificationKind.important => 'Important',
    NotificationKind.offer => 'Offer',
  };

  IconData get icon => switch (this) {
    NotificationKind.news => Icons.campaign_rounded,
    NotificationKind.update => Icons.auto_awesome_rounded,
    NotificationKind.important => Icons.priority_high_rounded,
    NotificationKind.offer => Icons.local_offer_rounded,
  };

  static NotificationKind fromWap({String? category, String? type}) {
    final c = category?.toUpperCase();
    final t = type?.toLowerCase();
    if (c == 'PROMOTION' || t == 'promotion') return NotificationKind.offer;
    if (c == 'UPDATE' || c == 'FEATURE' || t == 'update') {
      return NotificationKind.update;
    }
    if (c == 'IMPORTANT' ||
        c == 'SECURITY' ||
        c == 'MAINTENANCE' ||
        t == 'important' ||
        t == 'maintenance') {
      return NotificationKind.important;
    }
    return NotificationKind.news;
  }
}

enum NotificationFilter {
  all('All'),
  unread('Unread'),
  updates('Updates'),
  offers('Offers');

  const NotificationFilter(this.label);
  final String label;

  bool matches(HangoutNotification n) => switch (this) {
    NotificationFilter.all => true,
    NotificationFilter.unread => !n.isRead,
    NotificationFilter.updates => n.kind != NotificationKind.offer,
    NotificationFilter.offers => n.kind == NotificationKind.offer,
  };
}

@immutable
class HangoutNotification {
  const HangoutNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
    this.kind = NotificationKind.news,
    this.imageUrl,
    this.link,
  });

  /// `wap_<WAPCentral id>`; feed and push share it, so nothing is duplicated.
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool isRead;
  final NotificationKind kind;

  /// Only https images are kept.
  final String? imageUrl;

  /// https URL or an in-app route such as `hangout://studio`.
  final String? link;

  /// The WAPCentral notification id (without the local prefix).
  String get remoteId => id.startsWith('wap_') ? id.substring(4) : id;

  HangoutNotification copyWith({bool? isRead}) => HangoutNotification(
    id: id,
    title: title,
    body: body,
    timestamp: timestamp,
    isRead: isRead ?? this.isRead,
    kind: kind,
    imageUrl: imageUrl,
    link: link,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'timestamp': timestamp.toIso8601String(),
    'isRead': isRead,
    'kind': kind.name,
    'imageUrl': imageUrl,
    'link': link,
  };

  static HangoutNotification? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final ts = DateTime.tryParse('${raw['timestamp']}');
    if (id is! String || id.isEmpty || ts == null) return null;
    return HangoutNotification(
      id: id,
      title: raw['title'] as String? ?? '',
      body: raw['body'] as String? ?? '',
      timestamp: ts,
      isRead: raw['isRead'] == true,
      kind: NotificationKind.values.firstWhere(
        (k) => k.name == raw['kind'],
        orElse: () => NotificationKind.news,
      ),
      imageUrl: httpsOrNull(raw['imageUrl'] as String?),
      link: _nonEmpty(raw['link'] as String?),
    );
  }

  /// Maps a WAPCentral feed item or FCM data payload.
  static HangoutNotification? fromWap(Map<String, dynamic> json) {
    final remoteId = '${json['id'] ?? json['notificationId'] ?? ''}'.trim();
    if (remoteId.isEmpty) return null;
    final title = '${json['title'] ?? ''}'.trim();
    final body = '${json['message'] ?? json['body'] ?? ''}'.trim();
    if (title.isEmpty && body.isEmpty) return null;
    return HangoutNotification(
      id: 'wap_$remoteId',
      title: title,
      body: body,
      timestamp:
          DateTime.tryParse('${json['createdAt'] ?? ''}')?.toLocal() ??
          DateTime.now(),
      isRead: json['read'] == true || json['isRead'] == true,
      kind: NotificationKind.fromWap(
        category: json['category'] as String?,
        type: json['type'] as String?,
      ),
      imageUrl: httpsOrNull(
        (json['imageUrl'] ?? json['image'] ?? json['richImage']) as String?,
      ),
      link: _nonEmpty(
        (json['deepLink'] ?? json['link'] ?? json['url']) as String?,
      ),
    );
  }

  static String? _nonEmpty(String? v) =>
      v == null || v.trim().isEmpty ? null : v.trim();

  static String? httpsOrNull(String? url) {
    final uri = Uri.tryParse(url?.trim() ?? '');
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri.toString()
        : null;
  }
}

/// "Just now", "5m ago", "Yesterday", "3 Dec".
String relativeTime(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final d = n.difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inHours < 1) return '${d.inMinutes}m ago';
  if (d.inDays < 1 && n.day == t.day) return '${d.inHours}h ago';
  final yesterday = DateTime(n.year, n.month, n.day - 1);
  if (t.year == yesterday.year &&
      t.month == yesterday.month &&
      t.day == yesterday.day) {
    return 'Yesterday';
  }
  if (d.inDays < 7) return '${d.inDays}d ago';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final base = '${t.day} ${months[t.month - 1]}';
  return t.year == n.year ? base : '$base ${t.year}';
}
