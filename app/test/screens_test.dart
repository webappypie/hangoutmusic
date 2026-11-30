import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/app/hangout_app.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';

void main() {
  testWidgets('navigates all 5 tabs and opens Now Playing without overflow',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HangoutApp()));
    await tester.pumpAndSettle();

    expect(find.text('HANGOUT'), findsOneWidget);
    expect(find.text('Daily Mix'), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Your personal music collection'), findsOneWidget);

    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();
    expect(find.text('ARTIST SPOTLIGHT'), findsOneWidget);

    await tester.tap(find.text('Playlists'));
    await tester.pumpAndSettle();
    expect(find.text('Create Playlist'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Local Profile'), findsOneWidget);

    // Open Now Playing from mini-player
    await tester.tap(find.text('Midnight Drive').last);
    await tester.pumpAndSettle();
    expect(find.text('Now Playing'), findsOneWidget);
    expect(find.text('Lyrics'), findsOneWidget);
    expect(find.text('Queue'), findsOneWidget);
  });

  testWidgets('renders Library loading, empty, error, and permission-denied states',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HangoutApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();

    container
        .read(appSettingsProvider.notifier)
        .setLibraryLoadState(LibraryLoadState.loading);
    await tester.pump();
    expect(find.text('Scanning your audio library...'), findsOneWidget);

    container
        .read(appSettingsProvider.notifier)
        .setLibraryLoadState(LibraryLoadState.empty);
    await tester.pump();
    expect(find.text('No audio files found'), findsOneWidget);

    container
        .read(appSettingsProvider.notifier)
        .setLibraryLoadState(LibraryLoadState.error);
    await tester.pump();
    expect(find.text('Could not read MediaStore'), findsOneWidget);

    container
        .read(appSettingsProvider.notifier)
        .setPermissionState(MediaPermissionState.denied);
    await tester.pump();
    expect(find.text('Media permission required'), findsOneWidget);
  });

  testWidgets('supports large accessibility font scaling without errors',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 740),
            textScaler: TextScaler.linear(1.4),
          ),
          child: const HangoutApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
