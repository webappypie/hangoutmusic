import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../persistence/prefs_store.dart';
import '../services/wapcentral_client.dart';
import '../state/hangout_providers.dart';
import 'notification_models.dart';

@immutable
class NotificationCenterState {
  const NotificationCenterState({
    this.items = const [],
    this.syncing = false,
    this.lastSyncFailed = false,
    this.lastSynced,
  });

  /// Newest first.
  final List<HangoutNotification> items;
  final bool syncing;
  final bool lastSyncFailed;
  final DateTime? lastSynced;

  int get unreadCount => items.where((n) => !n.isRead).length;

  NotificationCenterState copyWith({
    List<HangoutNotification>? items,
    bool? syncing,
    bool? lastSyncFailed,
    DateTime? lastSynced,
  }) => NotificationCenterState(
    items: items ?? this.items,
    syncing: syncing ?? this.syncing,
    lastSyncFailed: lastSyncFailed ?? this.lastSyncFailed,
    lastSynced: lastSynced ?? this.lastSynced,
  );
}

/// Stable random per-install id used only for WAPCentral notification
/// delivery and read state. Not derived from any hardware identifier.
String wapDeviceId(PrefsStore store) {
  const key = 'wap.deviceId';
  final existing = store.getString(key);
  if (existing != null && existing.isNotEmpty) return existing;
  final r = Random.secure();
  final id =
      'hg_${List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  store.setString(key, id);
  return id;
}

/// The in-app Notification Center: an on-device inbox fed by WAPCentral (feed
/// sync and FCM pushes). Read and delete happen locally first; read state is
/// mirrored to WAPCentral best-effort. Works fully offline with what it has.
class NotificationCenterNotifier extends Notifier<NotificationCenterState> {
  static const _itemsKey = 'notifications.v1';
  static const _deletedKey = 'notifications.deleted.v1';
  static const _maxItems = 100;

  PrefsStore get _store => ref.read(prefsStoreProvider);
  WapCentralClient get _client => ref.read(wapCentralClientProvider);
  String get _deviceId => wapDeviceId(_store);
  Future<void>? _inFlight;

  @override
  NotificationCenterState build() {
    final raw = _store.getJson(_itemsKey);
    final items = raw is List
        ? raw.map(HangoutNotification.fromJson).nonNulls.toList()
        : <HangoutNotification>[];
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return NotificationCenterState(items: items);
  }

  Set<String> get _deleted {
    final raw = _store.getJson(_deletedKey);
    return raw is List ? raw.whereType<String>().toSet() : <String>{};
  }

  void _save(List<HangoutNotification> items) {
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final capped = items.take(_maxItems).toList();
    state = state.copyWith(items: capped);
    _store.setJson(_itemsKey, capped.map((n) => n.toJson()).toList());
  }

  /// Pulls the WAPCentral feed. Concurrent calls share one request.
  Future<void> sync() => _inFlight ??= _sync().whenComplete(() {
    _inFlight = null;
  });

  Future<void> _sync() async {
    if (!_client.isConfigured) return;
    state = state.copyWith(syncing: true);
    final remote = await _client.fetchNotifications(_deviceId);
    if (!ref.mounted) return;
    if (remote == null) {
      state = state.copyWith(syncing: false, lastSyncFailed: true);
      return;
    }
    final deleted = _deleted;
    final local = {for (final n in state.items) n.id: n};
    for (final json in remote) {
      final incoming = HangoutNotification.fromWap(json);
      if (incoming == null || deleted.contains(incoming.id)) continue;
      final existing = local[incoming.id];
      if (existing == null) {
        local[incoming.id] = incoming;
      } else {
        // Read here but not yet on the server: tell WAPCentral again.
        if (existing.isRead && !incoming.isRead) {
          unawaited(_client.markNotificationRead(incoming.remoteId, _deviceId));
        }
        local[incoming.id] = incoming.copyWith(
          isRead: existing.isRead || incoming.isRead,
        );
      }
    }
    _save(local.values.toList());
    state = state.copyWith(
      syncing: false,
      lastSyncFailed: false,
      lastSynced: DateTime.now(),
    );
  }

  /// Adds a pushed notification right away (the feed sync confirms it later).
  void addFromPush(Map<String, dynamic> data, {String? title, String? body}) {
    final n = HangoutNotification.fromWap({
      ...data,
      if (title != null && data['title'] == null) 'title': title,
      if (body != null && data['message'] == null && data['body'] == null)
        'message': body,
    });
    if (n == null || _deleted.contains(n.id)) return;
    if (state.items.any((e) => e.id == n.id)) return;
    _save([n, ...state.items]);
  }

  HangoutNotification? byId(String id) =>
      state.items.where((n) => n.id == id).firstOrNull;

  void markRead(String id) {
    final n = byId(id);
    if (n == null || n.isRead) return;
    _save([
      for (final e in state.items) e.id == id ? e.copyWith(isRead: true) : e,
    ]);
    if (id.startsWith('wap_')) {
      unawaited(_client.markNotificationRead(n.remoteId, _deviceId));
    }
  }

  void markAllRead() {
    if (state.unreadCount == 0) return;
    _save([for (final e in state.items) e.copyWith(isRead: true)]);
    unawaited(_client.markAllNotificationsRead(_deviceId));
  }

  void delete(String id) {
    _store.setJson(_deletedKey, {..._deleted, id}.toList());
    _save(state.items.where((n) => n.id != id).toList());
  }

  /// Restores a notification removed by [delete] (snackbar "Undo").
  void restore(HangoutNotification n) {
    _store.setJson(_deletedKey, (_deleted..remove(n.id)).toList());
    _save([...state.items.where((e) => e.id != n.id), n]);
  }

  void clearAll() {
    _store.setJson(
      _deletedKey,
      {..._deleted, ...state.items.map((n) => n.id)}.toList(),
    );
    _save([]);
  }
}

final notificationCenterProvider =
    NotifierProvider<NotificationCenterNotifier, NotificationCenterState>(
      NotificationCenterNotifier.new,
    );

class NotificationFilterNotifier extends Notifier<NotificationFilter> {
  @override
  NotificationFilter build() => NotificationFilter.all;
  void set(NotificationFilter f) => state = f;
}

final notificationFilterProvider =
    NotifierProvider<NotificationFilterNotifier, NotificationFilter>(
      NotificationFilterNotifier.new,
    );

final unreadNotificationCountProvider = Provider<int>(
  (ref) => ref.watch(notificationCenterProvider.select((s) => s.unreadCount)),
);
