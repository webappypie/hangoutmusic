import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/app/hangout_app.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';

void main() {
  Future<void> captureScreen(
    WidgetTester tester, {
    required String name,
    required Size size,
    ThemeMode themeMode = ThemeMode.dark,
    Future<void> Function()? navigate,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appSettingsProvider.notifier).setThemeMode(themeMode);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HangoutApp(),
      ),
    );
    await tester.pumpAndSettle();

    if (navigate != null) {
      await navigate();
      await tester.pumpAndSettle();
    }

    await expectLater(
      find.byType(HangoutApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('Home Dark Medium (412x915)', (tester) async {
    await captureScreen(
      tester,
      name: 'home_dark_medium',
      size: const Size(412, 915),
    );
  });

  testWidgets('Home Light Small (360x740)', (tester) async {
    await captureScreen(
      tester,
      name: 'home_light_small',
      size: const Size(360, 740),
      themeMode: ThemeMode.light,
    );
  });

  testWidgets('Now Playing Dark Large (480x1040)', (tester) async {
    await captureScreen(
      tester,
      name: 'now_playing_dark_large',
      size: const Size(480, 1040),
      navigate: () async {
        await tester.tap(find.text('Midnight Drive').last);
      },
    );
  });

  testWidgets('Audio Studio Dark Medium (412x915)', (tester) async {
    await captureScreen(
      tester,
      name: 'audio_studio_dark_medium',
      size: const Size(412, 915),
      navigate: () async {
        await tester.tap(find.byTooltip('Audio Studio'));
      },
    );
  });

  testWidgets('Library Light Medium (412x915)', (tester) async {
    await captureScreen(
      tester,
      name: 'library_light_medium',
      size: const Size(412, 915),
      themeMode: ThemeMode.light,
      navigate: () async {
        await tester.tap(find.text('Library'));
      },
    );
  });
}
