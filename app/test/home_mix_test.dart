import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/context/listening_modes.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';
import 'package:hangout_music/features/home/home_stage.dart';

Track _t(
  String id,
  String title, {
  String folder = 'Music',
  String artist = 'A',
  String genre = '',
  int seconds = 200,
}) => Track(
  id: id,
  title: title,
  artist: artist,
  album: 'B',
  folder: folder,
  genre: genre,
  duration: Duration(seconds: seconds),
  artworkSeed: id,
);

void main() {
  final now = DateTime(2026, 12, 16, 1, 30);

  test('voice notes and recordings never join a mix', () {
    final library = LibraryState(
      tracks: [
        _t('1', 'PTT-20240510-WA0030', seconds: 90),
        _t('2', 'AUD-20251030-WA0000', seconds: 120),
        _t('3', 'Meeting', folder: 'Recordings', seconds: 300),
        _t('4', 'Hello', folder: 'WhatsApp Audio', seconds: 300),
        _t('5', 'Short clip', seconds: 20),
        _t('6', 'Night Pulse'),
        _t('7', 'City Lights'),
      ],
      favoriteIds: const {},
      playlists: const [],
    );
    final mix = modeMix(library, ListeningMode.sleep, now);
    expect(mix.map((t) => t.id).toSet(), {'6', '7'});
  });

  test('keyword matches win over the whole library', () {
    final library = LibraryState(
      tracks: [
        _t('1', 'Loud song', genre: 'Rock'),
        _t('2', 'Soft piano', genre: 'Ambient'),
      ],
      favoriteIds: const {},
      playlists: const [],
    );
    final mix = modeMix(library, ListeningMode.focus, now);
    expect(mix.map((t) => t.id), ['2']);
  });

  test('the same day and mode give the same order; shuffle changes it', () {
    final library = LibraryState(
      tracks: [for (var i = 0; i < 20; i++) _t('$i', 'Song $i')],
      favoriteIds: const {},
      playlists: const [],
    );
    final a = modeMix(library, ListeningMode.sleep, now).map((t) => t.id);
    final b = modeMix(library, ListeningMode.sleep, now).map((t) => t.id);
    final c = modeMix(
      library,
      ListeningMode.sleep,
      now,
      shuffle: 1,
    ).map((t) => t.id);
    expect(a.toList(), b.toList());
    expect(a.toList(), isNot(c.toList()));
  });

  test('tagged songs lead; untagged files only when nothing else', () {
    final library = LibraryState(
      tracks: [
        _t('1', 'NZvNMSelectedAudio', artist: 'Unknown Artist'),
        _t('2', 'Real song', artist: 'Some Band'),
      ],
      favoriteIds: const {},
      playlists: const [],
    );
    expect(modeMix(library, ListeningMode.sleep, now).map((t) => t.id), ['2']);
  });
}
