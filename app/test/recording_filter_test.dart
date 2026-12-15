import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_music/core/library/recording_filter.dart';
import 'package:hangout_music/core/models/music_models.dart';
import 'package:hangout_music/core/persistence/prefs_store.dart';
import 'package:hangout_music/core/state/hangout_providers.dart';

Track _t(String id, String title, String folder) => Track(
  id: id,
  title: title,
  artist: 'A',
  album: 'B',
  folder: folder,
  genre: '',
  duration: const Duration(minutes: 3),
  artworkSeed: id,
);

void main() {
  group('isPersonalRecording', () {
    final hidden = {
      'WhatsApp voice note': _t(
        '1',
        'PTT-20240510-WA0030',
        '/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Voice Notes/202419',
      ),
      'WhatsApp audio': _t(
        '2',
        'AUD-20251030-WA0000',
        '/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Audio',
      ),
      'WhatsApp Business': _t(
        '3',
        'Hello',
        '/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/WhatsApp Business Audio',
      ),
      'Xiaomi call recording': _t('4', 'Mom', '/MIUI/sound_recorder/call_rec'),
      'Xiaomi voice recorder': _t('5', 'Notes', '/MIUI/sound_recorder'),
      'Samsung call': _t('6', 'Office', '/Recordings/Call'),
      'Samsung voice': _t('7', 'Idea', '/Recordings/Voice Recorder'),
      'Call folder': _t('8', 'x', '/Call'),
      'Telegram': _t('9', 'y', '/Telegram/Telegram Audio'),
      'Ringtones': _t('10', 'Beep', '/Ringtones'),
      'Recorder file name in Music': _t('11', 'Voice 001', '/Music'),
    };
    hidden.forEach((name, track) {
      test('hides $name', () => expect(isPersonalRecording(track), isTrue));
    });

    final kept = {
      'plain music': _t('20', 'City Lights', '/Music'),
      'downloads': _t('21', 'Song', '/Download'),
      'Callum album folder': _t('22', 'Track 1', '/Music/Callum Scott'),
      'voice in a song title': _t('23', 'Voice of the Night', '/Music'),
      'Hangout Studio exports': _t(
        '24',
        'Night Pulse (trim)',
        '/Music/Hangout Studio',
      ),
    };
    kept.forEach((name, track) {
      test('keeps $name', () => expect(isPersonalRecording(track), isFalse));
    });
  });

  test('the setting hides and shows recordings without a rescan', () {
    final c = ProviderContainer(
      overrides: [prefsStoreProvider.overrideWithValue(PrefsStore.memory())],
    );
    addTearDown(c.dispose);
    expect(c.read(appSettingsProvider).hideRecordings, isTrue);

    c.read(libraryProvider.notifier).setTracks([
      _t('1', 'City Lights', '/Music'),
      _t('2', 'PTT-20240510-WA0030', '/WhatsApp Voice Notes/202419'),
    ]);
    expect(c.read(libraryProvider).tracks.map((t) => t.id), ['1']);

    c.read(appSettingsProvider.notifier).setHideRecordings(false);
    expect(c.read(libraryProvider).tracks.map((t) => t.id), ['1', '2']);

    c.read(appSettingsProvider.notifier).setHideRecordings(true);
    expect(c.read(libraryProvider).tracks.map((t) => t.id), ['1']);
  });
}
