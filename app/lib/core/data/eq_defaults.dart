import '../models/music_models.dart';

/// Built-in equalizer presets. These are product settings, not content.
abstract final class EqDefaults {
  static const List<String> bandLabels = [
    '31',
    '62',
    '125',
    '250',
    '500',
    '1K',
    '2K',
    '4K',
    '8K',
    '16K',
  ];

  static const List<EqPreset> presets = [
    EqPreset(id: 'flat', name: 'Flat', bandsDb: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
    EqPreset(
      id: 'bass',
      name: 'Bass',
      bandsDb: [6, 5, 4, 2, 0, -1, 0, 1, 2, 2],
    ),
    EqPreset(
      id: 'vocal',
      name: 'Vocal',
      bandsDb: [-2, -1, 0, 2, 4, 4, 3, 1, 0, -1],
    ),
    EqPreset(
      id: 'rock',
      name: 'Rock',
      bandsDb: [4, 3, 1, -1, -2, 0, 2, 4, 5, 4],
    ),
    EqPreset(
      id: 'radio',
      name: 'Talk & Radio',
      bandsDb: [-4, -3, -1, 1, 3, 4, 3, 1, -1, -3],
    ),
    EqPreset(
      id: 'night',
      name: 'Night',
      bandsDb: [-2, -1, 0, 0, 0, 0, -1, -2, -3, -4],
    ),
  ];
}
