import 'package:flutter/material.dart';

/// A listening mode the user chooses. Modes are explicit and editable: the app
/// never claims to know how someone feels. A time-of-day *suggestion* is shown
/// with its reason ("Suggested because it's 7:40 am").
enum ListeningMode {
  morning(
    label: 'Morning',
    icon: Icons.wb_twilight_rounded,
    blurb: 'Bright, easy starts',
    radioTags: ['pop', 'acoustic', 'indie', 'soft rock'],
    libraryKeywords: ['pop', 'acoustic', 'indie', 'folk'],
  ),
  focus(
    label: 'Focus',
    icon: Icons.center_focus_strong_rounded,
    blurb: 'Low-distraction sound',
    radioTags: ['lofi', 'ambient', 'classical', 'instrumental', 'chillout'],
    libraryKeywords: ['ambient', 'classical', 'instrumental', 'lofi', 'piano'],
  ),
  workout(
    label: 'Workout',
    icon: Icons.bolt_rounded,
    blurb: 'High energy',
    radioTags: ['dance', 'edm', 'hip hop', 'electronic', 'rock'],
    libraryKeywords: ['dance', 'edm', 'hip hop', 'rap', 'electronic', 'rock'],
  ),
  relax(
    label: 'Relax',
    icon: Icons.spa_rounded,
    blurb: 'Slow down',
    radioTags: ['chillout', 'lounge', 'jazz', 'smooth jazz', 'ambient'],
    libraryKeywords: ['chill', 'lounge', 'jazz', 'soul', 'ambient'],
  ),
  nightDrive(
    label: 'Night Drive',
    icon: Icons.nights_stay_rounded,
    blurb: 'Late-hour cruising',
    radioTags: ['synthwave', 'chillout', 'jazz', 'electronic', 'downtempo'],
    libraryKeywords: ['synth', 'electronic', 'jazz', 'r&b', 'downtempo'],
  ),
  travel(
    label: 'Travel',
    icon: Icons.flight_takeoff_rounded,
    blurb: 'Sounds of where you are',
    radioTags: ['world music', 'folk', 'traditional'],
    libraryKeywords: ['world', 'folk', 'traditional'],
    prefersLocalRadio: true,
  ),
  sleep(
    label: 'Sleep',
    icon: Icons.bedtime_rounded,
    blurb: 'Gentle, with a timer',
    radioTags: ['sleep', 'ambient', 'meditation', 'classical'],
    libraryKeywords: ['ambient', 'sleep', 'classical', 'piano'],
    suggestedSleepMinutes: 30,
  ),
  localRadio(
    label: 'Local Radio',
    icon: Icons.cell_tower_rounded,
    blurb: 'What your area is playing',
    radioTags: [],
    libraryKeywords: [],
    prefersLocalRadio: true,
  ),
  rainyDay(
    label: 'Rainy Day',
    icon: Icons.water_drop_rounded,
    blurb: 'Soft and cosy',
    radioTags: ['jazz', 'acoustic', 'lofi', 'blues'],
    libraryKeywords: ['jazz', 'acoustic', 'blues', 'lofi'],
  ),
  party(
    label: 'Party',
    icon: Icons.celebration_rounded,
    blurb: 'Turn it up',
    radioTags: ['hits', 'dance', 'pop', 'top 40'],
    libraryKeywords: ['dance', 'pop', 'party', 'hits'],
  );

  const ListeningMode({
    required this.label,
    required this.icon,
    required this.blurb,
    required this.radioTags,
    required this.libraryKeywords,
    this.prefersLocalRadio = false,
    this.suggestedSleepMinutes,
  });

  final String label;
  final IconData icon;
  final String blurb;
  final List<String> radioTags;
  final List<String> libraryKeywords;
  final bool prefersLocalRadio;
  final int? suggestedSleepMinutes;

  /// The single tag used for the primary radio query of this mode.
  String? get primaryTag => radioTags.isEmpty ? null : radioTags.first;
}

/// A transparent, offline suggestion based only on local time.
@immutable
class ModeSuggestion {
  const ModeSuggestion(this.mode, this.reason);
  final ListeningMode mode;
  final String reason;
}

ModeSuggestion suggestModeFor(DateTime now) {
  final h = now.hour;
  final time = _formatTime(now);
  final weekend =
      now.weekday == DateTime.saturday || now.weekday == DateTime.sunday;
  final ListeningMode mode;
  if (h >= 5 && h < 10) {
    mode = ListeningMode.morning;
  } else if (h >= 10 && h < 17) {
    mode = weekend ? ListeningMode.relax : ListeningMode.focus;
  } else if (h >= 17 && h < 20) {
    mode = weekend ? ListeningMode.party : ListeningMode.relax;
  } else if (h >= 20 && h < 23) {
    mode = weekend ? ListeningMode.party : ListeningMode.nightDrive;
  } else {
    mode = ListeningMode.sleep;
  }
  return ModeSuggestion(
    mode,
    'Suggested because it\'s $time${weekend ? ' on a weekend' : ''}',
  );
}

String greetingFor(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return 'Good morning';
  if (h >= 12 && h < 17) return 'Good afternoon';
  if (h >= 17 && h < 22) return 'Good evening';
  return 'Late night';
}

String _formatTime(DateTime t) {
  final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final mm = t.minute.toString().padLeft(2, '0');
  return '$hour12:$mm ${t.hour < 12 ? 'am' : 'pm'}';
}
