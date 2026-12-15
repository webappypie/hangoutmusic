import '../models/music_models.dart';

/// Voice notes, call and voice recordings, chat-app audio and system sounds
/// that Android's media index often marks as music. Hidden from the app by
/// default ("Hide voice notes and recordings" in Settings); never deleted.
///
/// Folder is the MediaStore RELATIVE_PATH, e.g.
/// `Android/media/com.whatsapp.w4b/WhatsApp Business/Media/WhatsApp Business Voice Notes/202419`
/// or `MIUI/sound_recorder/call_rec`.
bool isPersonalRecording(Track t) {
  if (_recordingName.hasMatch(t.title)) return true;
  final path = t.folder.toLowerCase();
  if (_pathWords.any(path.contains)) return true;
  return path.split('/').any(_segment.hasMatch);
}

/// WhatsApp (and Business) audio and voice notes, generic recorder names:
/// PTT-20240510-WA0030, AUD-20251030-WA0000, REC_0012, Voice 001, Call_2024…
final _recordingName = RegExp(
  r'^(PTT|AUD|VN|REC|Call|Voice|Recording)[-_ ]?\d',
  caseSensitive: false,
);

/// Anywhere in the path.
const _pathWords = [
  'whatsapp', // WhatsApp and WhatsApp Business
  'com.whatsapp',
  'telegram',
  'recorder', // Sound recorder, Voice Recorder, sound_recorder
  'recording', // Recordings, Call recordings
  'voice note',
  'voicenote',
];

/// A whole folder name: call, calls, call_rec, voice, ringtones, …
final _segment = RegExp(
  r'^(call|calls|call_rec|callrec|callrecord|voice|voices|ringtones|notifications|alarms)$',
  caseSensitive: false,
);
