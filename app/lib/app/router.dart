import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design_system/components/hangout_mini_player.dart';
import '../design_system/tokens.dart';
import '../features/audio_studio/audio_studio_screen.dart';
import '../features/home/home_screen.dart';
import '../features/library/library_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/player/lyrics_screen.dart';
import '../features/player/now_playing_screen.dart';
import '../features/player/queue_screen.dart';
import '../features/playlists/playlist_detail_screen.dart';
import '../features/playlists/playlists_screen.dart';
import '../features/radio/radio_screen.dart';
import '../core/state/hangout_providers.dart';
import '../features/settings/premium_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/notifications/notification_detail_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/studio/studio_screen.dart';

/// Extra navigator observers (Google Analytics screen views in production).
final routerObserversProvider = Provider<List<NavigatorObserver>>(
  (ref) => const [],
);

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    observers: ref.read(routerObserversProvider),
    redirect: (context, state) {
      final done = ref.read(appSettingsProvider).onboardingComplete;
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!done && !atOnboarding) return '/onboarding';
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: '/now-playing',
        builder: (_, _) => const NowPlayingScreen(),
      ),
      GoRoute(path: '/queue', builder: (_, _) => const QueueScreen()),
      GoRoute(path: '/lyrics', builder: (_, _) => const LyricsScreen()),
      GoRoute(
        path: '/audio-studio',
        builder: (_, _) => const AudioStudioScreen(),
      ),
      GoRoute(path: '/premium', builder: (_, _) => const PremiumScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) => NotificationDetailScreen(
              notificationId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/playlists/:id',
        builder: (_, state) =>
            PlaylistDetailScreen(playlistId: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _HangoutShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/radio',
                builder: (_, state) => RadioScreen(
                  initialLanguage: state.uri.queryParameters['language'],
                  initialCountry: state.uri.queryParameters['country'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (_, _) => const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/playlists',
                builder: (_, _) => const PlaylistsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/studio', builder: (_, _) => const StudioScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});

class _HangoutShell extends StatelessWidget {
  const _HangoutShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: Column(
        children: [
          Expanded(child: navigationShell),
          const HangoutMiniPlayer(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: c.navBarBg,
        indicatorColor: c.accentSoft,
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (idx) => navigationShell.goBranch(
          idx,
          initialLocation: idx == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.radio_outlined),
            selectedIcon: Icon(Icons.radio_rounded),
            label: 'Radio',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_music_outlined),
            selectedIcon: Icon(Icons.library_music_rounded),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.playlist_play_outlined),
            selectedIcon: Icon(Icons.playlist_play_rounded),
            label: 'Playlists',
          ),
          NavigationDestination(
            icon: Icon(Icons.graphic_eq_rounded),
            selectedIcon: Icon(Icons.graphic_eq_rounded),
            label: 'Studio',
          ),
        ],
      ),
    );
  }
}
